---
phase: 03-edicao-e-veiculo-principal
plan: 261216-m6u
subsystem: mobile-veiculos
tags: [flutter, tdd, wr-07, wr-08, navigator, d-20]
requires:
  - phase: 03-edicao-e-veiculo-principal
    provides: "Rodada 1 (261216-lst: WR-05/WR-06) e 03-CODE-REVIEW.md rodada 3 com WR-07 e WR-08"
provides:
  - "Concluir definirPrincipal com o formulario de edicao no topo nao remove o formulario; libera _processando e marca _alterado"
  - "Teste do caminho de erro de definirPrincipal (SnackBar, estrela restaurada, voltar liberado), protegido por mutacao"
affects: [03-edicao-e-veiculo-principal]
tech-stack:
  added: []
  patterns: ["Pop condicionado a ModalRoute.of(context)?.isCurrent == false (desvia somente se exatamente false)"]
key-files:
  created: []
  modified:
    - src/mobile/lib/funcionalidades/veiculos/apresentacao/detalhes_veiculo_page.dart
    - src/mobile/test/funcionalidades/veiculos/garagem_page_test.dart
key-decisions:
  - "Pop so ocorre se os detalhes forem a rota atual; caso contrario setState(_processando=false, _alterado=true) e a saida posterior (PopScope) devolve true e recarrega a garagem"
status: complete
commits: 3
plan_head_before: f93b259440213e5552544053449019574d10e85d
plan_head_after: 7a76aa7725c3cf11b487ad1f7d8f0033cfce0ec2
actuals:
  tasks: 2
  commits: 3
completed: 2026-12-16
---

# Phase 03 Quick 261216-m6u: corrigir WR-07 e WR-08 (plano 03-04, rodada 2) Summary

Com `definirPrincipal` em andamento e o formulario "Editar veiculo" no topo, concluir a escrita nao remove mais o formulario (pop condicionado a `ModalRoute.isCurrent`), `_processando` e liberado e `_alterado` marcado; o caminho de erro do mesmo fluxo agora tem teste com mutacao comprovada.

Nota sobre `commits`: 3 commits de codigo/teste (RED, GREEN, WR-08) sobre a base `f93b259`. O commit deste SUMMARY vem depois e nao esta contado. O `.planning/STATE.md` e o `ROADMAP.md` nao foram tocados (propriedade do orquestrador).

## Commits

| Tarefa | Commit | Descricao |
| ------ | ------ | --------- |
| 1 (RED) | `4ae6b38` | `test(261216-m6u)`: teste WR-07 falha na asercao do formulario aberto |
| 1 (GREEN) | `4942cb1` | `fix(261216-m6u)`: pop condicionado a `ModalRoute.isCurrent` (somente `detalhes_veiculo_page.dart`, +10/-1) |
| 2 | `7a76aa7` | `test(03-04)`: cobrir caminho de erro de definir principal (WR-08) |

## Evidencia TDD (WR-07)

Evidencia local em `.gsd/tdd-evidence/261216-m6u/` (ignorada pelo git; `.gsd/` e gitignored e nao viaja no merge).

- Adaptador `flutter-machine-to-junit.cjs` copiado do checkout principal; SHA-256 `17759e3cbda91354b406afe1a52ac67436006db18c02b91efa744243e9ae0850` (identico ao original, teste do adaptador passou).
- RED: `flutter test test/funcionalidades/veiculos/garagem_page_test.dart --plain-name "editar durante definir principal em andamento mantem o formulario aberto e libera o voltar ao concluir" --machine` (cwd `src/mobile`). Codigo de saida original do Flutter: `1`. O alvo executou e falhou na asercao `expect(find.text('Editar veículo'), findsOneWidget)` em `garagem_page_test.dart:415` (0 widgets: o `Navigator.pop` removeu a rota do topo, o formulario), depois de passarem as asercoes anteriores (escrita iniciada, formulario aberto durante a escrita bloqueada). Nao e falha de compilacao, setup ou descoberta.
  - `red.jsonl` SHA-256 `22147d1a8ee07e1a2bf4a5b765728da811ddd7f61d88b68fea2ce0f5c8cc8766`; `red.xml` `bad0ba788b1f731a76a2c9327a7b4398cc3e633e5b4ef0ff3dfad121715eb7ea`; stderr vazio.
  - Gate `gsd-tools check tdd-red-evidence record.json`: `passed: true`, `reason: target_test_failed` ("RED evidence verified ... GREEN authorized"). `record.json` SHA-256 `f0179af0a57a5cc94ebd09b9e6cc0ccfb012af0f62658795d264d814f84ee063`.
- GREEN: mesmo comando apos o fix; codigo de saida `0`; `green.jsonl` `2e0d883bd44938dbf17e962cee327e62df1e259806af5f875b926e7b39f29903`, `green.xml` `58798aac42d46a279900f53fecb7c0d1167c785e828252ccde78231df5b4c367`.

## Mutacao de sanidade (WR-08)

O teste novo passa de imediato contra a producao correta (o `catch` ja restaurava `_processando`), por isso a prova de protecao e a mutacao:

1. Mutacao: remocao de `setState(() => _processando = false);` no `catch` do fluxo da estrela. O teste `falha ao definir principal restaura a estrela e libera o voltar com aviso` FALHOU (`Expected: not null / Actual: <null>`, `garagem_page_test.dart:469`, estrela permaneceu desabilitada). Saida em `.gsd/tdd-evidence/261216-m6u/mut-wr08.log`, SHA-256 `f28a1fa669b0eef0f1d49b31b875ee3d274c45b9f17a8dd5a682068d336ae3b2`.
2. Reversao: `git checkout -- detalhes_veiculo_page.dart` (arquivo unico, estado do commit GREEN); `git diff --exit-code -- src/mobile/lib/funcionalidades/veiculos/apresentacao/detalhes_veiculo_page.dart` retornou 0 (REVERT_CLEAN) e o teste voltou a passar.

## Verificacao final

- `flutter test test/funcionalidades/veiculos`: 54/54 apos o GREEN; arquivo `garagem_page_test.dart`: 16/16 apos WR-08.
- Suite completa (`flutter test` em `src/mobile`): 60/60 (esperado 60).
- `flutter analyze`: No issues found.
- `dart format`: sem alteracoes pendentes nos dois arquivos.

## Deviations from Plan

None - plano executado como escrito. Observacao de ambiente: `flutter pub get --offline --enforce-lockfile` regenerou `src/mobile/windows/flutter/generated_plugin_registrant.cc/.h` e `generated_plugins.cmake`; nao foram commitados e foram restaurados com `git checkout -- <arquivo>` (arvore limpa). `pubspec.yaml` e `pubspec.lock` inalterados.

## Fora de escopo (registrados, nao corrigidos)

- IN-03, IN-04, IN-05, IN-06 (itens informativos do 03-CODE-REVIEW.md) e a observacao da estrela obsoleta apos o fechamento do formulario: nao tocados, conforme escopo da tarefa.

## Known Stubs

None.

## Threat Flags

None. T-03-11 (pop na rota errada) e T-03-12 (voltar preso no `catch`) mitigados e cobertos pelos testes desta rodada.

## Self-Check: PASSED

- Commits `4ae6b38`, `4942cb1`, `7a76aa7` presentes no historico do worktree.
- Arquivos modificados existem; nenhum STATE/ROADMAP/pubspec/generated_plugin commitado.
