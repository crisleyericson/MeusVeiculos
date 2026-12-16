## ISSUES FOUND

**Fase:** 03 — Edição e veículo principal
**Planos verificados:** 03-01, 03-02
**Status:** Revisão independente encontrou 2 blocker(s) e 1 warning(s).

### Blockers

**1. [research_resolution] O RESEARCH.md não pode manter perguntas abertas sem resolução formal**
- **Plano:** fase-level (`03-RESEARCH.md`)
- **Propriedade obrigatória:** Todas as questões em `## Open Questions` devem estar resolvidas, com a seção marcada `## Open Questions (RESOLVED)` ou cada questão com marcador `RESOLVED`.
- **Evidência:** `03-RESEARCH.md:281-296` mantém três perguntas sem marcador de resolução, incluindo a política para `odometroInicialKm == null`, a confirmação do primeiro principal e o resultado de rota. Embora `03-CONTEXT.md:47-50` registre D-19, D-20 e D-21 como decisões posteriores, o artefato de pesquisa consumido pelos planos ainda declara essas questões como `DECISION NEEDED`/`Recommendation`; a resolução formal exigida pelo gate não está presente.
- **Exemplo de correção:** Atualizar o artefato de pesquisa para registrar D-19, D-20 e D-21 como resoluções formais e marcar a seção como resolvida, sem reabrir decisões já bloqueadas pelo contexto.

**2. [traceability] Todo artefato declarado como produzido deve estar rastreável em `files_modified`**
- **Plano:** `03-01-PLAN.md`
- **Tarefa:** 3
- **Propriedade obrigatória:** Cada arquivo produzido por tarefas/artifacts deve aparecer em `files_modified` do plano que o entrega.
- **Evidência:** `03-01-PLAN.md:37` e `:108` declaram `src/mobile/test/funcionalidades/veiculos/estado_garagem_test.dart` como artefato produzido pela Task 3, e a própria Task 3 o lista em `files`; porém `03-01-PLAN.md:7-19` não o inclui em `files_modified`. Isso deixa a recarga de garagem D-20 fora da declaração formal de arquivos modificados do plano.
- **Exemplo de correção:** Incluir o caminho exato em `files_modified` (ou remover/reconciliar a declaração do artefato, mantendo a cobertura executável).

### Warnings

**1. [task_completeness] Teste de rollback não possui mecanismo de falha especificado**
- **Plano:** `03-02-PLAN.md`
- **Tarefa:** 1
- **Propriedade obrigatória:** A verificação deve tornar mensurável a aceitação alegada, incluindo como o cenário de falha/rollback é provocado.
- **Evidência:** `03-02-PLAN.md:54-58` exige “rollback completo” e `:55-56` afirma que o teste cobre rollback, mas a ação não define uma falha injetável, repositório/banco de teste ou operação que possa falhar entre desmarcar e marcar. O comando pode passar sem provar o comportamento de rollback se o teste não conseguir induzir a falha.
- **Exemplo de correção:** Especificar no action/acceptance/done um cenário determinístico de erro durante a transação e a asserção de que o principal anterior permanece intacto.

### Cobertura confirmada

| Requisito | Plano | Situação |
|---|---|---|
| VEIC-06 | 03-01 | Coberto por atualização por `id`, formulário de edição e complementação de legado |
| VEIC-07 | 03-01 | Coberto por regra de não regressão e testes direcionados |
| VEIC-08 | 03-02 | Coberto por `definirPrincipal` transacional e filtro de ativos |
| VEIC-09 | 03-02 | Coberto por seções `Principal`/`Outros veículos` e priorização |
| VEIC-13 | 03-02 | Coberto por visão geral sem promoção automática |

### Outras verificações

- Tipos de tarefa: suportados (`auto`, TDD); cada tarefa executável possui `files`, `action`, `verify`, `acceptance_criteria` e `done`.
- Dependências/waves: válidas; `03-02` depende de `03-01` e está na Wave 2.
- Decisões bloqueadas: D-01–D-21 aparecem nas ações/must_haves pertinentes; o texto aprovado de D-21 está preservado.
- Must-haves, proibições e limites offline/sem novas bibliotecas estão representados.
- Cada comando automatizado possui `fails_when` imediato e `[VALIDATED: ...]`; não foi identificado comando com direção de falha ausente.
- O escopo de tarefas está dentro do limite (3 tarefas por plano), e os artefatos principais possuem seção estruturada `artifacts`.
- `CLAUDE.md` não existe na raiz; convenções aplicáveis foram verificadas em `docs/convencoes.md`.
- Não há `PATTERNS.md` fornecido para esta fase; conformidade de padrões não foi aplicável.

### Structured Issues

```yaml
issues:
  - plan: null
    dimension: research_resolution
    severity: blocker
    required_property: "Todas as questões abertas da pesquisa estão formalmente resolvidas"
    description: "03-RESEARCH.md mantém Open Questions sem marcador RESOLVED, embora D-19, D-20 e D-21 tenham sido decididas em CONTEXT.md"
    fix_hint: "Registrar as resoluções no RESEARCH.md e marcar a seção como resolvida"
  - plan: "03-01"
    dimension: traceability
    severity: blocker
    required_property: "Todo arquivo produzido por tarefa ou artifacts aparece em files_modified"
    description: "estado_garagem_test.dart é produzido/listado pela Task 3, mas ausente de files_modified"
    task: 3
    fix_hint: "Reconciliar files_modified com os arquivos efetivamente produzidos"
  - plan: "03-02"
    dimension: task_completeness
    severity: warning
    required_property: "A aceitação de rollback é demonstrada por um cenário de falha determinístico"
    description: "Task 1 exige rollback, mas não especifica como provocar falha durante a transação"
    task: 1
    fix_hint: "Descrever mecanismo de injeção de falha e asserção de preservação do principal anterior"
```

### Recommendation

2 blocker(s) e 1 warning requerem revisão dos planos/artefato de pesquisa antes da execução.
