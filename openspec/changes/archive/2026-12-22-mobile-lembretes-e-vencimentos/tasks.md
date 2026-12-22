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
- [x] 9.6 Revisão independente incremental do Codex — encerrada: parecer BLOCKED anterior superado pelo PASS da auditoria da Rodada 11 (estado final integral, incluindo estes itens); ver `revisoes.md` Rodada 13. Merge, push, rebase e arquivamento seguem não autorizados.

## 10. Revisão dos critérios de notificação e resultado de `exibirAgora`

- [x] 10.1 (substituída pela seção 11: revisão persistente) Assinatura estável dos critérios + coluna nullable `assinatura_criterios` (schema 7 não publicado, fora do backup formato 4); entregas de critérios antigos não marcam a revisão atual; descarte idempotente de alocações obsoletas preservando publicação vigente.
- [x] 10.2 `exibirAgora` com resultado detalhado (`publicada`, `jaRegistrada`, `semPermissao`, `sessaoInvalida`, `falha`) no Manager/canal, sem alterar a arquitetura de autorização.
- [x] 10.3 Testes: 9 Dart de regressão, 1 Kotlin, coluna verificada na migração histórica 6→7 (fixture real, dados fictícios).
- [x] 10.4 Validação completa (analyze, test 367, Kotlin 11, openspec, builds debug/pessoal, permissões, UAT e reboots no Pixel8 com `.debug`).
- [x] 10.5 Registrar o incidente de desinstalação no Pixel8 e as regras de proteção de dispositivos em `revisoes.md`.
- [x] 10.6 Revisão independente final do Codex — encerrada: parecer BLOCKED anterior superado pelo PASS da auditoria da Rodada 11 (revisão final do módulo); ver `revisoes.md` Rodada 13. Merge, push, rebase e arquivamento seguem não autorizados.

## 11. Correção da auditoria independente (parecer BLOCKED): revisão persistente, protocolo N1→D→N2, publicação durável e cancelamento geral

- [x] 11.1 Revisão persistente `revisao_criterios` (`lembretes` NOT NULL DEFAULT 1; `notificacoes_lembretes` nullable) no schema 7 não publicado, substituindo `assinatura_criterios`; fora do backup formato 4. Evidência: `migracao_test.dart` (fixture real 6→7) e `protocolo_revisao_test.dart`.
- [x] 11.2 Centralizar edição/conclusão/exclusão/reativação no serviço com protocolo N1→D→N2 e compare-and-set; UI usa o serviço. Evidência: `protocolo_revisao_test.dart` (N1, A→B→A, A→B→C, CAS, transição interrompida).
- [x] 11.3 Marcação `notificado*` condicional por revisão/estado/escopo. Evidência: teste de revisão alterada entre leitura e gravação.
- [x] 11.4 Publicação com intenção durável e commit único; `PUBLICADA_NAO_CONFIRMADA` tratada como falha (imediato e receiver); resolução de intenções com revalidação. Evidência: `NotificacoesLembretesRevisaoNativeTest` e `protocolo_revisao_test.dart`.
- [x] 11.5 Retentativas (5 min, máx. 3), esgotamento com referência preservada, retenção durável de alarme durante a transição e rearme com alarme novo. Evidência: testes Kotlin correspondentes.
- [x] 11.6 `cancelarTodas` com resultado booleano, ids pendentes persistidos e Dart sem apagar linhas em cancelamento parcial. Evidência: testes Kotlin e `logout com cancelarTodas parcial`.
- [x] 11.7 Reparo restrito de bases v7 intermediárias (somente desenvolvimento) e falha fechada em produção. Evidência: `protocolo_revisao_test.dart` (migração intermediária).
- [x] 11.8 Backup/restauração: lembrete novo nasce com revisão 1; local preservado mantém a revisão. Evidência: `protocolo_revisao_test.dart` (backup).
- [x] 11.9 Testes de mutação (7 Dart e 6 Kotlin), todas as mutações detectadas por falha de teste (não por compilação); registrados em `revisoes.md` (rodada 7).
- [x] 11.10 Corrigir a inconsistência da Alternativa B em `design.md` e documentar riscos residuais e a investigação do Gradle Wrapper (sem alterar `.gitignore` nem versionar arquivos do wrapper).
- [x] 11.11 Validação: `flutter analyze` (0), `flutter test` (389), Kotlin/Robolectric (35), `openspec validate --strict`, `assembleDebug`/`assemblePessoal`, permissões do APK pessoal, `git diff --check`.
- [x] 11.12 UAT em emulador (somente `.debug`, `adb -s emulator-5554`) das novas rotas nativas — **executada em 2026-12-22 (Rodada 8 de `revisoes.md`): 14 PASS, 0 FAIL, 1 NÃO EXECUTADO** (cenário 12, reboot após logout: a build debug não tem OIDC e não há credenciais). Cenário 12 permanece NÃO EXECUTADO; cobertura automatizada aceita condicionada à reprodução independente pelo Codex; validação de logout em ambiente autenticado real exigida antes de publicação futura com autenticação habilitada. **Mantida aberta aguardando a confirmação da auditoria independente.** **Concluída em 2026-12-22 (Rodada 12 de `revisoes.md`):** UAT original (Rodada 8) + UAT complementar de restauração, ambas em `emulator-5554` (`.debug`); cenário 12 permanece NÃO EXECUTADO manualmente, coberto por testes automatizados aceitos e reproduzidos independentemente pela auditoria (PASS). A validação de logout em ambiente autenticado real (OIDC) segue como **pré-requisito de qualquer publicação futura com autenticação habilitada**.
- [x] 11.13 Nova auditoria independente do Codex; commit, push, merge, rebase e arquivamento não autorizados. **Encerrada:** a nova auditoria ocorreu e o parecer BLOCKED está registrado na Rodada 9 de `revisoes.md`; os achados foram corrigidos (seção 12) e superados pelo PASS final registrado na Rodada 12.
- [x] 11.14 Rodada 9: eliminar o desvio do protocolo N1 → D → N2 (coordenador nulo aborta com falha recuperável), CAS com revisão esperada em concluir/excluir/desfazer/salvar, feedback de UI, inventário dos caminhos de escrita e mutações reproduzíveis (`evidencias-rodada9/`); `flutter analyze` 0, `flutter test` 429/429, Kotlin 35/35.

## 12. Rodada 10: bloqueio persistente de restauração (janela entre commit Drift e revogação nativa)

- [x] 12.1 Desenho técnico (escopo por conta, fases `PREPARADA`/`CONFIRMADA`/`PUBLICANDO`, recuperação pelo contador) registrado em `design.md` (seção 9) e aprovado condicionalmente; condições do usuário incorporadas (dependência circular, logout/novo login, identidade do contador, persistência).
- [x] 12.2 Nativo: registro durável por escopo, protocolo R1/R2/liberar/finalizar/cancelar, gates no receiver, `podeEntregar`, `exibirAgora`, intenções, `iniciarTransicao`, rearme e boot; flag de divergência memória/disco. Evidência: `NotificacoesLembretesRestauracaoNativeTest` (13).
- [x] 12.3 Dart: `executarRestauracao` na fila do coordenador, recuperação por comparação com o Drift, reconciliação em dois modos (`preparar`/`publicar`), CAS do contador na transação do backup, `BackupLocal(protocolo:)`. Evidência: `protocolo_restauracao_test.dart` (21).
- [x] 12.4 Schema 7, backup formato 4, migração 6 → 7 e política não destrutiva preservados (sem alteração de schema; testes existentes passam).
- [x] 12.5 Script de mutação reescrito (logs reais, hash de todos os arquivos, patches validados com `git apply --check`/`-R`, linha de base) e 25 mutações novas, todas detectadas por falha de teste. Evidência: `evidencias-rodada10/`.
- [x] 12.6 Validação: `flutter analyze` (0), `flutter test` (450), Kotlin/Robolectric `--rerun-tasks` (48), `openspec validate --strict`, `assembleDebug`/`assemblePessoal`, permissões do APK pessoal, `git diff --check`.
- [x] 12.7 Auditoria independente do Codex; commit, push, merge, rebase e arquivamento não autorizados. UAT em dispositivo/emulador **não** executado nesta rodada (proibido pela instrução). **Encerrada:** a auditoria ocorreu e o parecer BLOCKED está registrado na Rodada 10 de `revisoes.md`; os achados foram tratados na Rodada 11 (seção 13) e superados pelo PASS final registrado na Rodada 12.

## 13. Rodada 11: encerramento do ciclo de refinamento do módulo de lembretes

- [x] 13.1 Registro nativo `restauracoes_json`: validação estrita fail-closed (entrada não-objeto, token vazio/ausente/não texto, `g` e fase inválidos, JSON ilegível), preservação do registro e diagnóstico.
- [x] 13.2 Avisos por data de vigência preservada que vencem durante o bloqueio deixam de ser suprimidos; substituídas/novas inalteradas.
- [x] 13.3 Decisão documentada: sem notificação retroativa para datas já vencidas antes da restauração.
- [x] 13.4 Contador inesperado em `PUBLICANDO`: classificado como inalcançável por operações normais; risco residual e diagnóstico documentados.
- [x] 13.5 Corrupção irrecuperável dos metadados técnicos: diagnóstico e limitação documentados; limpar dados do aplicativo não é aceito.
- [x] 13.6 Testes direcionados (Kotlin e Dart) e validações completas (resultados em `revisoes.md`, Rodada 11).
- [x] 13.7 Última auditoria focada nos achados da Rodada 11; commit, push, merge e instalação no Samsung não autorizados. **Encerrada em 2026-12-22:** auditoria independente do Codex sobre a Rodada 11 com parecer **PASS**, sem achados bloqueantes (Rodada 12 de `revisoes.md`). Commit, push, merge e instalação no Samsung seguem não autorizados.
