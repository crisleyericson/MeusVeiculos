# Evidências e rastreabilidade da fundação segura

## Escopo e método

Retrato da revisão do conteúdo disponível no worktree no momento da auditoria. `tasks.md` registra 24 tarefas marcadas de 31; marcação não é prova independente de todos os critérios. Foram examinados artefatos da mudança, código e nomes dos testes. Não foram executados testes, build, Compose, geração de cliente ou validação strict nesta revisão; a existência de um teste não comprova sua aprovação nem necessariamente todas as suas asserções. Os caminhos abaixo são relativos à raiz do repositório. O planejamento legado define o sentido dos IDs, mas não é evidência de implementação, conforme `AGENTS.md`.

Legenda: **parcial** = há evidência concreta de implementação ou teste, mas não de todos os critérios ou de execução; **documental** = há registro, não comprovação de comportamento; **pendente** = parte relevante ainda não comprovada ou fora do escopo. A auditoria não altera as marcações.

## Auditoria das 24 tarefas marcadas

| Tarefa | Evidência examinável | Resultado e lacuna |
|---|---|---|
| 1.1 | `src/api/MeusVeiculos.Api.slnx` e projetos `MeusVeiculos.Api`, `Aplicacao`, `Dominio`, `Infraestrutura`, `Contratos`, `testes` | Parcial: limites físicos existentes; não foi comprovada toda a direção das referências. |
| 1.2 | `design.md`, seção Versões e chaves aprovadas; projetos em `src/api` | Parcial: versões documentadas; restauração, compatibilidade e compilação não foram reexecutadas. |
| 1.3 | `src/api/docker-compose.yml`, `testes/PostgresIntegrationTests.cs` e `src/api/README.md` | Parcial: Compose e teste PostgreSQL existentes; inicialização integral API/PostgreSQL/Mailpit não foi observada. |
| 1.4 | `testes/ControlsTests.cs`, método `Contrato_publico_e_saude`; `Contratos/Veiculos/VeiculoDtos.cs` | Parcial: DTOs e teste de contrato; geração de modelos e ausência integral de tipos EF não foram verificadas. |
| 1.5 | `Api/Accounts.cs` usa `Guid.CreateVersion7()`; `Dominio/Veiculos/Veiculo.cs`, `Persistencia/MeusVeiculosDbContext.cs`, `testes/GarageTests.cs` | Parcial: existem modelo, persistência e teste de Garagem; mapeamento de IDs offline legados está em aberto no `design.md` e unicidade/cursor não foram integralmente comprovados aqui. |
| 2.1 | `Api/Accounts.cs` classe `PasswordPolicy`; `testes/AccountsTests.cs` método `Politica_de_senha` | Parcial: política e teste existem; cobertura completa da blocklist, dos limites e da ausência de expiração não foi estabelecida nesta revisão. |
| 2.2 | `Api/Accounts.cs` classe `Accounts`; `testes/AccountsTests.cs` método `Bootstrap_convites_confirmacao_e_recuperacao` | Parcial: bootstrap e teste de fluxo existem; corrida concorrente e ausência de exposição de credenciais não foram demonstradas por execução. |
| 2.3 | `Api/Accounts.cs`, `Api/Routes.cs` rotas de convites; `testes/AccountsTests.cs` | Parcial: operações e teste composto existem; cada caso de expiração, revogação, divergência e auditoria exige conferência das asserções e execução. |
| 2.4 | `Api/Accounts.cs` `RecoveryOptions` de 30 minutos; `Api/Program.cs` token de 24 horas; `testes/AccountsTests.cs`, `ControlsTests.cs` | Parcial: configurações e testes existem; uso único, anti-enumeração e isolamento de e-mail para todos os cenários não foram integralmente verificados. |
| 2.5 | `Api/Accounts.cs` classes `Mail` e `SmtpTls`; `src/api/docker-compose.yml` | Parcial: adaptadores existentes; testes não foram executados para comprovar impossibilidade de envio real. |
| 3.1 | `Api/Program.cs`, `Infraestrutura/Persistencia/MeusVeiculosDbContext.cs`, seção de versões de `design.md` | Parcial: integração e versões registradas; persistência segura das chaves e startup sem segredos embutidos não foram testados aqui. |
| 3.2 | `src/api/README.md`, seção Autenticação do cliente nativo; `testes/OpenIddictAuthorizationPositiveTests.cs`, `OpenIddictAuthorizationInvalidTests.cs`, `PkceTests.cs` | Parcial: fluxo documentado e testes positivo/negativo existentes; conferir execução e se verifier incorreto é testado contra código válido. |
| 3.3 | `Api/Program.cs`, `Api/Authorization/AuthorizationHandler.cs`; `testes/RefreshTokenTests.cs`, `RefreshTokenConcurrencyTests.cs`, `SessionsTests.cs` | Parcial: durações e testes de concorrência/limite absoluto encontrados; execução e cobertura efetiva de todas as expirações não verificadas. |
| 3.4 | `Infraestrutura/Identidade/SessionStore.cs`, `Api/Routes.cs`, `testes/SessionsTests.cs` | Parcial: sessões e rotas de revogação existem; armazenamento e revogação após redefinição exigem verificação de ponta a ponta. |
| 3.5 | `Api/Security.cs` classe `Reuse`; `testes/SessionsTests.cs` método `Concorrencia_real_revoga_so_a_familia_e_notifica` | Parcial: mecanismo e teste de isolamento/notificação existem; sem execução independente e inspeção integral do fluxo não se conclui o critério. |
| 3.6 | `Api/Routes.cs` usa política `recente` em senha, acesso a pendências e revogação global; `testes/SessionsTests.cs` | Parcial: proteção declarada e teste existente; pendências locais reais ainda não são implementadas pela API. |
| 3.8 | `design.md` Goals / Non-Goals e Proteção local; `src/api/README.md` seção Uso offline e proteção local | Documental: MFA e biometria são explicitamente futuros; contrato completo não foi inspecionado para excluir toda declaração funcional. |
| 4.1 | `Api/Security.cs` classe `Current`; `Api/Garage.cs` consultas `Owned`; `testes/AuthorizationBehaviorTests.cs` | Parcial: derivação de identidade e filtro por proprietário têm evidências; revisão de todos os casos de uso não foi concluída aqui. |
| 4.2 | `Api/Garage.cs` rotas de listar, consultar, cadastrar, editar, principal, inativar e recuperar; `testes/GarageTests.cs` | Parcial: rotas e teste existentes; contrato gerado, transação e cada regra exigem execução e inspeção adicionais. |
| 4.3 | `testes/GarageTests.cs` método `Isolamento_versao_validacao_e_rollback` | Parcial: há teste de isolamento; asserções para cada operação, manipulação de IDs e ausência de vazamento devem ser conferidas individualmente e executadas. |
| 4.5 | `src/api/README.md`, seção Uso offline e proteção local | Documental: diferencia armazenamento seguro, criptografia do banco e futura biometria; não comprova proteção implementada no mobile. |
| 5.1 | `testes/GarageTests.cs` método `Isolamento_versao_validacao_e_rollback`; `Api/Garage.cs` | Parcial: teste inclui validação e rollback pelo nome; abrangência de todos os contratos e sanitização devem ser verificadas. |
| 5.2 | `Api/Security.cs` registra rate limiting configurável; `testes/ControlsTests.cs` método `Limites_configuraveis_e_auditados` | Parcial: configuração e teste parametrizado encontrados; cobertura de todas as categorias e partições requer execução e inspeção. |
| 5.3 | `Api/Security.cs` classes `Audit` e `Purge`; `testes/ControlsTests.cs` método `Expurgo_90_dias_e_negacao_por_padrao` | Parcial: auditoria, expurgo e teste existem; retenção operacional e ausência de dados sensíveis em todos os caminhos não foram provadas. |

## Matriz dos 19 IDs originais

A lista exata dos IDs consta de `proposal.md`, Impact / Rastreabilidade. Seus enunciados vêm de `.planning/workstreams/api-sincronizacao/REQUIREMENTS.md`, linhas 11–27 e 32–38; esse arquivo é fonte de definição histórica, não prova de implementação. A correspondência abaixo é temática e explícita apenas onde há base textual; não pressupõe equivalência um-para-um entre IDs e requisitos delta. A coluna de evidência remete aos testes, à documentação e às tarefas auditadas.

Classificação: **PASS** = evidência suficiente no escopo da mudança; **PARTIAL** = parte implementada ou testada, com lacuna; **BLOCKED** = depende de uma condição externa explícita; **DEFERRED** = obrigação transferida por decisão aprovada.

| ID | Estado | Evidência e limitação |
|---|---|---|
| FUND-01 | PARTIAL | Solução e Compose em `src/api`; API referencia Infraestrutura diretamente, diferindo da direção idealizada no design. |
| FUND-02 | DEFERRED | Comportamento local Flutter e uso offline serão verificados na fase de sincronização; `README.md`, seção Uso offline. |
| FUND-03 | PARTIAL | `GarageTests.cs` comprova UUID v7 e preservação de ID enviado; mapeamento de IDs legados permanece decisão futura. |
| FUND-04 | PASS | Compose isolado: API, PostgreSQL, Mailpit, health e entrega de e-mail verificados; seção Verificação adicional. |
| FUND-05 | PARTIAL | `ControlsTests.cs` verifica contrato OpenAPI; geração efetiva de modelos Flutter não demonstrada. |
| GAR-01 | PASS | `GarageTests.cs` cobre operações e isolamento entre duas contas. |
| AUTH-01 | PASS | `AccountsTests.cs` cobre convite, expiração, revogação e bootstrap concorrente; `OutboxIntegrationTests.cs` cobre persistência transacional e entrega. |
| AUTH-02 | PASS | `AccountsTests.cs`, `ControlsTests.cs` e `OutboxIntegrationTests.cs` cobrem confirmação, recuperação e entrega protegida no escopo local. |
| AUTH-03 | PARTIAL | `SessionsTests.cs`, `OfflineContractTests.cs` e README; proteção e preservação no dispositivo foram transferidas à sincronização. |
| AUTH-04 | PASS | `SessionsTests.cs` verifica reuso, isolamento e notificação; executado na suíte após alteração de entrega. |
| AUTH-05 | PASS | `SessionsTests.cs` e `AccountsTests.cs` exercitam revogação individual/global e reset. |
| AUTH-06 | PASS | `ControlsTests.cs` verifica ausência de MFA/biometria no contrato; preparação documentada no design. |
| ISOL-01 | PARTIAL | `GarageTests.cs` testa isolamento na API; sincronização não implementada nesta fase. |
| ISOL-02 | DEFERRED | `OfflineContractTests.cs` valida acesso remoto; isolamento e persistência locais dependem do cliente futuro. |
| SECU-01 | PARTIAL | `GarageTests.cs` cobre entradas inválidas e rollback de veículos; cobertura exaustiva de todos contratos não demonstrada. |
| SECU-02 | PASS | `ControlsTests.cs` exercita limites por categoria; limites distribuídos não foram declarados entregues. |
| SECU-03 | PARTIAL | `ControlsTests.cs` e `AccountsTests.cs` verificam retenção e amostras sanitizadas; não provam todos os caminhos de log. |
| SECU-04 | PARTIAL | `Program.cs` bloqueia produção; `docker-compose.production.yml` prepara rede e secrets, sem comprovar infraestrutura publicada. |
| PRIV-02 | PASS | `README.md` avalia RLS, proteção local e biometria, distinguindo controles futuros de implementados. |

## Distinção dos requisitos delta

Os quatro arquivos de especificação contêm agora 19 blocos `Requirement`: 4 em `api-foundation`, 6 em `identity-sessions`, 3 em `owner-isolation` e 6 em `security-controls`, incluindo o requisito de outbox aprovado nesta retomada. Essa contagem não significa correspondência um a um com os 19 IDs originais: a matriz usa ligações por assunto, sem inventar equivalência bijetiva. Os requisitos originais incluem compromissos de dispositivo/offline fora do escopo desta API.

## Verificação adicional nesta sessão

- Build da solução concluído sem erros ou avisos; suíte executada com PostgreSQL e Mailpit isolados: 49 testes aprovados, nenhum ignorado ou falho. Os serviços temporários foram removidos após a execução.
- Compose isolado construiu e iniciou API, PostgreSQL e Mailpit; `/health` e OpenAPI retornaram 200, Mailpit respondeu HTTP 200, recuperação retornou 202 e uma mensagem foi entregue ao Mailpit via SMTP; quatro migrations foram aplicadas ao banco descartável. Recursos próprios removidos. HTTPS foi testado com certificado autoassinado sem validação da cadeia. O log indicou ausência de `libgssapi_krb5.so.2` sem impedir o funcionamento observado.
- `openspec validate api-fundacao-segura-identidade --strict`: válido. Consulta de vulnerabilidades NuGet, incluindo dependências transitivas: nenhuma vulnerabilidade relatada pelas fontes disponíveis.
- Removida a restrição de composição por caracteres distintos da política de senha e incluído teste de regressão; ajustado teste de refresh legado para apresentar cliente registrado e verificar `invalid_grant`.
- Nenhum deploy, migration remota, commit ou push foi executado nesta sessão. Migrations foram aplicadas apenas ao banco temporário de testes.
- As observações da auditoria acima descrevem sua avaliação estática inicial; os resultados executados aqui não suprem automaticamente os critérios ainda não demonstrados de cada tarefa.

## Reconciliação P1/P2 — execução atual

- Retenção da outbox implementada em `src/api/MeusVeiculos.Api/Outbox.cs`: data terminal, períodos configuráveis de 7 e 30 dias, expurgo periódico limitado e concorrente com bloqueio de linhas; mensagens pendentes e legadas sem data terminal não são elegíveis. A migration existente foi reutilizada. Testes foram adicionados em `OutboxIntegrationTests.cs`, mas sua execução com PostgreSQL descartável está **NOT_RUN**.
- `RefreshTokenConcurrencyTests.cs` reforça a sincronização da corrida e verifica família comprometida e sessão independente; execução PostgreSQL **NOT_RUN**. `DataProtectionPersistenceTests.cs` verifica persistência entre provedores e falha criptográfica sem chave: **PASS 2/2**; não demonstra reinício real da aplicação nem proteção produtiva.
- Restore **PASS**; build Release **PASS**, sem avisos ou erros; dependências diretas e transitivas: nenhuma vulnerabilidade relatada pelas fontes NuGet disponíveis. Suite completa **FAIL**: 15 aprovados, 48 falhas na inicialização por ausência de `POSTGRES_PASSWORD` para a fixture PostgreSQL; nenhum banco existente foi acessado. Migrations em banco descartável **NOT_RUN** porque o daemon Docker não está disponível.
- `openspec validate api-fundacao-segura-identidade --strict` e `git diff --check`: **PASS** na verificação intermediária. A busca limitada de padrões comuns de chaves privadas e tokens não encontrou ocorrências em `src/api`; não substitui uma varredura especializada nem revisão integral de secrets.
- Infraestrutura: modelo Compose aceito e ausência de `ISSUER` rejeitada; teste do bloqueio de perfis publicados **PASS 3/3**. Execução do Compose, HTTPS/cadeia, proxy, cabeçalhos encaminhados, rede, papéis SQL e controles reais de volumes e containers **NOT_RUN**. Não há comprovação da infraestrutura publicada; 5.4 permanece aberta e Production bloqueada.
- OpenAPI real obtido localmente em Testing; OpenAPI Generator 7.12.0 gerou dez modelos Dart em diretório temporário, mas `dart format` falhou com erro sintático no modelo de parâmetro de versão; `VeiculoResponse.versao` foi gerado como objeto em vez do inteiro esperado. Compatibilidade **FAIL**, causa entre gerador e representação OpenAPI 3.1 ainda não isolada. Busca por nomes representativos de tipos internos EF não encontrou ocorrências, mas não constitui enumeração exaustiva. Não houve alteração do Flutter.
- Ainda não implementados ou não comprovados: rollback de outbox em todos os fluxos concretos, falhas seletivas de auditoria e recuperação após reinício real. Resultados históricos abaixo não comprovam esta versão atual.

## Continuação focada em 1.4 e 5.5

- Docker Engine disponível; PostgreSQL 17 e Mailpit descartáveis em portas aleatórias de loopback. Seis migrations aplicadas e histórico confirmado; serviços responderam. Testes de retenção e concorrência passaram 11/11; quatro casos de expurgo e refresh sincronizado repetidos dez vezes passaram 40/40.
- `OutboxProcessRestartTests.cs`: dois processos reais sucessivos, falha SMTP, recuperação com key ring persistente e mensagem confirmada no Mailpit; chave diferente produz falha terminal controlada. Os dois cenários passaram. A mensagem foi inicialmente enfileirada pelo serviço Outbox no processo de teste.
- `OutboxTransactionFlowTests.cs`: emissão e aceite de convite sob falha seletiva de auditoria e falha diferida no commit, alerta de reuso e falhas de proteção e de INSERT PostgreSQL na recuperação; sete cenários passaram em PostgreSQL descartável.
- OpenAPI 3.1 representa entrada numérica como união de inteiro e string, aceita pelo serializador. OpenAPI Generator 7.28.0 `dart` não gera código sintaticamente válido para a união; `dart-dio` mantém um modelo sintético de entrada sem serialização comprovada. Comparação com 3.0.3 não resolveu. O schema de saída `VeiculoResponse.versao` foi corrigido para inteiro sem mudar entrada; teste de contrato passou. A tarefa 1.4 permanece aberta: falta geração reproduzível compatível, análise sem erros e testes de serialização representativos.
- Restore e build Release passaram; consulta NuGet não relatou vulnerabilidades diretas ou transitivas. A primeira suíte final teve 72 aprovados e uma falha em teste com comparação de contagem global concorrente; a asserção foi isolada por destinatário e a suíte subsequente passou 73/73. A tarefa 5.5 foi marcada; 1.4 e 5.4 permanecem abertas.

## Continuação da tarefa 1.4

A análise de impacto local identificou apenas `EditarVeiculoRequest.Versao` como propriedade numérica JSON de entrada da Garagem; não encontrou requisito OpenSpec ou consumidor mobile no repositório dependente de string numérica. Consumidores externos não foram inventariados. O contrato foi deliberadamente estreitado, conforme autorização, para aceitar somente número JSON `int64`; o comportamento dos parâmetros de query e demais componentes não foi alterado. `GarageTests.cs` comprova rejeição de string sem mutação e aceitação de inteiro; `ControlsTests.cs` comprova schema de entrada, saída e parâmetros query `integer/int64`. Restore, build Release e suíte completa PostgreSQL descartável passaram: 73/73. Seis migrations aplicadas em banco descartável.

OpenAPI Generator 7.28.0, `dart-dio` e `built_value` geraram integralmente cliente temporário: `pub get` e `build_runner` passaram; três testes de serialização/desserialização passaram; teste HTTP autenticado com modelos gerados passou (cadastro 201, edição/detalhe/listagem 200). `EditarVeiculoRequest.versao`, `VeiculoResponse.versao` e parâmetros query geraram `int`; `idOffline` gerou `String?`; não apareceu o modelo sintético anterior. `dart analyze` identificou zero erros e três warnings em código gerado, retornando exit 2; não foram editados modelos nem suprimidos avisos. Os nove schemas públicos foram inventariados e busca por nomes representativos de tipos internos EF não encontrou ocorrências; isso não é prova formal abrangente. O procedimento está em `src/api/README.md`. O certificado temporário de teste foi aceito exclusivamente em loopback; não é evidência de TLS de produção.

## Pendências para fechamento

- Na retomada, a 3.7 foi verificada por `OfflineContractTests.cs` e marcada; validação ponta a ponta do dispositivo permanece na fase de sincronização. Após a alteração da outbox, uma execução intermediária falhou em dois testes por provedores efêmeros diferentes compartilhando banco; a fixture foi corrigida e a suíte final passou com 57 testes, sem falhas ou ignorados, em PostgreSQL/Mailpit isolados. Compose revalidado após a outbox: build da imagem, cinco migrations, health e OpenAPI 200, recuperação 202 e mensagem recebida no Mailpit; recursos descartáveis próprios removidos. As tarefas 6.1 e 6.2 foram marcadas.
- A revisão de código e a modelagem de ameaças foram registradas; permanecem limitações e critérios de produção descritos em `seguranca.md`. Revisões independentes não encontraram vulnerabilidade explorável média/alta no escopo examinado; não foi realizado teste de invasão. A geração efetiva de cliente ainda não foi demonstrada. Em banco PostgreSQL descartável com cinco migrations, o papel de aplicação exercitou os privilégios das tabelas necessárias e teve acesso negado a RefreshTokensLegado e ao histórico de migrations; isso não substitui teste integral da aplicação com esse papel.
- Verificar separadamente preservação de pendências offline e isolamento local no cliente futuro, preservação/mapeamento de IDs legados, além da ausência de mutações de dados e exposição de informação nos testes negativos.
- Nesta sessão não houve deploy, migration remota, commit ou push; o histórico anterior à sessão não pode ser integralmente comprovado apenas por inspeção local.
- `RefreshTokensLegado` é criada/renomeada por migrations históricas; o modelo atual não a mapeia e o fluxo operacional atual não a consulta. O teste corrigido verifica rejeição de token legado por cliente válido, mas não inventaria consumidores externos nem registros existentes. Dados, tabela e migrations foram preservados; eventual remoção exige inventário, estratégia de backup/retenção e aprovação específica.
