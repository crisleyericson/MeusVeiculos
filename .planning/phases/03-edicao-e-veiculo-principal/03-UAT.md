---
phase: 03-edicao-e-veiculo-principal
type: mobile-uat
verified: 2026-12-16T00:00:00Z
status: blocked
platform: Pixel8
---

# Mobile UAT — Fase 03

## Gate

**Mobile UAT: BLOCKED — human_needed**

O dispositivo solicitado `Pixel8` não está disponível nesta sessão. A listagem efetiva de dispositivos Flutter retornou:

- `sdk gphone64 x86 64` — `emulator-5554` — Android 15 / API 35
- `Windows` — desktop
- `Chrome` — web

Nenhum dispositivo identificado como Pixel8 foi usado e nenhum sucesso foi simulado.

## Comando e evidência

Comando executado na raiz do worktree:

```text
flutter devices
```

Resultado: 3 dispositivos conectados, sem Pixel8.

## Cenários pendentes no Pixel8

1. Abrir a garagem e um veículo existente; definir o veículo como principal com a edição aberta; confirmar que o formulário permanece aberto.
2. Cancelar a edição e confirmar que detalhes mostra o estado persistido, que a ação de definir principal não aparece para o principal e que a garagem é recarregada ao sair.
3. Editar e salvar; confirmar permanência nos detalhes, identidade do veículo e atualização da garagem.
4. Repetir com leituras/escritas concorrentes e confirmar que respostas antigas não substituem dados persistidos mais recentes.

## Critério de encerramento

Este gate permanece pendente até a execução dos cenários em Pixel8 ou até decisão explícita do responsável. A indisponibilidade do dispositivo é um bloqueio de ambiente, não uma aprovação nem uma dispensa.
