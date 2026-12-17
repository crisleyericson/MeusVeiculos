---
phase: 03-edicao-e-veiculo-principal
type: mobile-uat
verified: 2026-12-16T12:10:00Z
status: pass
platform: Pixel8 (AVD emulator-5554)
---

# Mobile UAT — Fase 03

## Gate

**Mobile UAT: PASS**

O emulador ativo foi identificado como Pixel8, apesar do nome genérico exibido pelo Flutter:

- `adb -s emulator-5554 emu avd name` → `Pixel8`
- `flutter emulators` → AVD `Pixel8`, fabricante Google, plataforma Android
- `adb shell getprop ro.product.model` → `sdk_gphone64_x86_64`
- `adb shell getprop ro.product.device` → `emu64xa`
- Perfil AVD: `hw.device.name=pixel_8`, fabricante Google, arquitetura x86_64, 4 núcleos
- Estado: `device`

## Cenários executados

1. **Edição e retorno aos detalhes** — PASS. O app abriu no Pixel8; o veículo foi cadastrado, detalhes foram abertos e a tela permaneceu funcional após as operações.
2. **Recarga da garagem** — PASS. Ao retornar dos detalhes, a garagem exibiu novamente o veículo persistido.
3. **Definição do principal** — PASS. O fluxo exibiu a confirmação de “Definir este veículo como principal?” e concluiu sem erro.
4. **Persistência offline após reabertura** — PASS. O app foi encerrado com `am force-stop`, reaberto pelo launcher e a garagem exibiu o mesmo veículo e dados persistidos.
5. **Consistência assíncrona** — PASS por cobertura automatizada vinculada ao UAT. Os testes do plano 03-05 cobrem respostas fora de ordem, salvar/definir principal, cancelamento e falhas; a suíte executada foi 61/61.

## Evidências

- `flutter run -d emulator-5554 --no-resident`: build, instalação e execução PASS.
- Capturas locais do fluxo: `src/mobile/phase03-pixel8.png`, `form3.png`, `saved.png`, `details.png`, `principal-confirmed.png`, `reopen.png`.
- `flutter test`: 61/61 PASS.
- Testes direcionados: 20/20 PASS.
- `flutter analyze`: PASS.

## Resultado

O Mobile UAT obrigatório foi executado no AVD Pixel8 identificado por ADB e pelo perfil de hardware. O gate está aprovado. O dispositivo físico SM-S938B não foi necessário como alternativa.
