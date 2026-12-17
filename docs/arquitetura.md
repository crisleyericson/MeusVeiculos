# Arquitetura do MeusVeiculos

> Arquitetura própria, independente do aplicativo de referência. O modelo de domínio detalhado está em `docs/modelo-de-dominio.md` — este documento não duplica entidades, só referencia. Convenções de nomenclatura em `docs/convencoes.md`.

## Estado e decisões aprovadas

**Existente:** aplicativo Flutter em `src/mobile`, persistência local Drift/SQLite e Garagem. A Fase 04 permanece pendente de seus gates; o monorepo ainda não contém uma API implementada.

**Arquitetura aprovada para evolução, ainda não implementada:** monólito modular em `src/api`, com .NET 10 Web API, camadas API, Application, Domain e Infrastructure, EF Core, PostgreSQL remoto e ASP.NET Core Identity. O uso será inicialmente pessoal, com arquitetura multiusuário desde a fundação, sem compartilhamento de veículos. Flutter e Drift/SQLite permanecem a base local offline-first. As seções de rotas, entidades e módulos abaixo são propostas de produto, não prova de implementação.

A API terá autenticação e autorização desde a fundação, negação por padrão e validação de propriedade feita no servidor em cada consulta, mutação e sincronização. Prevê e-mail/senha com convite, confirmação, recuperação, JWT curto, refresh tokens rotativos com revogação e detecção de reutilização, sessões por dispositivo, proteção contra abuso e preparação para MFA. Dados e tokens locais devem ser isolados por conta e protegidos; RLS, criptografia local e biometria serão avaliados.

Convites serão emitidos por operação administrativa protegida, vinculados ao e-mail, criptograficamente seguros, de uso único, revogáveis e válidos por 48 horas, com auditoria e bootstrap seguro do primeiro administrador. O reuso de refresh token revoga a família da sessão afetada, exige nova autenticação naquele dispositivo, registra o incidente e notifica por e-mail; as demais sessões independentes são preservadas. O titular poderá encerrar todas as sessões, e a redefinição de senha revogará todas. A renovação concorrente será tratada sem descartar pendências offline.

O envio de e-mail terá abstração configurável, suporte inicial a SMTP autenticado com TLS e Mailpit local por Compose; testes não devem enviar e-mails reais. Tokens de confirmação e recuperação terão uso único e validade limitada, e os endpoints devem prevenir enumeração de contas e abuso. O planejamento de backup e recuperação começa na fundação; dados pessoais reais não serão utilizados no servidor antes das proteções e mecanismos de recuperação necessários.

Sincronização planejada: escrita local imediata e fila persistente, retentativas controladas, idempotência, versões e concorrência otimista, cursor incremental controlado pelo servidor e IDs globalmente únicos, preferencialmente UUID v7. `atualizadoEm` isoladamente não é cursor confiável. Resolução automática somente sem perda ou ambiguidade; conflitos relevantes exigem resolução manual, preservando identidade, odômetro, placas únicas por proprietário e principal único por usuário. A associação inicial de dados locais exige confirmação e reconciliação, mapeamento seguro de IDs e relacionamentos, idempotência, transação e recuperação, sem sobrescrita automática. Registros legados incompletos devem ser preservados.

Antes do logout, o aplicativo oferecerá sincronização e informará pendências; logout offline preservará as alterações protegidas e vinculadas à conta original, inacessíveis a outra conta e recuperáveis mediante reautenticação apropriada.

Backups serão automáticos, criptografados e externos à VPS, com retenção inicial de 7 diários, 4 semanais e 6 mensais e testes periódicos de restauração; não substituem sincronização nem recuperação de conta. HTTPS publicado, banco sem exposição pública, secrets fora do código, logs sanitizados, menor privilégio, auditoria, threat modeling e Security Review aplicável são obrigatórios. O planejamento deve considerar privacidade, exportação e exclusão, além de OWASP ASVS, API Security Top 10 e MASVS. Nenhum deploy ou alteração remota faz parte desta etapa.

## 1. Visão geral

```text
Flutter (app mobile)
  UI / Widgets
      |  eventos
  ViewModels / Controllers
      |  casos de uso
  Repositorios
      |-- cliente HTTP (API REST)
      `-- banco local/cache (offline-first)
              |
ASP.NET Core Web API (.NET 10, planejada)
  Endpoints / Autenticacao / Validacao
      |
  Application: casos de uso e DTOs (ver modelo-de-dominio.md, secao 4)
      |
  Domain: entidades, regras e eventos (ver modelo-de-dominio.md, secoes 2, 5)
      |
  Infrastructure: EF Core, banco, storage, notificacoes
      |
PostgreSQL + object storage + provedor de push
```

A camada Flutter separa UI, lógica e dados com fluxo unidirecional. O backend separa domínio, aplicação, infraestrutura e transporte HTTP (Clean Architecture). Isso permite testar as regras de cálculo (consumo, custo, previsão de lembrete) sem Flutter, banco ou rede — requisito direto de RNF-08.

## 2. Justificativa dos princípios aplicados

Aplicados com justificativa concreta neste domínio, não por padrão:

- **SOLID** — cada caso de uso (`RegistrarAbastecimento`, `ObterConsumoMedio`, etc.) é uma classe com responsabilidade única; dependências de infraestrutura (banco, notificação) são injetadas por abstração (porta/adaptador), permitindo trocar PostgreSQL ou provedor de push sem tocar domínio.
- **DDD tático (sem over-engineering)** — bounded contexts (modelo-de-dominio.md, seção 1) porque o domínio tem sub-áreas com vocabulário e ciclo de vida distintos (abastecimento ≠ lembrete ≠ conta); **sem** DDD estratégico pesado (sem Context Mapping formal entre times, porque há um time e um monorepo) e **sem** CQRS/Event Sourcing (nenhum caso de uso do catálogo atual exige histórico de eventos como fonte de verdade — seria abstração sem justificativa, proibida pelo guia do projeto).
- **YAGNI** — motivo explícito de cada entidade/funcionalidade descartada está em `docs/catalogo-funcionalidades-e-requisitos.md` (seção 1.3) e `docs/modelo-de-dominio.md` (seção 6); nada foi modelado "porque o app de referência tinha".
- **DRY** — regras de cálculo (RN-03, RN-04) vivem uma única vez em serviços de domínio (`CalculadoraDeConsumo`, `ConsolidadorDeCusto`), reutilizados pelo dashboard e pelos relatórios; não duplicadas em cada endpoint.
- **Clean Architecture** — justificada porque o backend tem lógica de negócio real (cálculo de consumo, previsão de vencimento) que precisa ser testável isoladamente de EF Core/HTTP (RNF-08); para um CRUD puro sem regra, essa separação em camadas seria injustificada, mas não é o caso aqui.
- **TDD** — fluxo obrigatório descrito em `docs/convencoes.md`/processo global: teste → falha → implementação mínima → passa → refatoração. Prioridade de cobertura: serviços de domínio de cálculo (seção 5), depois casos de uso, depois endpoints.

## 3. Backend planejado — ASP.NET Core / .NET 10

Estrutura conceitual proposta para `src/api` (os nomes abaixo são ilustrativos, não diretórios já implementados; PT-BR sem acentuação — ver `docs/convencoes.md`):

```text
src/api/  (proposta)
  MeusVeiculos.Api/
    Endpoints/
    Filtros/
    Middlewares/
    Program.cs
  MeusVeiculos.Aplicacao/
    Abstracoes/
    Veiculos/
    Abastecimentos/
    Despesas/
    Servicos/
    Lembretes/
    Relatorios/
    Notificacoes/
  MeusVeiculos.Dominio/
    Entidades/
    ObjetosDeValor/
    Enumeracoes/
    EventosDeDominio/
    Servicos/
  MeusVeiculos.Infraestrutura/
    Persistencia/
    Identidade/
    Armazenamento/
    Notificacoes/
    Repositorios/
  MeusVeiculos.Contratos/
    Solicitacoes/
    Respostas/
    Erros/
testes/
  MeusVeiculos.Dominio.Testes/
  MeusVeiculos.Aplicacao.Testes/
  MeusVeiculos.Api.TestesDeIntegracao/
```

Recomendações:

- ASP.NET Core Web API com injeção de dependência nativa.
- EF Core para persistência e migrations, com **PostgreSQL aprovado para persistência remota**; SQLite permanece no dispositivo. A decisão não estabelece exclusividade sobre alternativas futuras.
- OpenAPI para contrato da API; gera modelos para o Flutter (sem expor entidades EF diretamente).
- ASP.NET Core Identity para identidade, com emissão JWT de curta duração e refresh token rotativo, revogável e com detecção de reutilização; a escolha do mecanismo de emissão e a gestão de sessões serão pesquisadas e revisadas.
- Problem Details para erros HTTP.
- Validação de entrada no limite da API e novamente nos casos de uso (defesa em profundidade).
- `decimal` para valores monetários; nunca `double` para dinheiro (RNF-04).
- UTC no armazenamento; conversão de fuso só na apresentação.
- Paginação obrigatória em listagens de histórico.
- Chave de idempotência (`idempotency key`) para criação de lançamentos em retry (RNF-06).
- Logs estruturados sem tokens, senhas, documentos ou dados sensíveis (RNF-05).

## 4. API — rotas iniciais (PT-BR)

> Decisão de convenção: recursos da API em português, para consistência total com o requisito de nomenclatura PT-BR do projeto (registrado aqui como decisão explícita, não suposição silenciosa — ver `docs/convencoes.md`).

```text
POST   /v1/autenticacao/registrar
POST   /v1/autenticacao/login
POST   /v1/autenticacao/renovar
POST   /v1/autenticacao/sair
GET    /v1/eu

GET    /v1/veiculos
POST   /v1/veiculos
GET    /v1/veiculos/{veiculoId}
PUT    /v1/veiculos/{veiculoId}
DELETE /v1/veiculos/{veiculoId}

GET    /v1/veiculos/{veiculoId}/abastecimentos
POST   /v1/veiculos/{veiculoId}/abastecimentos
PUT    /v1/abastecimentos/{abastecimentoId}
DELETE /v1/abastecimentos/{abastecimentoId}

GET    /v1/veiculos/{veiculoId}/despesas
POST   /v1/veiculos/{veiculoId}/despesas
PUT    /v1/despesas/{despesaId}
DELETE /v1/despesas/{despesaId}

GET    /v1/veiculos/{veiculoId}/servicos
POST   /v1/veiculos/{veiculoId}/servicos
PUT    /v1/servicos/{servicoId}

GET    /v1/veiculos/{veiculoId}/lembretes
POST   /v1/veiculos/{veiculoId}/lembretes
PATCH  /v1/lembretes/{lembreteId}/concluir

GET    /v1/painel?veiculoId=&de=&ate=
GET    /v1/relatorios/custos
GET    /v1/relatorios/consumo
POST   /v1/sincronizacao/enviar
POST   /v1/sincronizacao/receber
```

## 5. Flutter — estrutura do app

```text
lib/
  app/
    app.dart
    rotas.dart
    tema/
    localizacao/
  nucleo/
    erro/
    rede/
    armazenamento/
    sincronizacao/
    formatacao/
  funcionalidades/
    autenticacao/
      dados/
      dominio/
      apresentacao/
    veiculos/
    abastecimentos/
    despesas/
    servicos/
    lembretes/
    painel/
    relatorios/
  compartilhado/
    widgets/
    modelos/
```

Padrão por funcionalidade: `apresentacao` (telas/widgets/estado), `dominio` (entidades e casos de uso com regra no cliente), `dados` (DTOs, datasource remoto/local, implementação de repositório). A UI nunca acessa HTTP ou banco diretamente. Estados explícitos: carregando, sucesso, vazio, erro, pendente de sincronização.

## 6. Persistência e sincronização

### Backend — tabelas iniciais (nomes em PT-BR, ver `docs/convencoes.md`)

- `usuarios`
- `veiculos`
- `abastecimentos`
- `despesas`
- `servicos`
- `lembretes`
- `anexos` (se RF de anexos for priorizado — ver pergunta de produto)
- a fila persistente de operações pendentes pertence ao dispositivo; o servidor deverá manter apenas os registros necessários à idempotência e ao processamento seguro, cujo modelo ainda será planejado

Índices mínimos:

- `(usuario_id, criado_em)`
- `(veiculo_id, data)`
- `(veiculo_id, odometro)`
- `(veiculo_id, categoria, data)` em `despesas`

### Cliente — fluxo offline-first

1. UI cria lançamento.
2. Repositório grava localmente com status `pendente`.
3. UI atualiza imediatamente (otimista).
4. Worker envia a operação com chave de idempotência.
5. API confirma ou retorna conflito/erro de validação.
6. Repositório marca como sincronizado ou solicita correção do usuário.

### Escopo do offline (decisão D3) e princípios de sincronização

- **Decisão confirmada:** funcionamento offline é essencial, não um diferencial opcional. Cobre as cinco operações essenciais do MVP — cadastro de veículo, abastecimento, despesa, serviço e lembrete (RF-09, RN-09 em `docs/catalogo-funcionalidades-e-requisitos.md`) — não um subconjunto delas.
- **Persistência local:** o app mantém uma cópia local completa dos dados do usuário (banco embarcado no dispositivo), suficiente para criar, editar e consultar qualquer lançamento essencial sem rede.
- **Fila de sincronização:** toda alteração offline vira uma `OperacaoPendente` (`docs/modelo-de-dominio.md`, seção 2.6), enviada de forma assíncrona e idempotente quando a conectividade retorna; o usuário nunca é bloqueado esperando rede para registrar algo essencial.
- **Princípio geral de conflito (sem política fechada ainda):** como cada veículo tem só um proprietário no MVP (decisão D1), a maior parte dos conflitos vem do **mesmo usuário em dois dispositivos** editando o mesmo registro offline — não de múltiplos usuários concorrentes. Ainda assim, **a política exata de resolução (ex.: último a sincronizar vence, versão com timestamp mais recente, ou revisão manual) não foi decidida** e não deve ser presumida nem implementada antes dessa decisão — ver pendência em `docs/catalogo-funcionalidades-e-requisitos.md`, seção 7.2.

## 7. Segurança e privacidade

- TLS obrigatório; segredos fora do repositório.
- Access token de vida curta e refresh token protegido/revogável.
- Armazenamento seguro de tokens no dispositivo (keystore/keychain, nunca texto plano).
- Autorização sempre por posse/compartilhamento confirmado no servidor, nunca só pelo ID recebido do cliente.
- Validação de upload (tamanho, MIME real, extensão) se/quando anexos forem priorizados.
- Rate limit em autenticação e endpoints caros.
- Auditoria de alterações em dados financeiros (RNF-09).
- Minimização de dados pessoais; rota de exportação/exclusão conforme política de privacidade a definir.
- Nenhum asset, texto, marca, ícone ou código do aplicativo de referência é ou será incorporado.

## 8. Observabilidade e testabilidade

- Testes unitários para os serviços de domínio de cálculo (`CalculadoraDeConsumo`, `ConsolidadorDeCusto`, `PrevisorDeVencimento`) — prioridade máxima de cobertura (RNF-08).
- Testes de integração para autorização, idempotência e sincronização.
- Testes de widget/integração no Flutter para cadastro, lançamento e filtros.
- Testes de cenário offline/online e de conflito de sincronização.
- Métricas de erro, latência, fila de sincronização pendente e falhas de notificação.
- Migrations reversíveis ou estratégia de recuperação documentada por migration.

## 9. Decisões confirmadas e pendências que afetam esta arquitetura

**Confirmadas e já refletidas neste documento:** utilização pessoal sem compartilhamento (D1 — seção 6, dono único), mercado inicial Brasil/BRL/pt-BR (D2), funcionamento offline essencial cobrindo as cinco operações essenciais do MVP (D3 — seção 6). O produto será entregue completo por módulos, em incrementos com integração contínua; PostgreSQL foi aprovado para a persistência remota; SQLite permanece no dispositivo, sem decisão de exclusividade para alternativas futuras (D4).

O roadmap detalhado, suas dependências, decisões bloqueadoras e critérios de conclusão estão exclusivamente em `docs/catalogo-funcionalidades-e-requisitos.md`, seção 8. As decisões de sincronização mais recentes estão na seção “Estado e decisões aprovadas” e em `.planning/PROJECT.md`; eventuais divergências com perguntas históricas do catálogo não reabrem as decisões já tomadas. Detalhes ainda não definidos devem ser tratados nas fases correspondentes.
