# Tasks — mobile-lembretes-e-vencimentos

> Base: `D:\Projetos\MeusVeiculos-agy` (`feat/mobile-lembretes`, a partir de `bfc9849` / `1.4.0+6`). Decisões L1–L6 aprovadas. Não alterar versão no `pubspec.yaml` (somente na integração, conforme `docs/coordenacao.md`). Emulador exclusivo: `MV_Antigravity` (`emulator-5556`). Sem merge, push ou operações no Samsung (`RXCY603D0CB`).

## 1. Pré-requisitos e coordenação

- [x] 1.1 Obter aprovação explícita desta proposta (incluindo inclusão das dependências `flutter_local_notifications` e `timezone` em `pubspec.yaml` e `coreLibraryDesugaring` no Gradle, mantendo a versão `1.4.0+6` inalterada) e confirmar baseline verde com `flutter analyze` e `flutter test` em `D:\Projetos\MeusVeiculos-agy\src\mobile`.

## 2. Domínio puro de lembretes

- [x] 2.1 Criar `lib/funcionalidades/lembretes/dominio/lembretes.dart` (`StatusLembrete`, `CriterioAtingido`, `AvaliacaoLembrete`, `DadosLembrete`, `DadosConclusaoLembrete`, `Lembrete` e padrões L1/L3: 7 dias, 200 km, 08:00) e validar compilação com `flutter analyze`.
- [x] 2.2 Implementar `lib/funcionalidades/lembretes/dominio/lembretes_regras.dart` (avaliação de status por data civil, odômetro e ambos pelo primeiro critério atingido; antecedência editável/desabilitável; ordenação prioritária L6; soma de meses com virada de mês/ano bissexto; cálculo de próximo vencimento recorrente; validação de entrada) e verificar com testes unitários em `test/funcionalidades/lembretes/lembretes_regras_test.dart`.

## 3. Persistência local e migração (schema 7)

- [x] 3.1 Criar tabela Drift `Lembretes` em `lib/funcionalidades/lembretes/dados/tabelas/lembretes.dart`, registrar em `BancoLocal` (`schemaVersion => 7`), implementar migração não destrutiva `6 → 7` com índices (`lembretes_veiculo_idx` e `lembretes_origem_unica`), regenerar `banco_local.g.dart` via `build_runner` e validar migrações `6 → 7` e `1 → 7` em `test/nucleo/armazenamento/migracao_test.dart`.
- [x] 3.2 Implementar `lib/funcionalidades/lembretes/dados/lembretes_locais.dart` (criar, editar, listar ativos/concluídos, concluir com transação atômica de recorrência e prevenção de sucessor duplicado, excluir logicamente e desfazer, validar veículo/manutenção no mesmo escopo de conta e veículo) e verificar com `test/funcionalidades/lembretes/lembretes_locais_test.dart` (incluindo recorrência, virada de mês, exclusão/desfazer, rollback em falha e isolamento entre contas/veículos).

## 4. Backup local (formato 4) e política D-R1

- [x] 4.1 Evoluir `lib/funcionalidades/backup/dados/backup_local.dart` para `versaoBackup = 4` exportando `lembretes`, mantendo leitura retrocompatível dos formatos 1, 2 e 3 e aplicando validação integral D-R1 (veículo inexistente, ausência de critério, valores negativos/horário inválido, vínculo de manutenção de outro veículo/conta, sucessor duplicado e conflito de conta), verificando com `test/funcionalidades/backup_lembretes_test.dart` e regressão dos testes de backup existentes.

## 5. Notificações locais no Android (L3) e integração com odômetro

- [x] 5.1 Configurar `pubspec.yaml` (dependências `flutter_local_notifications` e `timezone`, sem alterar `version`), `android/app/build.gradle.kts` (`isCoreLibraryDesugaringEnabled = true` e `desugar_jdk_libs`) e `android/app/src/main/AndroidManifest.xml` (`POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED` e receivers do plugin, sem `SCHEDULE_EXACT_ALARM`), validando build do APK debug.
- [x] 5.2 Implementar `lib/funcionalidades/lembretes/dados/notificacoes_lembretes.dart` (porta `AgendadorNotificacoes`, adaptador Android com `AndroidScheduleMode.inexactAllowWhileIdle`, `ServicoNotificacoesLembretes` com agendamento por data no horário editável, disparo imediato sem duplicidade por km ao atualizar odômetro, cancelamento/reagendamento em edição/conclusão/exclusão/restauração e tratamento tolerante a permissão negada/falhas) e verificar com adaptador fake em `test/funcionalidades/lembretes/notificacoes_lembretes_test.dart`.
- [x] 5.3 Integrar a reavaliação de lembretes por km após mutações de odômetro (leitura avulsa, abastecimento, manutenção, exclusão/desfazer) e reconciliação pós-restauração de backup e inicialização do app, verificando com teste de integração em `test/funcionalidades/lembretes/odometro_lembretes_test.dart`.

## 6. Interface e pontos de entrada (L4, L6)

- [x] 6.1 Implementar `lib/funcionalidades/lembretes/apresentacao/cadastro_lembrete_page.dart` (criação/edição com `CampoTexto`, `CampoNumero`, antecedência padrão 7 dias / 200 km editável ou desabilitável, horário padrão `08:00` editável, recorrência opcional em dias/meses/km e categoria/vínculo opcional de manutenção) e verificar com testes de widget em `test/funcionalidades/lembretes/lembretes_telas_test.dart`.
- [x] 6.2 Implementar `lib/funcionalidades/lembretes/apresentacao/lembretes_page.dart` e `conclusao_lembrete_dialog.dart` (ativos com status/critério, histórico de concluídos separado, conclusão solicitando data/km reais para recorrentes, atalho opcional "Registrar manutenção" pré-preenchendo apenas dados conhecidos e exclusão com SnackBar "Desfazer") e cobrir em `test/funcionalidades/lembretes/lembretes_telas_test.dart`.
- [x] 6.3 Implementar `lib/funcionalidades/lembretes/apresentacao/card_proximos_lembretes.dart` e integrar pontos de entrada mínimos em `inicio_page.dart` (até 3 lembretes ativos prioritários do veículo selecionado + "Ver todos", sem duplicar manutenções nem exibir concluídos na linha do tempo), `detalhes_veiculo_page.dart` (acesso a lembretes do veículo) e `manutencao_page.dart` (ação opcional "Criar lembrete para a próxima manutenção" após salvar, sem inventar datas/intervalos e sem conclusão automática), verificando com testes de widget e regressão de `inicio_page` e `manutencao_telas_test`.

## 7. Verificação, revisão e UAT em emulador

- [x] 7.1 Executar `flutter analyze`, suíte completa `flutter test`, build do APK debug e `openspec validate mobile-lembretes-e-vencimentos --strict` com zero erros ou avisos.
- [x] 7.2 Executar revisão de código e revisão de segurança (isolamento por conta/veículo, permissões Android mínimas sem `SCHEDULE_EXACT_ALARM`, integridade D-R1, ausência de segredos/dados sensíveis em logs) e corrigir eventuais achados.
- [x] 7.3 Executar roteiro de UAT offline (cadastro data/km/ambos, antecedência, recorrência com virada de mês, atualização por odômetro, conclusão com atalho de manutenção, atalho pós-manutenção, exclusão/desfazer, card da tela inicial, notificações com permissão concedida e negada, backup v3 → v4 e restauração) exclusivamente no emulador `MV_Antigravity` (`adb -s emulator-5556`) com dados fictícios.

## Workflow follow-up

- Aguardar autorização explícita para commits na branch `feat/mobile-lembretes` (separando o ponto de entrada em telas compartilhadas conforme `docs/coordenacao.md`), revisão externa (Codex/humano), incremento de versão (`1.5.0+7`) na integração e arquivamento da mudança OpenSpec.

## 8. Correções da 3ª revisão independente e decisão arquitetural (Alternativa B)

- [x] 8.1 Reconstrução pós-restauração por marcador transacional Drift (`estado_notificacoes_escopo.geracao_restauracao` incrementada na mesma transação de `BackupLocal.restaurar()`, `geracao_reconciliada` só avança sem `false`/exceção da camada nativa), com testes de interrupção após o commit, falha durante a reconciliação e reinicialização.
- [x] 8.2 Validação D-R1 sobre o estado efetivamente aplicado (mantidos usam vínculos locais; substituídos/importados usam os vínculos gravados) com o cenário de regressão do Codex em `backup_lembretes_test.dart`.
- [x] 8.3 Teste determinístico de concorrência (`CountDownLatch`, `Thread.State.BLOCKED`, ordem de eventos, bloqueio pós-revogação).
- [x] 8.4 Escopos locais opacos (`escopo_opaco`) na camada nativa e correção da documentação de privacidade.
- [x] 8.5 Registrar a decisão arquitetural aprovada (Alternativa B), o risco residual aceito e seus limites em `proposal.md`, `design.md`, `specs/lembretes/spec.md` e `revisoes.md`; registrar separadamente a limitação de autenticação (sem alterar o módulo de autenticação).
- [x] 8.6 Teste do toque na notificação (intent explícita sem extras/ação/dados) e de troca direta de conta; validação final (Kotlin/Robolectric, `flutter analyze`, `flutter test`, `openspec validate --strict`, builds debug e pessoal, inspeção de permissões do APK pessoal, UAT e reboots no `emulator-5556`, toque real na notificação).
- [x] 8.7 Organizar correções e decisão em commits locais na branch `feat/mobile-lembretes` (sem merge, push, rebase, arquivamento ou operação no Samsung).

## 9. Finalização após a 4ª revisão independente (`fix/mobile-lembretes-finalizacao`)

- [x] 9.1 Corrigir `_reavaliarPorOdometroInterno`: `exibirAgora == false` (vencimento e antecedência) passa a impedir a confirmação da reconstrução.
- [x] 9.2 Preservar a alocação local como referência de recuperação até `cancelar` e `limparEmissao` concluírem (reconciliação, conclusão, exclusão, edição); `cancelarParaLembrete` passa a retornar `bool`.
- [x] 9.3 Autorrevisão transversal (exibirAgora, agendar, cancelar, limparEmissao, remoção de alocações, reconciliação, reconstrução, conclusão/edição/exclusão e odômetro) e matriz de falhas em `revisoes.md`.
- [x] 9.4 Testes de regressão (9 novos), demonstrando 6 falhas no código anterior e aprovação após a correção.
- [x] 9.5 Validação: `flutter analyze`, `flutter test` (358), Kotlin/Robolectric (10), `openspec validate --strict`, builds debug e pessoal, permissões do APK pessoal, UAT e reboots no `emulator-5554`.
- [ ] 9.6 Aguardar a revisão independente incremental do Codex; merge, push, rebase e arquivamento OpenSpec não autorizados nesta etapa.

## 10. Revisão dos critérios de notificação e resultado de `exibirAgora`

- [x] 10.1 Assinatura estável dos critérios + coluna nullable `assinatura_criterios` (schema 7 não publicado, fora do backup formato 4); entregas de critérios antigos não marcam a revisão atual; descarte idempotente de alocações obsoletas preservando publicação vigente.
- [x] 10.2 `exibirAgora` com resultado detalhado (`publicada`, `jaRegistrada`, `semPermissao`, `sessaoInvalida`, `falha`) no Manager/canal, sem alterar a arquitetura de autorização.
- [x] 10.3 Testes: 9 Dart de regressão, 1 Kotlin, coluna verificada na migração histórica 6→7 (fixture real, dados fictícios).
- [x] 10.4 Validação completa (analyze, test 367, Kotlin 11, openspec, builds debug/pessoal, permissões, UAT e reboots no Pixel8 com `.debug`).
- [x] 10.5 Registrar o incidente de desinstalação no Pixel8 e as regras de proteção de dispositivos em `revisoes.md`.
- [ ] 10.6 Revisão independente final do Codex; merge, push, rebase e arquivamento não autorizados.
