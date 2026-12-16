---
phase: 03-edicao-e-veiculo-principal
plan: 261216-lst
subsystem: mobile-veiculos
tags: [flutter, tdd, wr-05, wr-06, popscope, d-20]
requires:
  - phase: 03-edicao-e-veiculo-principal
    provides: "Plano 03-04 (D-20) e 03-CODE-REVIEW.md com WR-05 e WR-06"
provides:
  - "DetalhesVeiculoPage ignora o voltar e desabilita a estrela enquanto definirPrincipal escreve"
  - "Testes de definir principal apos editar assertando id, selo Principal e estrela ausente para veiculo principal"
affects: [03-edicao-e-veiculo-principal]
tech-stack:
  added: []
  patterns: ["_processando + PopScope canPop (mesmo padrao do WR-02 do formulario)"]
key-files:
  created: []
  modified:
    - src/mobile/lib/funcionalidades/veiculos/apresentacao/detalhes_veiculo_page.dart
    - src/mobile/test/funcionalidades/veiculos/garagem_page_test.dart
key-decisions:
  - "Estrela e voltar bloqueados por _processando, definido somente apos a confirmacao do dialogo e restaurado no catch"
status: complete
commits: 3
plan_head_before: 71edb4476973cd3d26efb5e7993606fc872a81d3
plan_head_after: a543f4e1de326f490df1df70de0fc82d799e7ebd
actuals:
  tasks: 3
  commits: 3
completed: 2026-12-16
---

# Phase 03 Quick 261216-lst: corrigir WR-05 e WR-06 (plano 03-04) Summary

Durante `definirPrincipal` a tela de detalhes ignora o voltar (sistema e AppBar) e desabilita a estrela, de modo que a recarga da garagem nao se perde; os testes de "definir principal apos editar" passam a provar identidade, selo e estrela por conteudo, sem contar leituras.

Nota sobre `commits`: o campo mede os 3 commits de codigo (RED, GREEN, WR-06) sobre a base `71edb44`. O commit deste SUMMARY vem depois e nao esta contado.

## Commits

| Tarefa | Tipo | SHA | Arquivos |
| ------ | ---- | --- | -------- |
| 1 RED | test | cc55e72 | garagem_page_test.dart |
| 1 GREEN | fix | 8c8a8ab | detalhes_veiculo_page.dart |
| 2 WR-06 | test | a543f4e | garagem_page_test.dart |

## Mapeamento dos achados

- **WR-05** (voltar durante `definirPrincipal` perdia a recarga e a estrela podia ser tocada de novo): `_processando` em `DetalhesVeiculoPage`; `canPop: !_alterado && !_processando`; `onPopInvokedWithResult` ignora o voltar enquanto `_processando`; `onPressed` da estrela nulo durante a escrita; `_processando` volta a `false` no `catch`. Ameacas T-03-09 e T-03-10 mitigadas. Cobertura: teste A (voltar do sistema, sem edicao previa) e teste B (voltar da AppBar, apos editar).
- **WR-06** (teste dependia de `leituras == 3` e nao provava o id nem o caso principal): fake `RepositorioPersistente` agora registra `principaisDefinidos`, permite segurar a escrita por `Completer` e aplica a mudanca de principal; o teste existente assere `['v1']` e o selo `Principal`; novo teste `estrela de definir principal continua ausente apos editar veiculo principal`.

## Evidencia TDD (WR-05, teste alvo A)

Caminhos em `.gsd/tdd-evidence/261216-lst/` (ignorados pelo git e removidos com o worktree; este SUMMARY e o registro duravel).

- **Comando RED:** `cd src/mobile && flutter test test/funcionalidades/veiculos/garagem_page_test.dart --plain-name "voltar do sistema durante definir principal em andamento nao sai dos detalhes e a garagem recarrega ao concluir" --machine` (stdout em `red.jsonl`, stderr em `red.stderr`).
- **Exit code original do Flutter:** 1.
- **Conversao:** `flutter-machine-to-junit.cjs` copiado de `.gsd/tdd-evidence/03-04/` do checkout principal, SHA-256 conferido, 16 testes do adaptador passando; gerou `red.xml` (tests=2, pass=1, failures=1).
- **Gate:** `gsd-tools check tdd-red-evidence` retornou `RED_EVIDENCE_OK` (`target_test_failed`).
- **runStartedAt** 2026-12-16T18:51:06Z; **reportModifiedAt** do `red.xml` 2026-12-16T18:51:09Z.
- **semanticAssessment:** o alvo executou; o pre-assert `principaisDefinidos == ['v1']` passou (escrita iniciada); a falha ocorreu na asseracao de permanencia nos detalhes (`find.byTooltip('Editar')`, linha 297 do teste, "Expected: exactly one matching candidate"): a rota foi popada pelo voltar durante a escrita, que e exatamente o WR-05. Nao foi falha de compilacao, setup, descoberta nem de outra asseracao.
- **Teste B no estado RED (sem registro formal):** falhou na mesma classe de asseracao (permanencia nos detalhes, linha 335 do teste, "Expected: exactly one matching candidate"). No RED, o arquivo tinha 11 testes verdes e apenas os 2 novos falhando.
- **GREEN:** apos `8c8a8ab`, o arquivo `garagem_page_test.dart` passou integral (13 testes) e `flutter test test/funcionalidades/veiculos` ficou verde (52); `flutter analyze` sem issues.

SHA-256 dos arquivos de evidencia:

| Arquivo | SHA-256 |
| ------- | ------- |
| flutter-machine-to-junit.cjs | 17759e3cbda91354b406afe1a52ac67436006db18c02b91efa744243e9ae0850 |
| flutter-machine-to-junit.test.cjs | 082736576d30a0235f3da8f88cd44bfea84a9bdcbe54da63306884aa3f973aa7 |
| record.json | 693178dc25288a0aa33de83f1ea566962be3b90e34b90a5377fcdf11809fb8d1 |
| red.jsonl | d458badbb43ab4adf16ed3fc38cdeb6f839ad2d0085bb1cf73cf2f1ae3a2f5a7 |
| red.xml | a30c867bcff1080bc86c3d409389d5f27bd0a59b5d96bd4b9767b98cb8857cb0 |
| red.exitcode | 4355a46b19d348dc2f57c046f8ef63d4538ebb936000f3c9ee954a27460dd865 |
| red.stderr (vazio) | e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855 |
| red-run-started-at.txt | 267aa15b8716ce53c35d110fe6f32d0cbe7af230521c9d8fd8212ec751d79537 |

## Mutacao de sanidade (WR-06)

Troca temporaria de `principal: _veiculo.principal` por `principal: false` na reconstrucao de `_veiculo` em `_editar`. O novo teste `estrela de definir principal continua ausente apos editar veiculo principal` FALHOU na asseracao da estrela (`find.byTooltip('Definir como principal')` esperava nenhum candidato e encontrou 1; linha 383). Mutacao revertida; o teste voltou a passar e `git diff --exit-code -- detalhes_veiculo_page.dart` ficou limpo (producao termina sem a mutacao).

## Verificacao

- `flutter test test/funcionalidades/veiculos/garagem_page_test.dart`: 14 testes, todos passando apos WR-06.
- `flutter test test/funcionalidades/veiculos`: 53 passando.
- `flutter test` (suite completa): 58 passando.
- `flutter analyze`: No issues found.
- Escopo: `git diff --name-only 785326e..HEAD` lista somente o PLAN do quick, `detalhes_veiculo_page.dart` e `garagem_page_test.dart` (mais este SUMMARY); `pubspec.yaml` e `pubspec.lock` sem diff.
- Os tres `src/mobile/windows/flutter/generated_plugin*` modificados pelo `pub get`/`flutter test` foram restaurados ao HEAD e nao foram commitados. Nao houve alteracao de STATE.md nem ROADMAP.md.

## Deviations from Plan

None - plano executado como escrito. Observacao: a mensagem do commit RED foi emendada localmente (antes de qualquer integracao) para usar o texto do plano (`test(03-04): RED - ...`); o conteudo do commit nao mudou. `dart format` reindentou o bloco da estrela em `detalhes_veiculo_page.dart` (consequencia direta do ternario `onPressed`) e reformatou trechos proximos do arquivo de teste.

## Fora de escopo (apenas registrado)

- **IN-03** e **IN-04** do 03-CODE-REVIEW.md (teardown e fixture duplicada, entre outros): nao tocados.
- O botao **Editar** continua habilitado enquanto `definirPrincipal` esta em andamento (observacao do review); nao alterado.

## Pendencias da coordenacao

Este quick nao declara a Fase 03 concluida. Permanecem com o orquestrador: Code Review independente do novo estado material, revalidacao do Mobile UAT afetado (voltar durante definir principal), verificacao final e atualizacao de STATE/ROADMAP/REQUIREMENTS.

## Known Stubs

None.

## Threat Flags

None.

## Self-Check: PASSED

Commits cc55e72, 8c8a8ab e a543f4e presentes na branch; arquivos modificados existem.
