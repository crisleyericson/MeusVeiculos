---
phase: 03-edicao-e-veiculo-principal
plan: 04
subsystem: veiculos
status: complete
tags: [flutter, navigation, widget-tests, tdd, gap-closure, D-20]
requires: [03-01, 03-02, 03-03]
provides: [edit-stays-on-details, garagem-reload-on-exit]
affects: [veiculos-detalhes-flow]
tech-stack:
  added: []
  patterns: [StatefulWidget local entity copy, PopScope result on exit]
key-files:
  created: []
  modified:
    - src/mobile/lib/funcionalidades/veiculos/apresentacao/detalhes_veiculo_page.dart
    - src/mobile/test/funcionalidades/veiculos/garagem_page_test.dart
decisions:
  - "D-20: after saving an edit the user stays on the details screen, already showing the new data; the garagem reloads only when the user leaves (PopScope returns a non-null result when an edit happened)."
  - "The details page keeps a local Veiculo copy built from the saved CadastroVeiculo, preserving id/ativo/principal; no repository change was needed."
metrics:
  duration: 00:40
  completed: 2026-12-16
  commits: 3
  plan_head_before: 4c09f234711e08948bbb527e7218699a18d8a026
  plan_head_after: d8f9b3227645d70a7ed9e8912afedfb9dea3a50d
actuals:
  tokens: 9000
  tasks: 2
  commits: 3
---

# Phase 3 Plan 4: Navegação após salvar edição (D-20) Summary

DetalhesVeiculoPage deixou de fechar após salvar a edição: ela permanece aberta com os dados atualizados (mesmo id) e só sinaliza a recarga da garagem quando o usuário sai, via `PopScope`.

## Tasks e commits

| Task | Nome | Commit | Arquivos |
| ---- | ---- | ------ | -------- |
| 1 (RED) | Teste de fluxo garagem -> detalhes -> editar -> salvar -> voltar | 04f2464 | garagem_page_test.dart |
| 1 (GREEN) | DetalhesVeiculoPage stateful, permanece nos detalhes, PopScope devolve resultado | 7a0bf88 | detalhes_veiculo_page.dart |
| 2 | Regressões: edições sucessivas, cancelar, principal após editar | d8f9b32 | garagem_page_test.dart |

## Evidência TDD (RED/GREEN)

Evidência em `.gsd/tdd-evidence/03-04/` (diretório ignorado pelo git; hashes SHA-256 registrados aqui).

- Comando RED (cwd `src/mobile`): `flutter test test/funcionalidades/veiculos/garagem_page_test.dart --plain-name "edição retorna aos detalhes atualizados e recarrega garagem" --machine`
- Código de saída original RED: `1`. JSONL integral, stderr (vazio) e exit code preservados em `attempt1-red.{jsonl,stderr,exitcode}`; XML convertido em `attempt1-red.xml`; registro em `record.json`.
- Falha observada: `expect(find.byTooltip('Editar'), findsOneWidget)` (garagem_page_test.dart:112) com 0 widgets; a asserção anterior `atualizacoes == 1` passou. Motivo: após salvar, o app voltava à garagem (gap D-20). Não é falha de compilação/setup/carregamento.
- `node ~/.claude/gsd-core/bin/gsd-tools.cjs check tdd-red-evidence .gsd/tdd-evidence/03-04/record.json --raw` -> `RED_EVIDENCE_OK` (`target_test_failed`).
- GREEN: mesmo comando, exit code `0`, `green.{jsonl,stderr,exitcode,xml}`; XML com 0 falhas e 0 erros.
- Adaptador `flutter-machine-to-junit.cjs` (+ `flutter-machine-to-junit.test.cjs`, 16 testes Node aprovados; fixtures sintéticas usadas somente nesses testes, nunca no registro RED). Ele rejeita JSONL truncado/malformado, IDs inconsistentes, exit code contraditório e contagens ambíguas; exceções que não são `TestFailure` nunca viram `<failure>`. Dois ajustes foram feitos após a primeira execução real (tentativa 1 rejeitada pelo adaptador, e o RED só foi aceito com o adaptador corrigido sobre a saída original inalterada): (1) ignorar linhas-array de eventos do daemon (`test.startedProcess`); (2) classificar como asserção o par "Test failed. See exception logs above." + print `TestFailure` emitido por `testWidgets`.

SHA-256 (prefixos): adaptador `17759e3c…ae0850`, teste do adaptador `08273657…3aa7`, `attempt1-red.jsonl` `28454ee6…2fd`, `attempt1-red.xml` `b0275bbe…`, `green.jsonl` `8f5fbf9e…`, `green.xml` `51aff252…`.

## Verificação

- Alvo + regressões: `flutter test test/funcionalidades/veiculos` aprovado; suíte completa `flutter test`: 55 testes aprovados.
- `flutter analyze`: No issues found.
- `pubspec.yaml` e `pubspec.lock` inalterados; arquivos gerados em `windows/flutter/generated_plugin*` (alterados por `flutter pub get`) restaurados, nada gerado commitado.

## Deviations from Plan

None - plano executado como escrito. Nota: `dart format` reformatou um teste preexistente; o trecho foi restaurado ao conteúdo original antes do commit (sem churn).

## Revalidação de UAT

O Mobile UAT em dispositivo do cenário afetado (permanecer nos detalhes após salvar e voltar à garagem) não foi executado por este agente; a cobertura aqui é por widget tests. Mobile UAT segue pendente para o orquestrador/usuário.

## Known Stubs

None.

## Threat Flags

None - nenhuma nova superfície de rede, autenticação ou acesso a arquivos.

## Self-Check: PASSED

- 04f2464, 7a0bf88, d8f9b32 presentes no histórico (`git log 4c09f23..HEAD`).
- `detalhes_veiculo_page.dart` e `garagem_page_test.dart` existem; `git status` limpo antes do SUMMARY.
