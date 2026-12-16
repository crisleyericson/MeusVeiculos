---
phase: 03-edicao-e-veiculo-principal
plan: 02
subsystem: veiculo-principal
tags: [dart, flutter, drift, sqlite]
requires: [03-01]
provides: [single-primary, primary-confirmation, garage-sections]
affects: [phase-04]
tech-stack:
  added: []
  patterns: [Drift transaction, explicit confirmation, derived garage sections]
key-files:
  created: []
  modified:
    - src/mobile/lib/funcionalidades/veiculos/dominio/veiculo_repositorio.dart
    - src/mobile/lib/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart
    - src/mobile/lib/funcionalidades/veiculos/apresentacao/detalhes_veiculo_page.dart
    - src/mobile/lib/funcionalidades/veiculos/apresentacao/garagem_page.dart
    - src/mobile/test/funcionalidades/veiculos/veiculo_repositorio_local_test.dart
    - src/mobile/test/funcionalidades/veiculos/estado_garagem_test.dart
    - src/mobile/test/funcionalidades/veiculos/garagem_page_test.dart
decisions:
  - "definirPrincipal desmarca e marca ativos dentro de uma transação Drift"
  - "A UI exige confirmação explícita e separa Principal/Outros veículos"
metrics:
  duration: execution
  completed: 2026-12-15
  tasks: 3
  commits: 2
  plan_head_before: d4dd6dc
  plan_head_after: ca26365
status: complete
actuals:
  tokens: 7200
  tasks: 3
  commits: 2
---

# Phase 03 Plan 02: Principal único e garagem priorizada

Implementado principal único offline, com rollback transacional, confirmação explícita e seções de garagem derivadas do estado persistido.

## Tasks Completed

| Task | Description | Commit |
| --- | --- | --- |
| 1 | Principal único transacional e testes de rollback | f58ef30 |
| 2 | Confirmação explícita e seções da garagem | ca26365 |
| 3 | Estado sem principal preservado pela visão geral existente | ca26365 |

## Verification

- `cd src/mobile && flutter test test/funcionalidades/veiculos/veiculo_repositorio_local_test.dart` — PASS, 19 testes.
- Testes direcionados de garagem, estado e detalhes — PASS, 12 testes.
- `cd src/mobile && flutter analyze` — PASS sem erros; 9 avisos informativos preexistentes/estilísticos.
- `cd src/mobile && flutter test` — PASS, 46 testes.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Corrigida composição de predicados Drift**
- Encontrado durante Task 1.
- A versão instalada exige `Expression.and` para combinar filtros de id e ativo.
- Corrigido no adaptador local e coberto pelos testes de persistência.

**2. [Rule 3 - Blocking issue] Atualizados fakes após ampliar contrato**
- Fakes de widget tests receberam `definirPrincipal` vazio para manter compilação.

### Known limitations

- O warning preexistente do Drift sobre múltiplas instâncias de BancoLocal permanece no harness de testes.
- A confirmação de substituição usa a mensagem curta existente; a pergunta exata do primeiro principal é preservada.

## Known Stubs

Nenhum stub novo.

## Self-Check: PASSED

- Summary existe.
- Commits f58ef30 e ca26365 são ancestrais de HEAD.
- STATE.md e ROADMAP.md não foram alterados, conforme instrução do orquestrador.
