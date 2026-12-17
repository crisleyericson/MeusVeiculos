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

Arquivo: `$HOME/.android/avd/Pixel8.avd/config.ini`

Chaves relevantes confirmadas:

- `hw.device.manufacturer=Google`
- `hw.device.name=pixel_8`
- `image.sysdir.1=system-images\\android-35\\google_apis_playstore\\x86_64\\`

A identidade cadastrada e o perfil de hardware são compatíveis com Pixel8. A validação runtime dos cenários permanece pendente de checkpoint humano conforme o plano.

## Estado do gate

**Mobile UAT:** BLOCKED — human_needed. A validação manual obrigatória dos nove cenários ainda não foi executada. O binário `emulator` não está disponível no PATH deste shell, embora o alvo esteja conectado via ADB. Não declarar PASS com base apenas em testes automatizados.
