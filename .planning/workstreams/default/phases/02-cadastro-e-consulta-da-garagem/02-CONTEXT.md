# Phase 2: Cadastro e consulta da garagem - Context

**Gathered:** 2026-12-15
**Status:** Ready for planning

<domain>
## Phase Boundary

Entregar o fluxo de garagem vazia, cadastro de veículos válidos e consulta dos veículos ativos, mantendo persistência local offline e a separação entre domínio, repositório, persistência e apresentação. Esta fase não implementa edição, exclusão, inativação, recuperação, veículo principal, filtros avançados, fotografias, catálogos de marcas/modelos, backend, autenticação ou sincronização.

</domain>

<decisions>
## Implementation Decisions

### Formulário de cadastro
- **D-01:** Usar uma única tela de cadastro, sem etapas intermediárias, com os campos nesta ordem: apelido, marca, modelo, ano, placa opcional e odômetro inicial em quilômetros.
- **D-02:** Marca e modelo são campos de texto livre, sem catálogos externos, FIPE, APIs ou conectividade.
- **D-03:** Usar teclado adequado ao tipo de campo, navegação natural, identificação clara dos obrigatórios, ação principal “Salvar veículo” e ação secundária de cancelamento.
- **D-04:** Ao cancelar ou voltar sem alterações, retornar diretamente à garagem; com dados preenchidos ou modificados, solicitar confirmação antes de descartar. Não persistir rascunhos nesta fase.

### Validação e normalização
- **D-05:** Apelido, marca e modelo são obrigatórios; remover espaços excedentes nas extremidades, rejeitar vazio/espaços e preservar a grafia informada. Apelidos repetidos são permitidos.
- **D-06:** Ano é inteiro, sem decimais, entre 1886 e o ano corrente + 1; o limite superior é calculado dinamicamente.
- **D-07:** Odômetro inicial é obrigatório e inteiro em quilômetros; aceita zero; rejeita negativos, frações e valores inválidos; não recebe limite máximo arbitrário além dos limites seguros do tipo de dado.
- **D-08:** Apresentar odômetro com formatação brasileira, como “27.600 km”, mas persistir numericamente sem separadores.
- **D-09:** Placa é opcional; normalizar para maiúsculas, removendo espaços e hífen; validar os padrões brasileiro antigo e Mercosul; armazenar sem máscara; exibir antiga como `ABC-1234` e Mercosul como `ABC1D23`; não consultar serviços externos.
- **D-10:** Não permitir dois veículos com a mesma placa normalizada, entre todos os veículos cadastrados, inclusive inativos. Placa ausente não participa da unicidade. A futura inativação não libera automaticamente a placa e a recuperação preservará a identidade original; não implementar esses fluxos agora.
- **D-26:** Após a normalização de D-09, aceitar apenas caracteres ASCII e os padrões `^[A-Z]{3}[0-9]{4}$` (antiga) ou `^[A-Z]{3}[0-9][A-Z][0-9]{2}$` (Mercosul).
- **D-27:** Registros legados do schema v1 preservam id, ativo, principal e timestamps; os seis campos inexistentes permanecem ausentes/null. Registros ativos legados aparecem na garagem e no detalhe como `Veículo com cadastro incompleto` quando não houver apelido e `Não informado` para marca, modelo, ano e odômetro ausentes; placa ausente segue D-09. Não exibir odômetro ausente como zero. Ordenar também esses registros de forma determinística. A complementação desses dados pertence à edição da Fase 3, sem iniciar essa capacidade agora.
- **D-11:** Exibir mensagens específicas de validação em PT-BR próximas aos campos correspondentes; preservar os dados preenchidos após erro de validação ou falha de persistência.

### Garagem ativa e detalhes
- **D-12:** Exibir veículos ativos em cartões compactos e legíveis, com apelido em destaque, marca/modelo, ano, placa quando informada e odômetro atual em quilômetros.
- **D-13:** Nesta fase, o odômetro atual é o odômetro inicial cadastrado. Não exibir valores fictícios quando não houver placa.
- **D-14:** Ordenar inicialmente por apelido em ordem alfabética sem distinção entre maiúsculas/minúsculas, usando critério secundário determinístico para apelidos iguais.
- **D-15:** Ao selecionar um veículo, abrir tela de detalhes somente leitura com todos os dados cadastrados.
- **D-16:** Manter ação para cadastrar novos veículos quando já houver registros.

### Estado vazio e fluxo após cadastro
- **D-17:** Quando não houver veículos ativos, exibir o título “Sua garagem está vazia”, a descrição “Cadastre seu primeiro veículo para começar a gerenciar seus registros.” e a ação “Cadastrar veículo”.
- **D-18:** Após salvar com sucesso, persistir localmente, retornar automaticamente à garagem, atualizar a lista sem reinicialização e exibir confirmação discreta “Veículo cadastrado com sucesso.”
- **D-19:** Permitir novo cadastro pela ação disponível na garagem.
- **D-20:** Durante a gravação, impedir submissões duplicadas. Em falha, permanecer no formulário, preservar os dados e permitir nova tentativa.

### Experiência, arquitetura e qualidade
- **D-21:** Preservar tema, componentes e convenções visuais existentes, priorizando mobile-first, legibilidade, acessibilidade, navegação simples, feedback de carregamento e distinção clara entre carregando, vazio, dados e erro. Manter compatibilidade Android e Windows e funcionamento offline.
- **D-22:** Não introduzir bibliotecas de UI ou gerenciamento de estado sem necessidade comprovada.
- **D-23:** Preservar Drift/SQLite, contrato de repositório, identificador opaco estável, estado simples por tela, schema versionado e separação entre domínio, persistência e apresentação.
- **D-24:** Aplicar TDD às regras de negócio relevantes e manter o projeto Flutter em `src/mobile`, com GSD na raiz.
- **D-25:** Não implementar backend, autenticação ou sincronização.

### Claude's Discretion
- A pesquisa e o planejamento podem escolher a composição concreta de widgets, detalhes de layout dos cartões e da tela somente leitura, mensagens adicionais de erro além das mensagens específicas exigidas, e a forma interna de implementar a unicidade da placa, desde que preservem as decisões acima e avaliem a futura inativação/recuperação.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Escopo e requisitos
- `.planning/PROJECT.md` — visão, limites, arquitetura evolutiva e restrições da primeira entrega.
- `.planning/REQUIREMENTS.md` — requisitos `VEIC-01` a `VEIC-05` desta fase; `VEIC-06` em diante permanece em fases futuras.
- `.planning/ROADMAP.md` — objetivo, dependências, critérios de sucesso e fronteira da Fase 2.
- `docs/catalogo-funcionalidades-e-requisitos.md` §7 e §8 — fonte oficial do escopo funcional e decisões do produto completo; não ampliar a Fase 2 para capacidades futuras.
- `docs/convencoes.md` — idioma, identificadores, casing, testes e entrega modular.

### Arquitetura e domínio
- `docs/arquitetura.md` §1, §3, §5 e §6 — camadas Flutter, organização por funcionalidade, persistência e evolução futura.
- `docs/modelo-de-dominio.md` §1, §2.1 e §3 — fronteira do contexto Veiculos e identidade por agregado.
- `.planning/phases/01-funda-o-local-e-experi-ncia-base/01-CONTEXT.md` — decisões da Fase 1 sobre Drift/SQLite, identificador opaco, estados da tela e contrato de repositório.
- `.planning/phases/00-reorganizacao-monorepo/00-CONTEXT.md` — layout atual autorizado do monorepo e preservação de `src/mobile`.

### Implementação existente
- `src/mobile/lib/funcionalidades/veiculos/dominio/veiculo.dart` — modelo de domínio existente.
- `src/mobile/lib/funcionalidades/veiculos/dominio/veiculo_repositorio.dart` — contrato de repositório existente.
- `src/mobile/lib/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart` — adaptador local existente.
- `src/mobile/lib/funcionalidades/veiculos/dados/tabelas/veiculos.dart` — tabela Drift existente.
- `src/mobile/lib/funcionalidades/veiculos/apresentacao/estado_garagem.dart` — estados atuais de carregamento, vazio, dados e erro.
- `src/mobile/lib/funcionalidades/veiculos/apresentacao/garagem_page.dart` — tela base da garagem a evoluir.
- `src/mobile/test/funcionalidades/veiculos/estado_garagem_test.dart` — testes de estado existentes.
- `src/mobile/test/funcionalidades/veiculos/garagem_page_test.dart` — testes da apresentação existentes.
- `src/mobile/test/funcionalidades/veiculos/veiculo_repositorio_local_test.dart` — testes do repositório local existentes.

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `src/mobile/lib/funcionalidades/veiculos/dominio/veiculo.dart`: modelo de veículo e identidade persistida a ser preservada e estendida somente quando necessário.
- `src/mobile/lib/funcionalidades/veiculos/dominio/veiculo_repositorio.dart`: contrato para manter a UI desacoplada do Drift.
- `src/mobile/lib/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart`: ponto de integração da persistência local offline.
- `src/mobile/lib/funcionalidades/veiculos/apresentacao/estado_garagem.dart`: estados explícitos já existentes.
- `src/mobile/lib/funcionalidades/veiculos/apresentacao/garagem_page.dart`: base visual e de navegação da garagem.

### Established Patterns
- Organização por funcionalidade em `src/mobile/lib/funcionalidades/veiculos`.
- Persistência Drift/SQLite atrás de contrato de repositório.
- Estado simples por tela, distinguindo carregando, vazio, dados e erro.
- Interface e mensagens em português brasileiro.
- Testes existentes para estado, página, persistência e migração.

### Integration Points
- A tela base da garagem precisa conectar a ação de cadastro ao formulário e recarregar a lista após sucesso.
- O repositório local e a tabela Drift precisam suportar criação, consulta ativa, normalização/unicidade de placa e detalhes sem quebrar schema/migrações.
- O modelo de domínio deve manter o identificador opaco estável para futuras fases de edição, principal e ciclo de vida.

</code_context>

<specifics>
## Specific Ideas

- O primeiro acesso deve comunicar explicitamente “Sua garagem está vazia” e orientar o cadastro.
- O formulário deve ser uma tela única, com “Salvar veículo” e cancelamento protegido contra descarte acidental.
- Após o cadastro, a garagem deve atualizar imediatamente e confirmar discretamente o sucesso.
- A consulta deve usar cartões compactos e uma tela de detalhes somente leitura.
- A placa ausente não deve gerar placeholder ou valor fictício.

</specifics>

<deferred>
## Deferred Ideas

- Edição de veículos — Phase 3.
- Veículo principal e priorização do principal — Phase 3.
- Inativação, recuperação e regras completas do ciclo de vida — Phase 4.
- Backend, autenticação, sincronização, catálogos externos, FIPE, fotografias e filtros avançados — fora da primeira entrega/fases futuras.

</deferred>

---

*Phase: 2-Cadastro e consulta da garagem*
*Context gathered: 2026-12-15*
