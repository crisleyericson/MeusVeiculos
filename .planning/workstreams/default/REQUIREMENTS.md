# Requirements: MeusVeiculos — Fundação local e Garagem

**Defined:** 2026-12-14  
**Core Value:** O proprietário consegue cadastrar e controlar seus veículos localmente, sem depender de internet ou conta, com dados persistidos de forma confiável e prontos para sustentar os módulos futuros.

## v1 Requirements

Requisitos da primeira entrega autorizada: fundação local e módulo Garagem, com Android como plataforma inicial proposta, ainda pendente de confirmação.

### Fundação local

- [x] **FUND-01**: O usuário consegue abrir e utilizar o aplicativo sem autenticação e sem conexão com a internet.
- [x] **FUND-02**: Os dados dos veículos permanecem disponíveis após fechar e reabrir o aplicativo.
- [x] **FUND-03**: A persistência é acessada pela aplicação por meio de um contrato de repositório, sem acoplamento da interface ao banco local.
- [x] **FUND-04**: O banco local possui schema versionado e migrações testáveis.
- [x] **FUND-05**: A interface e as mensagens da garagem usam português brasileiro e formatação brasileira.

### Cadastro e consulta de veículos

- [ ] **VEIC-01**: O usuário consegue cadastrar um veículo informando apelido, marca, modelo, ano e odômetro inicial; o campo `ano` é único, obrigatório, inteiro e aceita valores entre 1886 e o ano corrente + 1.
- [ ] **VEIC-02**: A placa é opcional e, quando informada, usa caracteres ASCII, aceita os formatos brasileiros antigo ou Mercosul após normalização e é única entre todos os veículos cadastrados; ausência de placa não participa da unicidade.
- [ ] **VEIC-03**: O aplicativo rejeita ano inválido e odômetro inválido com mensagens claras em português brasileiro.
- [ ] **VEIC-04**: O aplicativo exibe um estado vazio orientado quando não há veículos ativos, com ação clara para cadastrar o primeiro veículo.
- [ ] **VEIC-05**: O usuário consegue listar e visualizar veículos ativos com resumo dos dados; registros legados com campos ausentes permanecem visíveis com a representação aprovada, sem valores fictícios.
- [ ] **VEIC-06**: O usuário consegue editar os dados de um veículo preservando sua identidade, inclusive complementar campos ausentes de registros legados.
- [ ] **VEIC-07**: O odômetro informado na edição não pode ser menor que o valor atual do veículo.

### Veículo principal e inativação

- [ ] **VEIC-08**: O usuário consegue definir no máximo um veículo ativo como principal.
- [ ] **VEIC-09**: O veículo principal aparece claramente identificado e priorizado na visão da garagem.
- [ ] **VEIC-10**: O usuário consegue inativar um veículo mediante confirmação; ele deixa de aparecer na garagem ativa sem remoção física.
- [ ] **VEIC-11**: O usuário consegue consultar e recuperar veículos inativos.
- [ ] **VEIC-12**: Ao inativar o veículo principal, o aplicativo remove sua condição de principal na mesma transação, não promove outro veículo automaticamente e permite definir outro principal posteriormente.
- [ ] **VEIC-13**: Quando não existe veículo principal, o aplicativo abre na visão geral da garagem.

### Qualidade e validação da plataforma inicial

- [ ] **QUAL-01**: As operações de cadastro, edição, definição de principal, inativação e recuperação possuem testes automatizados.
- [ ] **QUAL-02**: A primeira entrega é validada na plataforma confirmada, cobrindo cold start, fechamento e reabertura do aplicativo, persistência real dos veículos e funcionamento offline; Android é a proposta inicial, ainda pendente de confirmação.
- [ ] **QUAL-03**: A aplicação diferencia os estados de carregamento, vazio, dados disponíveis e erro.

## Reorganização estrutural independente

- [x] **MONO-01**: O projeto Flutter móvel é organizado integralmente em `src/mobile`, preservando seus artefatos autorizados.
- [x] **MONO-02**: A raiz mantém somente `.claude`, `.planning`, `docs`, `README.md` e `.gitignore`, sem criação de backend.
- [x] **MONO-03**: O projeto continua executável a partir de `src/mobile`, com comportamento existente preservado.
- [x] **MONO-04**: Schema, migrations, persistência local e assinatura/application ID permanecem preservados após a reorganização.
- [x] **MONO-05**: A reorganização não introduz credenciais versionadas e possui cinco checks de validação registrados.

## Evolução futura

- A distinção entre ano de fabricação e ano-modelo pode ser introduzida em uma evolução posterior; não faz parte da primeira entrega.

## v2 Requirements

### Evolução do produto

- **EVOL-01**: O aplicativo pode adicionar autenticação e contas de usuário após decisão específica de produto.
- **EVOL-02**: O aplicativo pode adicionar API, armazenamento remoto e sincronização após decisões específicas sobre persistência remota e conflitos.
- **EVOL-03**: O aplicativo pode separar ano de fabricação e ano-modelo em evolução futura.
- **EVOL-04**: O aplicativo pode adicionar busca de veículos quando a necessidade for validada com volume maior de veículos.

## Out of Scope

| Feature | Reason |
|---------|--------|
| Autenticação e contas | A primeira entrega valida o uso pessoal local sem exigir identidade remota. |
| Backend, API REST e PostgreSQL | Permanecem planejados para evolução, mas não podem bloquear a garagem inicial. |
| Sincronização automática ou manual | Depende de decisões futuras sobre autenticação, armazenamento remoto e conflitos. |
| Abastecimentos, despesas, receitas, manutenção, lembretes, dashboard e relatórios | São módulos posteriores do catálogo funcional oficial. |
| Backup, importação e exportação | Não são necessários para validar o primeiro fluxo local. |
| Busca de veículos | A garagem inicial terá escopo pequeno; adicionar busca quando houver necessidade real. |
| Compartilhamento familiar, equipes ou frotas | O escopo inicial é individual. |
| Dados de exemplo no primeiro acesso | O usuário deve iniciar com garagem vazia orientada. |
| Fotos e anexos | Não são necessários para validar cadastro e gerenciamento da garagem. |

## Traceability

Será preenchida durante a criação do roadmap. Cada requisito v1 deve ser associado a exatamente uma fase.

| Requirement | Phase | Status |
|-------------|-------|--------|
| MONO-01 | Phase 00 | Complete |
| MONO-02 | Phase 00 | Complete |
| MONO-03 | Phase 00 | Complete |
| MONO-04 | Phase 00 | Complete |
| MONO-05 | Phase 00 | Complete |
| FUND-01 | Phase 1 | Complete |
| FUND-02 | Phase 1 | Complete |
| FUND-03 | Phase 1 | Complete |
| FUND-04 | Phase 1 | Complete |
| FUND-05 | Phase 1 | Complete |
| VEIC-01 | Phase 2 | Complete |
| VEIC-02 | Phase 2 | Complete |
| VEIC-03 | Phase 2 | Complete |
| VEIC-04 | Phase 2 | Complete |
| VEIC-05 | Phase 2 | Complete |
| VEIC-06 | Phase 3 | Pending |
| VEIC-07 | Phase 3 | Pending |
| VEIC-08 | Phase 3 | Pending |
| VEIC-09 | Phase 3 | Pending |
| VEIC-10 | Phase 4 | Pending |
| VEIC-11 | Phase 4 | Pending |
| VEIC-12 | Phase 4 | Pending |
| VEIC-13 | Phase 3 | Pending |
| QUAL-01 | Phase 4 | Pending |
| QUAL-02 | Phase 4 | Pending |
| QUAL-03 | Phase 4 | Pending |

**Coverage:**
- v1 requirements: 21 total
- Mapped to phases: 21
- Unmapped: 0

---
*Requirements defined: 2026-12-14*
*Last updated: 2026-12-14 after product decision on year field and pending platform confirmation*
