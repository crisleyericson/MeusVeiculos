---
phase: 01-funda-o-local-e-experi-ncia-base
plan: 01
subsystem: armazenamento-local
tags: [flutter, drift, sqlite, drift_flutter, migracao, durabilidade]
requires: []
provides:
  - Bootstrap Flutter (Android) com pacote meus_veiculos
  - BancoLocal Drift/SQLite schemaVersion=1 aberto via drift_flutter no diretorio privado da plataforma
  - Tabela veiculos com id opaco estavel
  - Fixture sintetica isolada e testes de durabilidade/migracao
affects: [01-02, 01-03, fase-02]
tech-stack:
  added:
    - drift ^2.36.0
    - drift_flutter ^0.3.1
    - path_provider ^2.1.6
    - drift_dev ^2.36.0 (dev)
    - build_runner ^2.17.1 (dev)
  patterns:
    - Persistencia isolada em lib/nucleo/armazenamento; UI sem import de drift
    - Migracao provada por fixture sintetica em test/, schema de producao em v1
key-files:
  created:
    - pubspec.yaml
    - pubspec.lock
    - lib/main.dart
    - lib/nucleo/armazenamento/banco_local.dart
    - lib/nucleo/armazenamento/banco_local.g.dart
    - lib/funcionalidades/veiculos/dados/tabelas/veiculos.dart
    - test/nucleo/armazenamento/migracao_test.dart
    - test/nucleo/armazenamento/fixtures/base_fixture_migracao.dart
    - test/nucleo/armazenamento/fixtures/base_fixture_migracao.g.dart
    - test/nucleo/armazenamento/fixtures/drift_schemas/drift_schema_v1.json
    - test/nucleo/armazenamento/fixtures/drift_schemas/drift_schema_v2.json
    - test/nucleo/armazenamento/fixtures/generated_migrations/schema.dart
    - test/nucleo/armazenamento/fixtures/generated_migrations/schema_v1.dart
    - test/nucleo/armazenamento/fixtures/generated_migrations/schema_v2.dart
  modified:
    - .gitignore
decisions:
  - "ID opaco: TextColumn gerado por dart:math (timestamp base36 + Random.secure), sem dependencia uuid"
  - "schemaVersion de producao permanece 1; migracao provada apenas por fixture sintetica (D-06)"
  - "Plataforma Android apenas no flutter create; outras podem ser adicionadas apos confirmacao (D-07)"
metrics:
  completed: 2026-12-14
status: complete
actuals:
  tasks: 3
  commits: 3
plan_head_before: 46bbac6
plan_head_after: 82a86f20945a5595d00405c79825b4122d61fc27
---

# Phase 01 Plan 01: Fundacao local Summary

Bootstrap Flutter com banco local Drift/SQLite (schemaVersion=1, tabela `veiculos` com id opaco) aberto via drift_flutter no diretorio privado da plataforma, com testes de durabilidade real (fechar/reabrir) e de mecanismo de migracao via fixture sintetica isolada.

## Tarefas

| Task | Commit | Resultado |
|---|---|---|
| 1 Bootstrap + fundacao | 8610de1 | `flutter pub get` e grep do .gitignore: PASS |
| 2 Geracao Drift | 7ae7b71 | `dart run build_runner build`: PASS; `flutter analyze`: sem issues |
| 3 Durabilidade + migracao (TDD) | 82a86f2 | `flutter test migracao_test.dart`: 3/3 PASS |

Verificacao final: `flutter analyze` sem issues; `flutter test` (suite completa) 3/3 PASS.

## Deviations from Plan

**1. [Rule 3 - Bloqueio] Tipo gerado `Veiculo` (nao `VeiculosData`)**
- Encontrado na Task 2: o Drift gerou a classe de linha `Veiculo`; ajustado `buscarVeiculoPorId` e o lint `use_super_parameters`. Corrigido no commit da Task 1 (amend, antes de qualquer outro commit dependente).

**2. [Rule 2 - Funcionalidade minima] `inserirVeiculo` e `buscarVeiculoPorId` em BancoLocal**
- Necessarios para o teste de durabilidade exigido na Task 3. Nao constituem o contrato de repositorio (FUND-03, outro plano).

**3. Arquivos extras alem de `files_modified`**
- `drift_schemas/*.json` e `generated_migrations/*.dart` (saida obrigatoria de `drift_dev schema dump/generate` para SchemaVerifier), `.metadata`, `analysis_options.yaml` e `android/` (saida de `flutter create`), `path_provider` como dependencia direta explicita (usada em `getApplicationSupportDirectory`).
- `test/widget_test.dart` padrao do `flutter create` removido (testava o app contador substituido).

**4. Task 3 TDD:** fixture e testes foram escritos juntos e executados uma unica vez (verde); nao houve commit RED separado.

## Itens nao executados (ferramenta indisponivel)

- `gsd_run` nao existe neste ambiente: STATE.md e ROADMAP.md **nao** foram atualizados (nem `requirements mark-complete`). O orquestrador deve reconciliar.
- Validacao de APK/dispositivo Android nao executada (plataforma ainda nao confirmada, D-07).

## Known Stubs

`lib/main.dart` exibe apenas um `Scaffold` com texto fixo "Meus Veiculos" como placeholder; carregamento/estado vazio/erro (D-03, D-04, D-05) pertencem a planos seguintes da fase. Nao impede o objetivo deste plano.

## Threat Flags

Nenhum novo. T-01-01/T-01-02 mitigados: migracao validada por SchemaVerifier; escritas aguardadas e reabertura testada; erros de abertura logados com mensagem generica sem caminho/SQL.

## Self-Check: PASSED

Arquivos-chave presentes e commits 8610de1, 7ae7b71, 82a86f2 ancestrais de HEAD; schemaVersion de producao = 1; `lib/` nao importa a fixture; `main.dart` nao importa drift.
