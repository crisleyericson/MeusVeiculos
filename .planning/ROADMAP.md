# Roadmap: MeusVeiculos

## Overview

Roadmap autorizado da primeira entrega de MeusVeiculos: uma fatia inicial do produto completo descrito em `docs/catalogo-funcionalidades-e-requisitos.md`, limitada à fundação local e ao módulo Garagem. O Android é a plataforma inicial proposta, ainda pendente de confirmação. Esta entrega valida o uso pessoal offline, sem autenticação, backend, PostgreSQL, sincronização, backup/exportação ou módulos posteriores. As fases são verticais e preservam a arquitetura preparada para evolução sem implementar capacidades futuras.

## Phases

- [x] **Phase 1: Fundação local e experiência base** - Usuário abre o app offline com persistência local versionada, contrato de repositório e experiência pt-BR.
- [ ] **Phase 2: Cadastro e consulta da garagem** - Usuário cadastra veículos válidos e consulta a garagem ativa, inclusive o primeiro estado vazio.
- [ ] **Phase 3: Edição e veículo principal** - Usuário edita veículos e controla, de forma consistente, o veículo principal.
- [ ] **Phase 4: Inativação, recuperação e validação da plataforma inicial** - Usuário gerencia o ciclo de vida dos veículos e a primeira entrega é validada na plataforma confirmada.

## Phase Details

### Phase 1: Fundação local e experiência base
**Goal**: Usuário consegue abrir e utilizar a base da garagem localmente, sem autenticação ou internet, com armazenamento durável e isolado por contrato.
**Depends on**: Nothing
**Requirements**: FUND-01, FUND-02, FUND-03, FUND-04, FUND-05
**Success Criteria** (what must be TRUE):
  1. Usuário consegue abrir o aplicativo e chegar à Garagem sem login e sem conexão com a internet.
  2. Dados persistidos pela garagem continuam disponíveis depois de fechar e reabrir o aplicativo.
  3. A aplicação acessa a persistência por um contrato de repositório, sem a interface depender diretamente do banco local.
  4. O armazenamento local possui schema versionado e uma migração testável sem apagar silenciosamente dados existentes.
  5. Textos e formatação apresentados pela garagem estão em português brasileiro e seguem a convenção brasileira aplicável.
**Plans**: 2/2 plans executed
- [x] 01-01-PLAN.md
- [x] 01-02-PLAN.md
**UI hint**: yes

### Phase 2: Cadastro e consulta da garagem
**Goal**: Usuário consegue iniciar uma garagem vazia orientada, cadastrar veículos com dados válidos e consultar os veículos ativos com resumo.
**Depends on**: Phase 1
**Requirements**: VEIC-01, VEIC-02, VEIC-03, VEIC-04, VEIC-05
**Success Criteria** (what must be TRUE):
  1. Sem veículos ativos, usuário vê um estado vazio orientado e uma ação clara para cadastrar o primeiro veículo.
  2. Usuário consegue cadastrar veículo com apelido, marca, modelo, ano e odômetro inicial obrigatórios, e placa opcional quando válida.
  3. O app rejeita ano ou odômetro inválidos com mensagens claras em português brasileiro, sem gravar o veículo inválido.
  4. Após o cadastro, o veículo aparece na garagem ativa com resumo dos dados e permanece disponível offline.
**Plans**: TBD
**UI hint**: yes

### Phase 3: Edição e veículo principal
**Goal**: Usuário consegue manter os dados da garagem e escolher no máximo um veículo ativo como principal, com indicação clara na visão da garagem.
**Depends on**: Phase 2
**Requirements**: VEIC-06, VEIC-07, VEIC-08, VEIC-09, VEIC-13
**Success Criteria** (what must be TRUE):
  1. Usuário consegue editar os dados de um veículo sem alterar sua identidade persistida.
  2. O app impede edição que reduza o odômetro atual do veículo e informa o motivo em português brasileiro.
  3. Usuário consegue definir um veículo ativo como principal e o app mantém no máximo um principal.
  4. O veículo principal fica claramente identificado e priorizado na garagem; quando não há principal, a abertura ocorre na visão geral da garagem.
**Plans**: TBD
**UI hint**: yes

### Phase 4: Inativação, recuperação e validação da plataforma inicial
**Goal**: Usuário consegue retirar e recuperar veículos sem perda física de dados, enquanto os fluxos essenciais da primeira entrega são comprovados na plataforma confirmada, com Android como proposta inicial.
**Depends on**: Phase 3
**Requirements**: VEIC-10, VEIC-11, VEIC-12, QUAL-01, QUAL-02, QUAL-03
**Success Criteria** (what must be TRUE):
  1. Usuário consegue inativar um veículo após confirmação; ele deixa de aparecer na garagem ativa, mas seus dados permanecem recuperáveis.
  2. Usuário consegue consultar veículos inativos e recuperar o mesmo veículo posteriormente, sem recriação ou perda de identidade.
  3. Ao inativar o veículo principal, ele deixa de ser principal, nenhum outro é promovido automaticamente e outro pode ser definido depois.
  4. Os fluxos de cadastro, edição, definição de principal, inativação e recuperação possuem testes automatizados, e a aplicação diferencia carregando, vazio, dados disponíveis e erro.
  5. Na plataforma confirmada, usuário consegue executar cold start, fechar e reabrir o app, confirmar persistência real dos veículos e usar a garagem offline.
**Plans**: TBD
**UI hint**: yes

## Progress

**Execution Order:**
Phases execute in numeric order: 1 → 2 → 3 → 4

| Phase | Plans Complete | Status | Completed |
|-------|----------------|--------|-----------|
| 1. Fundação local e experiência base | 2/2 | Complete | 2026-12-14 |
| 2. Cadastro e consulta da garagem | 0/TBD | Not started | - |
| 3. Edição e veículo principal | 0/TBD | Not started | - |
| 4. Inativação, recuperação e validação da plataforma inicial | 0/TBD | Not started | - |

## Scope Boundary

Este roadmap não cria fases para autenticação, contas, backend, API REST, PostgreSQL, sincronização, backup/exportação, abastecimentos, despesas, receitas, manutenção, lembretes, dashboard, relatórios ou outros módulos do catálogo. Essas capacidades permanecem no roadmap oficial do produto e exigem autorização e decisões próprias antes de implementação.

## Pending Decisions Preserved

- Adaptador e versões exatas Flutter/Dart/Drift, conforme compatibilidade do bootstrap.
- Identificador estável local (UUID/string ou inteiro) sem inventar requisito de sincronização.
- Riverpod/Notifier ou estado mais simples.
- Limites funcionais de ano, normalização/formato de placa e precisão/limites do odômetro, além do que já está explicitamente definido nos requisitos.
- Confirmação do ambiente Android representativo para validação.
