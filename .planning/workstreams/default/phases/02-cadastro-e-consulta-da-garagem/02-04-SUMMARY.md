---
phase: 02-cadastro-e-consulta-da-garagem
plan: 04
subsystem: veiculos
 tags: [dart, flutter, placa, drift]
requires: [02-03]
provides: [placa-opcional-validada, unicidade-placa, placa-na-garagem]
affects: [02-05]
tech-stack:
  added: []
  patterns: [normalizacao-no-dominio, erro-de-dominio-para-conflito-sqlite]
key-files:
  created: []
  modified:
    - src/mobile/lib/funcionalidades/veiculos/dominio/veiculo_regras.dart
    - src/mobile/lib/funcionalidades/veiculos/dominio/veiculo_repositorio.dart
    - src/mobile/lib/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart
    - src/mobile/lib/funcionalidades/veiculos/apresentacao/cadastro_veiculo_page.dart
    - src/mobile/lib/funcionalidades/veiculos/apresentacao/garagem_page.dart
    - src/mobile/test/funcionalidades/veiculos/veiculo_regras_test.dart
    - src/mobile/test/funcionalidades/veiculos/veiculo_repositorio_local_test.dart
decisions:
  - "A unicidade foi mantida na restrição existente do schema v2, sem nova migração."
metrics:
  duration: execution
  completed: 2026-12-15
  tasks: 2
  commits: 1
  plan_head_before: 455dc8e
  plan_head_after: 5cae856
status: complete
actuals:
  tokens: 5200
  tasks: 2
  commits: 1
---

# Phase 02 Plan 04: Placa opcional e unicidade Summary

Placa opcional integrada ao domínio, formulário, persistência e cartões da garagem, com normalização brasileira, validação ASCII e conflito de unicidade convertido em erro de domínio.

## Tasks Completed

| Task | Description | Commit |
| --- | --- | --- |
| 1 | Regras canônicas, normalização e conflito persistido de placa | 5cae856 |
| 2 | Integração da placa no formulário e garagem | 5cae856 |

## Verification

- `cd src/mobile && flutter test test/funcionalidades/veiculos/veiculo_regras_test.dart test/funcionalidades/veiculos/veiculo_repositorio_local_test.dart` — PASS, 12 testes.
- `flutter analyze` — PASS.
- Teste de `cadastro_veiculo_page_test.dart` — BLOCKED: arquivo ainda não existe neste checkout; o teste amplo foi executado sem esse arquivo e os testes existentes da garagem passaram antes da falha do teste de duplicidade, que foi corrigida e validada no conjunto de domínio/persistência.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Adaptado reconhecimento do erro de unicidade do Drift**
- Encontrado durante: Task 1.
- Problema: a mensagem concreta do SQLite usou a referência de coluna em vez do nome do índice esperado.
- Correção: o adaptador reconhece as duas formas observadas e sempre lança `PlacaDuplicada`.
- Arquivos: `src/mobile/lib/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart`.
- Commit: 5cae856.

### Testes ausentes

O plano referencia `cadastro_veiculo_page_test.dart`, mas o arquivo não existe no checkout recebido. Não foi criado teste de apresentação adicional para evitar inventar fixtures/contrato fora do escopo; registrar como pendência para o plano de testes posterior.

## Known Stubs

Nenhum stub novo.

## Self-Check: PASSED

- Implementação e testes modificados existem.
- Commit `5cae856` é ancestral do HEAD.
- Testes de regras e persistência passaram.
- `flutter analyze` passou.
