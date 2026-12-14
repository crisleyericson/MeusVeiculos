# Phase 1: Fundação local e experiência base - Context

**Gathered:** 2026-12-14
**Status:** Ready for planning

<domain>
## Phase Boundary

Estabelecer a base Flutter local da Garagem: o aplicativo deve abrir e ser utilizável sem login ou internet, persistir dados de veículos de forma durável e versionada, acessar o armazenamento por contrato de repositório e apresentar a experiência base em PT-BR. Esta fase não implementa cadastro completo, edição, veículo principal, inativação/recuperação ou validação específica de plataforma; esses comportamentos pertencem às fases seguintes.

</domain>

<decisions>
## Implementation Decisions

### Persistência local
- **D-01:** Usar Drift sobre SQLite como persistência local da primeira entrega, com banco relacional tipado, schema versionado, migrações e transações — **Reversibility:** costly — a adoção define o adaptador local, schema e infraestrutura de migração que as fases seguintes reutilizarão.
- **D-02:** Usar um identificador estável opaco para veículos, sem expor sua representação na interface; o formato concreto deve ser escolhido pela implementação de acordo com o banco local — **Reversibility:** costly — a identidade persistida atravessa edição, inativação/recuperação e evolução futura.

### Estado e abertura
- **D-03:** Usar estado simples por tela, sem fixar Riverpod/Notifier nesta discussão; os estados observáveis devem distinguir carregando, vazio, dados e erro.
- **D-04:** Ao abrir o aplicativo, carregar a garagem e então mostrar o estado vazio orientado ou a garagem ativa conforme os dados locais; não criar uma tela inicial fixa nem restaurar a última visão como requisito desta fase.
- **D-05:** Em falha de leitura ou gravação local, mostrar erro explícito em PT-BR com ação de tentar novamente; nunca tratar falha como garagem vazia.

### Schema e evolução
- **D-06:** Criar schema versionado desde a primeira versão, com migração inicial e teste de upgrade, mesmo sem dados legados reais; não usar banco descartável como estratégia de produto.

### Plataforma
- **D-07 [informational]:** Android é a plataforma inicial proposta, ainda pendente de confirmação; esta fase deve manter a base Flutter compatível com a plataforma que for confirmada, sem transformar testes específicos de Android em compromisso definitivo.

### Claude's Discretion
- A pesquisa e o planejamento podem escolher a versão compatível de Flutter/Dart/Drift, a composição concreta do estado simples, o formato do ID opaco e a estrutura interna de pastas, desde que respeitem as decisões acima e as convenções do projeto.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Escopo e requisitos
- `docs/catalogo-funcionalidades-e-requisitos.md` §7 e §8 — decisões confirmadas, perguntas pendentes e roadmap oficial completo.
- `docs/convencoes.md` — idioma, identificadores, casing, testes e entrega modular.
- `.planning/PROJECT.md` — visão, limites e decisões da primeira entrega.
- `.planning/REQUIREMENTS.md` — requisitos FUND-01 a FUND-05 desta fase.
- `.planning/ROADMAP.md` — objetivo, dependências e critérios de sucesso da Fase 1.

### Arquitetura e pesquisa
- `docs/arquitetura.md` §1, §3, §5 e §6 — camadas Flutter, backend futuro, estrutura por funcionalidade e persistência/sincronização futura.
- `docs/modelo-de-dominio.md` §1, §2.1 e §3 — fronteira do contexto Veiculos e identidade por agregado.
- `.planning/research/SUMMARY.md` — síntese de stack, arquitetura, funcionalidades e riscos.
- `.planning/research/STACK.md` — recomendação Drift/SQLite e estratégia de testes.
- `.planning/research/ARCHITECTURE.md` — camadas, repositório e evolução futura.
- `.planning/research/PITFALLS.md` — durabilidade, migrações, estados e riscos.

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- Não há código de produto Flutter identificado no repositório; esta fase deverá criar a fundação inicial.

### Established Patterns
- A documentação existente estabelece identificadores em português sem acentuação e separação por funcionalidades; a UI não deve acessar banco ou transporte diretamente.
- O catálogo funcional é a fonte única do roadmap completo e não deve ser duplicado ou contradito.

### Integration Points
- A fundação criada nesta fase será consumida pelo módulo Garagem nas Fases 2–4.
- O contrato de repositório e o adaptador local devem permitir futura substituição/adição de API e sincronização sem acoplar a interface.

</code_context>

<specifics>
## Specific Ideas

- A primeira abertura deve levar diretamente ao carregamento da garagem; sem veículos, deve haver estado vazio orientado nas fases que implementarem o cadastro.
- Persistência local deve ser real e durável, não memória de sessão.
- Falhas de banco devem permanecer visíveis e recuperáveis por nova tentativa.

</specifics>

<deferred>
## Deferred Ideas

- Definir e implementar autenticação, backend, PostgreSQL e sincronização somente em fases futuras com decisões próprias.
- Confirmar a plataforma inicial; Android permanece proposta, não compromisso definitivo.
- Implementar cadastro detalhado, edição, veículo principal, inativação/recuperação e testes de ciclo de vida da plataforma nas fases correspondentes.

</deferred>

---

*Phase: 1-Fundação local e experiência base*
*Context gathered: 2026-12-14*
