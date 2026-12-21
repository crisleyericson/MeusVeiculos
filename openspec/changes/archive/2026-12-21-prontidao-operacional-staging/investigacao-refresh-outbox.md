# Investigação: HTTP 400 intermitente em `OutboxTransactionFlowTests` (refresh)

Segue-se à ressalva registrada em `revisao-seguranca.md` (item 9): a primeira
execução integral da suíte teve 74/75 testes, com falha no teste de refresh em
`OutboxTransactionFlowTests` recebendo HTTP 400 em vez do `>= 500` esperado;
duas reexecuções completas obtiveram 75/75. Esta investigação aprofunda a
causa, sem acesso à VPS, sem push/deploy/archive, preservando `.planning` e o
app Flutter.

## 1. Teste e cenário exatos

`src/api/testes/OutboxTransactionFlowTests.cs`,
`Falha_ao_enfileirar_alerta_reverte_revogacao_de_refresh`:

1. Cria usuário, faz dois logins (`first`, `independent`) e um refresh válido
   de `first.Refresh` (rotação normal, token antigo passa a "Redeemed").
2. Cria, em uma conexão Postgres dedicada, uma função/trigger
   `BEFORE INSERT ON "Outbox"` que lança exceção **somente** para conexões
   cujo `application_name` é o do host de teste (`RefreshFactory`, nome
   único por execução).
3. Reusa o `first.Refresh` já rotacionado (ataque de reuso). Espera que o
   servidor detecte o reuso, revogue a sessão, grave auditoria, tente
   enfileirar um alerta na Outbox (mesma transação) e, como esse
   enfileiramento falha pelo trigger, reverta tudo e devolva `>= 500`.
4. Falha relatada: às vezes a resposta observada foi `400` em vez de
   `>= 500`.

## 2. Rastreamento do mecanismo (leitura completa do código)

Arquivos lidos integralmente: `MeusVeiculos.Api/Security.cs`,
`MeusVeiculos.Api/Outbox.cs`, `MeusVeiculos.Api/Authorization/AuthorizationHandler.cs`,
`MeusVeiculos.Api/Program.cs` (pipeline e registro OpenIddict), `testes/Flow.cs`,
`testes/ApiFactory.cs`, `testes/OutboxTransactionFlowTests.cs`,
`testes/RefreshTokenConcurrencyTests.cs`.

Cadeia esperada para a segunda chamada de refresh (reuso):

- `AuthorizationHandler.Exchange` chama `context.AuthenticateAsync(Scheme)`,
  que dispara a validação OpenIddict do refresh token recebido, incluindo o
  handler customizado `Reuse` (`Security.cs`), registrado com
  `SetOrder(OpenIddictServerHandlers.Protection.ValidateTokenEntry.Descriptor.Order - 1)`
  — roda **antes** do handler nativo que validaria o token "Redeemed".
- `Reuse.HandleAsync` confere `tokens.HasStatusAsync(token, Redeemed)`; sendo
  verdadeiro, chama `store.Revogar(...)`, `audit.Write("refresh.reuso", ...)`,
  marca `h.Items["aviso"] = email` e `context.Reject(error: "invalid_grant")`.
- `Exchange` recebe `principal == null` e devolve `Results.BadRequest(...)`
  (400), escrito no `buffer` (não no stream real — ver próximo ponto).
- `Security.Transaction` (middleware) havia trocado `h.Response.Body` por um
  `MemoryStream` antes de chamar `next(h)`. Depois do retorno: como
  `StatusCode < 500`, chama `Outbox.Enfileirar(...)` (mesma transação/mesmo
  `DbContext`). O trigger de teste lança exceção → `DbUpdateException` não é
  capturada ali, propaga, pulando `tx.CommitAsync()` e a cópia do buffer para
  o stream real.
- A exceção sobe até o middleware externo em `Program.cs`
  (`catch (Exception ex) when (!h.Response.HasStarted)`), que mapeia
  `DbUpdateException` com `PostgresException` de `SqlState` diferente de
  `23505` para `500` (o `RAISE EXCEPTION` sem SQLSTATE explícito do trigger de
  teste gera `P0001`, não `23505`).

Nessa leitura, a cadeia é determinística: `Reuse` sempre roda antes da
validação nativa, sempre marca `aviso` antes de rejeitar, e o enfileiramento
na Outbox sempre ocorre na mesma transação antes do commit. Não foi
encontrado, pela leitura estática, um ponto de não determinismo óbvio nessa
cadeia específica.

## 3. Hipóteses de concorrência/compartilhamento de banco verificadas

- **Banco compartilhado entre classes de teste**: confirmado.
  `ApiFactory.Connection` é `Lazy<string>` estático — todas as classes
  `IClassFixture<ApiFactory>` do mesmo processo de teste usam o **mesmo**
  banco Postgres (criado uma vez por execução do `dotnet test`). O projeto de
  testes não define `[CollectionDefinition(DisableParallelization)]`,
  `[assembly: CollectionBehavior(...)]` nem `xunit.runner.json` — logo, no
  comportamento padrão do xUnit v2, cada classe de teste é sua própria
  coleção e roda em paralelo com as demais classes do mesmo processo.
- **Interferência de triggers entre testes**: busca em todo
  `src/api/testes/*.cs` por `CREATE TRIGGER` mostra que **somente**
  `OutboxTransactionFlowTests.cs` cria/derruba triggers no Postgres (nos seus
  dois `[Fact]`), e ambos pertencem à mesma classe — portanto rodam
  sequencialmente entre si (xUnit não paraleliza métodos da mesma classe por
  padrão). Não existe hoje uma segunda classe de teste criando trigger na
  mesma tabela que pudesse colidir via lock `ACCESS EXCLUSIVE` do
  `CREATE/DROP TRIGGER`. O único outro teste que usa lock explícito do
  Postgres é `RefreshTokenConcurrencyTests.cs`, via
  `pg_advisory_xact_lock(hashtextextended(Convite.Digest(token), 0))`
  — chave derivada de um refresh token aleatório próprio daquele teste;
  colisão de hash com o token do teste de Outbox é praticamente impossível.
  **Conclusão**: a hipótese de colisão de DDL de trigger *entre duas classes
  de teste* não tem hoje um segundo candidato real no código; a hipótese
  genérica de contenção de lock sob carga (outras classes lendo/gravando na
  tabela `"Outbox"` enquanto o `CREATE/DROP TRIGGER` pede `ACCESS EXCLUSIVE`)
  continua teoricamente possível, mas não foi observada nas execuções abaixo.
- **`OutboxWorker` (BackgroundService)**: cada host de teste roda sua própria
  instância, fazendo somente `SELECT ... FOR UPDATE SKIP LOCKED` +
  `UPDATE`/`DELETE` sobre a Outbox — nunca `INSERT` — logo não deveria
  disparar o trigger `BEFORE INSERT` por si só.
- **Rotação/reuso de refresh token**: a segunda chamada de refresh só ocorre
  após o `await` completo da primeira (incluindo o commit da transação no
  servidor antes da resposta HTTP retornar ao cliente de teste), então não há
  janela de corrida *entre as duas chamadas sequenciais do próprio teste*.
- **Revogação de sessão / relógio / ordem dos testes**: nenhuma dependência
  de relógio real (usa `TimeProvider` injetável) nem de ordem entre testes
  foi identificada nesse fluxo; `RefreshFactory` usa `ApplicationName` único
  por execução, isolando o efeito do trigger de outras conexões mesmo
  compartilhando o banco.

## 4. Reprodução empírica

Ambiente local descartável (Postgres + Mailpit via `docker-compose.yml`,
banco de teste novo por execução de `dotnet test`, conforme
`ApiFactory.CreateDatabase()`):

- **30 execuções isoladas** do teste-alvo
  (`dotnet test --filter FullyQualifiedName~Falha_ao_enfileirar_alerta_reverte_revogacao_de_refresh`):
  **30/30 passaram.**
- **5 execuções completas e consecutivas da suíte** (75 testes cada,
  paralelismo padrão do xUnit entre classes): **5/5 com 75/75 testes
  aprovados**, nenhuma falha no teste-alvo nem em nenhum outro.
- Build `Release` (`dotnet build -c Release`): 0 erros, 0 avisos.
- Nenhum token, senha ou segredo foi registrado nos logs — os logs do
  `dotnet test`/`trx` contêm apenas nomes de teste, status e tempos.

Total de 35 execuções adicionais do teste-alvo (30 isoladas + 5 dentro da
suíte completa) sem reprodução. Nas três suítes anteriores, o teste-alvo
falhou uma vez; contando também as cinco suítes adicionais, foi uma falha
em oito execuções do teste nesse contexto. As 30 execuções isoladas exercem
um contexto diferente e não permitem estimar com precisão a frequência da
falha sob o paralelismo da suíte.

## 5. Hipóteses descartadas

- ~~Colisão de trigger DDL entre duas classes de teste diferentes~~ —
  descartada por inexistência de uma segunda classe que crie trigger na
  mesma tabela.
- ~~Corrida entre a primeira e a segunda chamada de refresh dentro do próprio
  teste~~ — descartada: são chamadas sequenciais, totalmente aguardadas
  (`await`), com commit do servidor concluído antes da resposta HTTP
  retornar.
- ~~`OutboxWorker` disparando o trigger `BEFORE INSERT`~~ — descartada: o
  worker nunca insere linhas na Outbox, apenas atualiza/remove.
- ~~Dependência de relógio real ou de ordem de execução dos testes~~ — não
  encontrada nesse fluxo.

## 6. Hipóteses não descartadas (risco residual)

- **Contenção genérica de lock sob carga variável de CI/máquina**: o
  `CREATE TRIGGER`/`DROP TRIGGER` pede lock `ACCESS EXCLUSIVE` na tabela
  `"Outbox"`, compartilhada por todas as classes de teste do processo. Em
  máquinas/CI com latência de I/O diferente ou maior paralelismo efetivo
  (mais núcleos, menos contenção de CPU liberando mais threads simultâneas
  do xUnit) do que o ambiente local usado nesta investigação, a janela de
  tempo entre `CREATE TRIGGER` e a chamada de refresh, ou entre a resposta do
  OpenIddict e o enfileiramento na Outbox, pode se comportar de forma
  diferente. Não foi possível reproduzir nem refutar essa hipótese com os
  recursos e o tempo desta investigação.
- **Timing não determinístico interno ao ASP.NET Core/TestServer** quanto a
  `HttpResponse.HasStarted` sob concorrência alta do processo de teste (muitas
  instâncias de `TestServer` no mesmo processo .NET, mesmo thread pool) não
  foi reproduzido nem pode ser totalmente excluído por leitura estática.

## 7. Veredito desta investigação

A falha **não foi reproduzida** nas 35 execuções adicionais realizadas (30
isoladas + 5 execuções completas da suíte), nem uma causa determinística foi
confirmada por leitura de código — a cadeia de código rastreada aponta para
comportamento correto e determinístico no caminho principal. Não foi
aplicada nenhuma alteração de código de produção ou de teste: não há causa
raiz confirmada para corrigir, e alterar o comportamento sem evidência
violaria a instrução de não mascarar a falha nem inventar uma causa.

**Risco residual**: causa desconhecida, sem recorrência em mais 35 execuções
(30 isoladas + 5 da suíte completa) nesta investigação. A amostra é pequena
para quantificar a frequência ou excluir impacto no fluxo de segurança.
Para Staging isolado com dados exclusivamente sintéticos, a falha observada
não demonstra impedimento técnico, mas o resultado não autoriza inferir
prontidão para dados reais ou produção. Recomenda-se manter o teste como está (sem enfraquecer a
asserção `>= 500`, sem retries ou sleeps artificiais) e, se a falha se
repetir no futuro, capturar o `trx` completo da execução (sem tokens/senhas)
e o estado de `pg_stat_activity`/`pg_locks` no momento da falha para permitir
diagnóstico direto da causa.
