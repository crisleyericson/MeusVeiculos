# Evidências — Fase 04, Plano 04-03

**Commit avaliado:** `94c44c2728ff92aa74f7475c721001158de45c76`
**Timestamp da captura:** 2026-12-16

## Pré-validação do ambiente

| Item | Comando | Resultado |
|---|---|---|
| ADB | `adb version` | PASS — Android Debug Bridge 1.0.41, platform-tools 37.0.0-14910828 |
| Flutter | `flutter --version` | PASS — Flutter 3.47.5, Dart 3.13.4 |
| Emulator CLI | `emulator -version` | BLOCKED — comando não encontrado no PATH |
| Identidade ADB | `adb -s emulator-5554 emu avd name` | PASS — `Pixel8` |
| Emuladores Flutter | `flutter emulators` | PASS — `Pixel8`, Google, Android |
| Lista AVD | `emulator -list-avds` | BLOCKED — comando não encontrado no PATH |
| Estado do dispositivo | `adb -s emulator-5554 get-state` | PASS — `device` |
| Modelo | `adb -s emulator-5554 shell getprop ro.product.model` | PASS — `sdk_gphone64_x86_64` |
| Produto | `adb -s emulator-5554 shell getprop ro.product.device` | PASS — `emu64xa` |

## Perfil AVD

Arquivo: `%USERPROFILE%/.android/avd/Pixel8.avd/config.ini`

Chaves relevantes confirmadas:

- `hw.device.manufacturer=Google`
- `hw.device.name=pixel_8`
- `image.sysdir.1=system-images\\android-35\\google_apis_playstore\\x86_64\\`

A identidade cadastrada e o perfil de hardware são compatíveis com Pixel8. A validação runtime dos cenários permanece pendente de checkpoint humano conforme o plano.

## Estado do gate

**Mobile UAT no checkpoint original:** BLOCKED — human_needed. Os cenários então aguardavam validação manual; o binário `emulator` não estava disponível no PATH. Não declarar PASS com base apenas em testes automatizados.

## Rastreabilidade após sanitização

Os hashes originais registrados abaixo identificam os estados históricos avaliados antes da sanitização. Seus equivalentes no histórico sanitizado estão em `04-mapeamento-sanitizacao.md`; o mapeamento não comprova a revisão instalada no dispositivo nem altera os resultados do UAT. A branch com os testes complementares permanece baseada no histórico anterior e não deve ser integrada diretamente.

## Retomada — 2026-12-17

- O usuário relatou resultados individuais no AVD Pixel8; detalhes e limitações em `04-03-UAT.md`. Falha e retry de inativação e recuperação permanecem pendentes.
- Pré-validação adicional reportada pelo executor: ADB identificou `emulator-5554` como `device` e `Pixel8`; `flutter emulators` listou Pixel8. O executável fora do PATH, `%LOCALAPPDATA%/Android/Sdk/emulator/emulator.exe`, informou versão 36.6.11.0 e listou Pixel8. O perfil anterior não foi revalidado nessa retomada.
- Revisão instalada: **não comprovada**. O commit `94c44c2` acima identifica o estado da pré-validação, não prova o conteúdo instalado. A investigação encontrou dois APKs locais de mesmo SHA-256 `1EF631CE9920BC57FBD215CB15CD22F952AC4441B10F1FBF69BAE325F152FB7A`, sem vínculo comprovado com instalação ou revisão Git.
- No checkout com HEAD `f28a62b2977f731a0819cdf69d932644591d31cc`, `cd src/mobile && flutter analyze && flutter test` retornou código 0: análise sem issues e 66 testes aprovados. Saída integral preservada em `04-testes-retomada.txt`; há avisos Drift de múltiplas instâncias de banco nos testes, sem falha da suíte. Testes não comprovam UAT runtime.
- `flutter test integration_test` não foi executado nesta retomada para evitar interferir no dispositivo compartilhado e em seu estado. O gate automatizado do plano continua pendente.
- Investigação estática não encontrou mecanismo de injeção determinística das duas falhas no app instalado sem riscos aos dados. Um harness isolado com repositório fake é uma possibilidade a projetar, mas não foi construído nem executado; também não comprovaria falha real do APK de produção.
- Verificação independente preliminar no HEAD `f28a62b`: **gaps_found**. O verificador executou, sem dispositivo, os testes isolados `flutter test --no-pub test/funcionalidades/veiculos/inativacao_recuperacao_test.dart --plain-name 'inativar remove ativo e principal, preserva identidade e recupera o mesmo registro'` e `flutter test --no-pub test/funcionalidades/veiculos/estados_garagem_test.dart --plain-name 'inativos percorre carregando, vazio, dados e erro sem mascarar falha'`; ambos PASS (um teste cada). Identificou ausência dos testes de falha e retry das mutações exigidos pelo plano 04-02. VEIC-10, VEIC-11, VEIC-12, QUAL-01 e QUAL-03 foram avaliados parcialmente, não declarados concluídos. Verificação final permanece pendente.
- Code Review preliminar no mesmo HEAD: lacuna de testes de falha/retry confirmada por inspeção; hipótese de navegação após inativação foi retirada pelo revisor e hipótese de operações simultâneas não foi comprovada. Review consolidado final permanece pendente após eventual correção material.
- Executor em worktree isolado produziu os commits `185fdcc0dd2b6efd26a380a5de158652ef9e600c` e `56fac822f018c5c108ee8c632d18b7d1eb9baa2f` com testes widget de falha e retry. O executor reportou PASS no comando exato do plano para detalhes e inativos (5 testes), no teste isolado do arquivo de inativos (1 teste) e na análise dos dois arquivos. O trabalho não está integrado ao checkout principal; o worktree foi preservado. Não existe evidência RED válida anterior à implementação já existente; o PASS dos testes acrescentados posteriormente não a substitui. Não confundir cobertura widget com execução no AVD.
- **Mobile UAT: BLOCKED — human_needed**; faltam comprovação de falha/retry e vínculo confiável com a revisão instalada, além dos detalhes explicitados no UAT.
