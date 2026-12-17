---
phase: 02-cadastro-e-consulta-da-garagem
plan: 02
subsystem: persistencia-veiculos
tags: [dart, flutter, drift, sqlite, migracao]
requires: [02-01]
provides: [schema-v2, migracao-v1-v2, adaptador-drift]
affects: [02-03, 02-04]
tech-stack:
  added: []
  patterns: [nullable legacy-compatible columns, single incremental migration, unique nullable plate index]
key-files:
  created: []
  modified:
    - src/mobile/lib/funcionalidades/veiculos/dados/tabelas/veiculos.dart
    - src/mobile/lib/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart
    - src/mobile/lib/nucleo/armazenamento/banco_local.dart
    - src/mobile/lib/nucleo/armazenamento/banco_local.g.dart
    - src/mobile/test/nucleo/armazenamento/migracao_test.dart
    - src/mobile/test/funcionalidades/veiculos/veiculo_repositorio_local_test.dart
decisions:
  - "Schema de producao avancou de v1 para v2 com uma unica migracao incremental, preservando colunas e registros legados."
  - "Campos de cadastro ausentes em v1 permanecem nullable/null; placa normalizada recebe indice unico nullable."
metrics:
  duration: "execution"
  completed: 2026-12-15
  tasks: 2
  commits: 1
  plan_head_before: 1771049
  plan_head_after: 955059a
status: complete
actuals:
  tokens: 4200
  tasks: 2
  commits: 1
---

# Phase 02 Plan 02: Persistencia Drift e migracao Summary

Schema Drift v2 e adaptador local implementados para preservar registros v1, mapear campos legados e suportar cadastro persistido sem expor tipos Drift ao dominio.

## Tasks Completed

| Task | Description | Commit |
| --- | --- | --- |
| 1 | Declarar schema v2, migracao unica v1->v2 e codigo gerado | 955059a |
| 2 | Implementar adaptador local e atualizar testes de persistencia | 955059a |

## Verification

- `cd src/mobile && dart run build_runner build --delete-conflicting-outputs` — PASS.
- `cd src/mobile && flutter test test/nucleo/armazenamento/migracao_test.dart` — PASS, 3 testes.
- `cd src/mobile && flutter test test/funcionalidades/veiculos/veiculo_repositorio_local_test.dart` — PASS, 5 testes.
- `git diff --check` — PASS.

O teste de reabertura do repositório existente usa banco em memoria e portanto não comprova durabilidade entre instancias; a durabilidade do arquivo real e coberta pelo teste de BancoLocal e a cobertura de migração existente.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Atualizadas expectativas de schema obsoletas**
- **Encontrado durante:** Task 1 e Task 2
- **Problema:** Testes existentes ainda esperavam schemaVersion 1 após a migração real para v2.
- **Correção:** Expectativas ajustadas para schemaVersion 2.
- **Arquivos:** `src/mobile/test/nucleo/armazenamento/migracao_test.dart`, `src/mobile/test/funcionalidades/veiculos/veiculo_repositorio_local_test.dart`
- **Commit:** 955059a

## Known Stubs

Nenhum stub novo.

## Self-Check: PASSED

- Arquivos modificados existem.
- Commit `955059a` é ancestral do HEAD.
- Testes direcionados passaram.
- Nenhuma alteracao nao relacionada permaneceu na worktree.
