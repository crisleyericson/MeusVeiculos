# Fase 00 — Reorganização estrutural do monorepo

**Data:** 2026-12-15
**Status:** COMPLETE — evidências automatizadas, revisão e validação humana concluídas

## Execução e escopo

A movimentação material foi executada excepcionalmente pelo Codex, com autorização do usuário, porque o fluxo operacional GSD não produziu o registro de execução desta atividade. Os artefatos existentes não registram a causa operacional específica dessa indisponibilidade; ela não foi inferida retroativamente. Não houve aprovação de agente GSD simulada.

Foram movidos, sem alteração de conteúdo, 65 arquivos do projeto Flutter para `src/mobile`, incluindo `android`, `windows`, `lib`, `test`, `integration_test`, `.metadata`, `analysis_options.yaml`, `pubspec.yaml` e `pubspec.lock`. O índice Git confirma exclusivamente renomeações (`0 insertions`, `0 deletions`). Nenhuma migração v1→v2 foi executada.

## Checks executados em `src/mobile`

| Comando | Resultado efetivo |
|---|---|
| `flutter pub get` | PASS — dependências resolvidas; 11 pacotes possuem versões mais recentes incompatíveis com as constraints, sem alteração de dependências. |
| `flutter analyze` | PASS — `No issues found!` (27,7 s). |
| `flutter test` | PASS — 21 testes. Houve aviso conhecido do Drift sobre múltiplas instâncias no teste; não houve falha. |
| `flutter test integration_test/bootstrap_garagem_test.dart -d windows` | PASS — build Windows e 1 teste de integração aprovados. |
| `flutter build apk --debug` | PASS — APK debug produzido em `build/app/outputs/flutter-apk/app-debug.apk`. Isto não valida assinatura release. |

## Preservação confirmada

- Schema v1 preservado: `BancoLocal.schemaVersion == 1`; nenhuma migração foi acionada.
- Banco preservado: nome lógico `meus_veiculos`; testes cobrem persistência/reabertura e integração abre a garagem sem login ou rede.
- Application ID preservado: `com.meusveiculos.meus_veiculos`.
- Assinatura release continua fail-closed via variáveis de ambiente; o build debug não é evidência de assinatura release.
- A integração Windows confirma inicialização direta da Garagem sem autenticação e sem tentativa de rede.
- `src/mobile/pubspec.yaml` resolve normalmente, portanto a raiz é compatível com a estrutura requerida pelo GSD.

## Revisão estrutural e segurança

- `git diff --check` e `git diff --cached --check`: sem erros de whitespace.
- Sem alterações funcionais no conjunto staged: somente 65 renomeações.
- Não há credenciais, tokens, certificados, keystores, bancos, APKs ou AABs versionados no conjunto Git; a busca de conteúdo encontrou apenas documentação e referências às variáveis de ambiente de release.
- `.gitignore` na raiz cobre caches Flutter/Dart, builds, APK/AAB, certificados, keystores, bancos e backups. `src/mobile/.gitignore` não existe e não é necessário; `.gitignore` de Android continua cobrindo `key.properties`, keystores e Gradle local.

## Validação humana Android — aprovada

**Origem da evidência:** validação humana realizada e confirmada explicitamente pelo usuário em 2026-12-15; não é teste automatizado.

O usuário confirmou os oito comportamentos: instalação/atualização sem erros; inicialização normal; ausência de login; interface pt-BR; estado esperado da garagem; funcionamento sem Wi-Fi e dados móveis; funcionamento após fechar/reabrir offline; e preservação dos dados anteriores, quando aplicável.

Com esta confirmação, todos os critérios de aceitação da Fase 00 estão satisfeitos. A execução excepcional pelo Codex permanece registrada; nenhuma aprovação de agente GSD é alegada.

## Git e próximos commits propostos

O índice não foi alterado nesta validação. A reorganização continua staged; planejamento e rastreabilidade estão unstaged/não rastreados.

1. `refactor: reorganizar projeto como monorepo` — as 65 renomeações staged de projeto Flutter, mais somente a parte estrutural de `ROADMAP.md`, `REQUIREMENTS.md` e `STATE.md` após separar cuidadosamente os trechos da Fase 2.
2. `docs(phase-02): consolidar planejamento do cadastro e consulta da garagem` — `02-CONTEXT.md`, `02-01-PLAN.md` a `02-05-PLAN.md`, `02-RESEARCH.md`, `02-REVIEW.md` e as partes de Fase 2 dos três documentos administrativos.

`00-01-PLAN.md`, `00-CONTEXT.md` e este summary pertencem ao commit estrutural. Não criar commits sem autorização específica.

## Integridade dos planos da Fase 2

Os hashes SHA-256 históricos fornecidos pelo usuário, registrados anteriormente pelo Claude Code, foram comparados em 2026-12-15. Os cinco arquivos PLAN.md coincidem exatamente e não foram alterados nesta atividade:

| Arquivo | SHA-256 |
|---|---|
| `02-01-PLAN.md` | `09a2a44df6acfea00bfe4da9fe354f68118def87d973dc94357b36294e8ef93f` |
| `02-02-PLAN.md` | `add6ddac15529c83a8b93851dec8b66847d29e8011302b46252b746c9a514dd7` |
| `02-03-PLAN.md` | `2ad09c92470de6ec01e7d4cbc405fc03b086a1e5b8176e93664bb3fca42d3b56` |
| `02-04-PLAN.md` | `19d224cebeccfe83531989ab16e8502a022bfe91a6002193c83191ad0545db08` |
| `02-05-PLAN.md` | `61f0e0b3d20ded598596dd4876aa842a9a6bcc59f60df1be702a1a3d1b30f70c` |
