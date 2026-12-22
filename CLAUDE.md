# Instruções do projeto

As regras compartilhadas deste repositório estão em [`AGENTS.md`](AGENTS.md). Leia e siga esse arquivo antes de trabalhar no projeto.

Para o workstream `api-sincronizacao`, use OpenSpec conforme configurado em [`openspec/config.yaml`](openspec/config.yaml). O planejamento legado em `.planning/` deve ser preservado para rastreabilidade e rollback.

## Testes no Samsung físico via USB

Siga a seção "Testes no Samsung físico via USB" do [`AGENTS.md`](AGENTS.md): salvar a configuração de permanência da tela, usar `adb shell svc power stayon usb`, restaurar ao final e nunca alterar PIN, biometria ou bloqueio.

- **Android:** o Samsung físico é exclusivo do app pessoal oficial; debug/dev/staging, UAT e testes destrutivos só em emulador, sempre com `adb -s <serial>`. Detalhes na seção "Dispositivos e emuladores Android" do `AGENTS.md`.
