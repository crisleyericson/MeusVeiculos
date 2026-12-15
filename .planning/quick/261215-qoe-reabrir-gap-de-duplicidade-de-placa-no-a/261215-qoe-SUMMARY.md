---
quick_id: 261215-qoe
plan: 01
status: complete
phase: 02-cadastro-e-consulta-da-garagem
commits: 2
key_files:
  modified:
    - src/mobile/lib/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart
    - src/mobile/test/funcionalidades/veiculos/veiculo_repositorio_local_test.dart
    - .planning/phases/02-cadastro-e-consulta-da-garagem/02-UAT.md
    - .planning/phases/02-cadastro-e-consulta-da-garagem/02-VERIFICATION.md
  created:
    - src/mobile/test/funcionalidades/veiculos/cadastro_veiculo_page_test.dart
actuals:
  tasks: 3
  commits: 2
---

# Quick Task 261215-qoe Summary

Gap de duplicidade de placa reaberto, diagnosticado fisicamente, causa real comprovada e corrigida:
em produção o Drift abre o banco num isolate de fundo e a exceção de violação de unicidade chegava
embrulhada em `DriftRemoteException`, não reconhecida pelo tratamento original.

## Diagnóstico

**Fato — identidade do APK:** dispositivo físico `RXCY603D0CB` (SM_S938B), pacote
`com.meusveiculos.meus_veiculos` versionCode=1. SHA-256 do `base.apk` instalado
(`8c6a1f93cc50ddf2f123d8c79e177114f9118db37fbd391746977ad49c44910d`) idêntico ao artefato local
`build/app/outputs/flutter-apk/app-debug.apk` — identidade binária comprovada, não apenas inferida.

**Fato — reprodução:** antes da correção, o formulário preenchido com `abc1234` contra o veículo já
cadastrado `ABC-1234` exibia a mensagem genérica "Não foi possível salvar o veículo. Tente novamente."
em vez da mensagem específica de duplicidade (evidência visual, screenshot do dispositivo).

**Fato — causa raiz (comprovada por código-fonte das bibliotecas e por teste real):** a produção abre
o banco via `drift_flutter`'s `driftDatabase()` (`banco_local.dart`), que usa
`NativeDatabase.createBackgroundConnection` — um isolate de fundo. Quando a inserção viola a UNIQUE
index `veiculos_placa_normalizada_unica`, o SQLite lança `SqliteException` (extendedResultCode 2067,
mensagem "UNIQUE constraint failed: veiculos.placa_normalizada"), mas ao atravessar a fronteira do
isolate o Drift propaga essa exceção embrulhada em `DriftRemoteException`
(`drift/src/remote/communication.dart`), com a causa original em `remoteCause`. O tratamento original
em `veiculo_repositorio_local.dart` (`on SqliteException catch`) nunca reconhecia esse tipo
embrulhado, e a exceção seguia incólume até o `catch (_)` genérico da apresentação.

Esse diagnóstico foi comprovado empiricamente: um teste real usando
`NativeDatabase.createInBackground` (mesma arquitetura de isolate de fundo da produção, com arquivo
SQLite real em diretório temporário) falhou exatamente com
`DriftRemoteException:<SqliteException(2067): ... UNIQUE constraint failed: veiculos.placa_normalizada ...>`
antes da correção — RED legítimo, não falha de infraestrutura/compilação.

O teste pré-existente (`NativeDatabase.memory()`, mesmo isolate) sempre passou porque nunca exercitava
essa fronteira de isolate — esse é o gap de cobertura que mascarou o bug em produção.

## Correção

`veiculo_repositorio_local.dart`: generalizado `on SqliteException catch` para `catch (e)`, que
desembrulha `DriftRemoteException.remoteCause` antes de checar `extendedResultCode`/`message`; mantém
`rethrow` para qualquer outra causa. Sem novas dependências, sem alteração de arquitetura, sem
alteração da normalização de placa nem da restrição de unicidade (D-09, D-10, D-11, D-26 preservados).

## Testes

- Novo teste de regressão real em `veiculo_repositorio_local_test.dart` usando
  `NativeDatabase.createInBackground` (isolate de fundo real, arquivo SQLite real) — reproduz a causa
  exata; RED confirmado antes da correção, GREEN depois.
- Variantes de formato cobertas (placa antiga `ABC1234`/`abc1234`/`ABC-1234`/`abc-1234`/`"ABC 1234"`;
  Mercosul `ABC1D23`/`abc1d23`/`"ABC 1D23"`/`abc-1d23`), conflito com registro inativo (já existia),
  e placas ausentes não conflitando entre si.
- Novo arquivo `cadastro_veiculo_page_test.dart`: formulário real (repositório real, não mock) cobre
  mensagem específica exata + preservação de todos os campos + nenhuma duplicata criada; e uma falha
  real não relacionada à duplicidade (banco fechado antes do salvar) mantendo a mensagem genérica
  distintamente.
- `cd src/mobile && flutter test test/funcionalidades/veiculos/veiculo_repositorio_local_test.dart test/funcionalidades/veiculos/cadastro_veiculo_page_test.dart`: PASS (+19, todos os testes).
- `flutter analyze`: PASS (`No issues found!`).
- `flutter build apk --debug`: PASS.

## Validação física (dispositivo, banco preservado)

Toda interação exclusivamente via ADB (dispositivo físico `RXCY603D0CB`, previamente desbloqueado
pelo usuário; nenhuma interação com outro aplicativo):

1. `adb install -r build/app/outputs/flutter-apk/app-debug.apk` — atualização, não reinstalação;
   `lastUpdateTime` avançou, confirmando a atualização.
2. Garagem relançada via `adb shell am start`: os dois veículos pré-existentes (`CBR Antiga`
   ABC-1234, `CBR Teste` ABC1D23) permaneceram intactos — banco preservado.
3. Formulário preenchido via `adb shell input text` com `placa=abc1234` contra `ABC-1234`: ao salvar,
   exibiu exatamente "Já existe um veículo cadastrado com esta placa." com todos os campos
   preservados (apelido, marca, modelo, ano, placa, odômetro).
4. Ao descartar e voltar à lista: garagem permaneceu com exatamente 2 veículos — nenhum duplicado
   criado.
5. `adb shell am force-stop` (não apaga dados) seguido de reabertura: os 2 veículos persistiram.

**Mobile UAT: PASS.**

## Documentação da Fase 02

- `02-UAT.md`: subcenário 4a atualizado de `pending` para `pass`, com evidência completa.
- `02-VERIFICATION.md`: linha de Behavioral Spot-Checks atualizada e nova seção registrando a
  correção. O item 6 (Proteção contra descarte) **permanece pendente**, não foi alterado; o status
  geral da verificação **continua `human_needed`**. A Fase 02 **não** é declarada concluída.

## Deviations from Plan

### Auto-fixed Issues

Nenhum desvio das Regras 1-3 além da própria correção planejada. Ajuste de implementação sem impacto
funcional: o teste de regressão evitou depender de `package:path` (que geraria um aviso de
dependência direta não declarada), usando apenas `dart:io`/`Platform.pathSeparator` para montar o
caminho do arquivo temporário — sem novas dependências, conforme exigido pelo plano.

### Bloqueios

Nenhum. Diagnóstico físico, correção, testes e validação no dispositivo foram todos possíveis dentro
do escopo autorizado.

## Gates

- Diagnóstico físico: PASS.
- Testes direcionados (TDD real): PASS.
- Suíte/build: PASS.
- Mobile UAT: PASS.
- UI Review (Web): NOT REQUIRED — Flutter nativo.
- Security Review: NOT REQUIRED — sem nova superfície.
- Code Review consolidado: PASS (ver `261215-qoe-REVIEW.md`).
- Push, deploy remoto e Fase 03: não executados (fora do escopo autorizado).
- ROADMAP.md: não alterado (instrução explícita). STATE.md: não alterado (mesmo precedente do
  plano quick 261215-pzc).

## Self-Check: PASSED

- Commits `47b2a31` (testes) e `061b4a2` (correção) presentes no histórico da branch
  `agent-261215-qoe` (posteriormente integrada localmente à `main`).
- `src/mobile/test/funcionalidades/veiculos/cadastro_veiculo_page_test.dart` existe.
- `src/mobile/lib/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart` contém o
  desembrulho de `DriftRemoteException`.
- Arquivo de resumo existe neste caminho.
