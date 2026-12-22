# Revisões — mobile-lembretes-e-vencimentos

Documento único e rastreável consolidando:
- **Rodadas 1 e 2 — Revisões independentes (Codex)** na branch `feat/mobile-lembretes` (`D:\Projetos\MeusVeiculos-agy`);
- **Rodada 3 — Autorrevisão (Antigravity)** sobre o intervalo `198aaf0..4c8ad30`, com correções de endurecimento nativo e cobertura Kotlin/Robolectric. A **aprovação final independente** será realizada posteriormente pelo Codex.

## Arquitetura adotada (2ª rodada e endurecimento da 3ª autorrevisão)

Para eliminar a dependência dos receivers de terceiros (`flutter_local_notifications`) e da fila Dart em memória, a camada de notificações locais Android utiliza **implementação nativa própria em Kotlin**:

- **`NotificacoesLembretesStore.kt`**: persiste em `SharedPreferences("meusveiculos_notif_auth", MODE_PRIVATE)` (com `commit()` síncrono verificado em todas as mutações críticas e modo fail-closed em memória `estadoAutorizacaoIncerto` em caso de falha de gravação) a autorização de entrega (`escopo_ativo` como **identificador local opaco**, `geracao_sessao`, `autorizado`, `limpeza_pendente`), agendamentos e controle de emissão por `(escopoOpaco, lembreteId, estagio)`, protegido por um lock compartilhado (`NotificacoesLembretesStore.lock`). **Sem `issuer`, `subject`, e-mail, dados pessoais, placa, veículo, quilometragem ou título específico** — apenas identificadores locais opacos (`escopo_opaco` e `lembreteId`).
- **`NotificacoesLembretesManager.kt`**: agenda alarmes exclusivamente inexatos (`AlarmManager.setAndAllowWhileIdle`, sem `SCHEDULE_EXACT_ALARM` e sem `INTERNET`), executa rollback no store se o agendamento no `AlarmManager` falhar, publica apenas texto genérico (`"Meus Veículos"` / `"Você tem um lembrete. Abra o MeusVeiculos para consultar."`), protege atomicamente autorização → publicação → registro sob o lock compartilhado, retorna `Boolean` explícito em `cancelar` e `limparEmissao`, revoga autorização em disco **antes** de cancelar alarmes/notificações e mantém `limpeza_pendente` enquanto houver qualquer falha de persistência ou cancelamento de alarme/notificação.
- **`LembreteAlarmeReceiver.kt` (`exported="false"`)**: revalida a autorização persistente e anti-duplicidade antes de publicar qualquer aviso; ao publicar com sucesso via `NotificationManagerCompat.notify`, registra o instante da publicação aceita pelo Android (`entregueEmUtcMs`). Alarmes obsoletos de gerações anteriores nunca cancelam nem removem agendamentos válidos de outra geração que reutilizaram o mesmo `id`, e registros de publicação ainda não sincronizados com o Dart são preservados.
- **`LembreteBootReceiver.kt` (`exported="false"`)**: escuta `BOOT_COMPLETED`, `MY_PACKAGE_REPLACED`, `TIMEZONE_CHANGED`, `TIME_SET` e `QUICKBOOT_POWERON`; bloqueia qualquer reagendamento quando a sessão está encerrada, com limpeza pendente ou em estado incerto (fail-closed) e conclui limpezas pendentes.
- **`notificacoes_lembretes.dart` + `estado_notificacoes_escopo` (Drift schema 7)**: integra o `MethodChannel('meusveiculos/notificacoes')` usando exclusivamente o identificador local opaco (`escopo_opaco`), isola falhas de `ativarSessao` (fail-closed) sem duplicar ações em exceção, sincroniza publicações confirmadas pelo Android (nunca presumindo entrega pelo relógio), garante IDs positivos de 31 bits (`1..2147483647`), trata concorrência entre alarmes atrasados e odômetro e controla a reconstrução pós-restauração por **geração transacional no banco Drift** (`geracao_restauracao > geracao_reconciliada`), incrementada na mesma transação de `BackupLocal.restaurar()` e concluída somente sem retornos `false` nem exceções da camada nativa.

## Matriz de achados — Rodadas 1 e 2 (Revisões Independentes — Codex)

| ID | Rodada | Origem | Categoria | Achado | Solução implementada | Teste correspondente | Limitações remanescentes |
| --- | --- | --- | --- | --- | --- | --- | --- |
| R1-01 | 1ª | Revisão independente (Codex) | Notificações / IDs | Derivação de IDs por hash sujeita a colisões e sem persistência local | Tabela local `notificacoes_lembretes` (schema 7, não exportada em backup) com alocação persistente por `(escopo_conta, lembrete_id, criterio, estagio)` | `notificacoes_lembretes_test.dart` (limites 31-bit e reconstrução) | Nenhuma dentro do limite de 2³¹−1 registros simultâneos |
| R1-02 | 1ª | Revisão independente (Codex) | Notificações / Fuso | Uso apenas de offset sem fuso IANA real nem reagendamento em mudança de fuso/relógio | `MethodChannel('meusveiculos/fuso_horario')` com `TimeZone.getDefault().id` + `ACTION_TIMEZONE_CHANGED`/`ACTION_TIME_CHANGED` + recálculo no `LembreteBootReceiver` | `notificacoes_lembretes_test.dart`; `NotificacoesLembretesNativeTest.kt` | Em *Force Stop* o Android suspende broadcasts até reabertura do app |
| R1-03 | 1ª | Revisão independente (Codex) | Desempenho / Odômetro | Reavaliação por odômetro carregava histórico completo em vez da leitura mais recente | `RegistrosLocais.odometroAtual(veiculoId)` com ordenação canônica e `LIMIT 1`, respeitando escopo da conta | `odometro_lembretes_test.dart` (`odometroAtual (LIMIT 1)`) | Nenhuma |
| R1-04 | 1ª | Revisão independente (Codex) | Backup / D-R1 | Vínculos de lembretes validados apenas contra o arquivo, ignorando registros locais mantidos/substituídos | Validação D-R1 contra estado final efetivo em `backup_local.dart` | `backup_lembretes_test.dart` | Nenhuma |
| R2-01 | 2ª | Revisão independente (Codex) | Segurança / Arquitetura | Isolamento entre contas dependia da fila Dart e dos receivers padrão do plugin `flutter_local_notifications` | Implementação Android nativa própria (`NotificacoesLembretesStore`, `NotificacoesLembretesManager`, `LembreteAlarmeReceiver`, `LembreteBootReceiver`) com autorização persistente e lock compartilhado (endurecida em N-01..N-04) | `NotificacoesLembretesNativeTest.kt`; `notificacoes_lembretes_test.dart`; `lembretes_uat_test.dart` (reboots reais no `emulator-5556`) | Ver limitações documentadas do Android |
| R2-02 | 2ª | Revisão independente (Codex) | Segurança / Privacidade | Notificações expunham veículo/título/km dependendo apenas de `NotificationVisibility.private` | Conteúdo estritamente genérico (`"Meus Veículos"` / `"Você tem um lembrete. Abra o MeusVeiculos para consultar."`) em Dart, Kotlin, `Intent` extras e `SharedPreferences` | `NotificacoesLembretesNativeTest.kt`; `notificacoes_lembretes_test.dart`; `odometro_lembretes_test.dart` | Nenhuma |
| R2-03 | 2ª | Revisão independente (Codex) | Segurança / Logout e Limpeza | Limpeza pendente ficava apenas em memória e falhas de cancelamento podiam deixar estado inconsistente | Persistência de `limpeza_pendente` e `ids_pendentes_limpeza` em `SharedPreferences` + registros residuais no SQLite, mantendo pendência sob qualquer falha de `commit()` ou `AlarmManager.cancel` (N-01, N-04) | `NotificacoesLembretesNativeTest.kt`; `notificacoes_lembretes_test.dart` | Notificações já postadas antes de falha total de `NotificationManager` só somem após recuperação ou descarte, com texto genérico |
| R2-04 | 2ª | Revisão independente (Codex) | Entrega / Concorrência | Aviso era considerado entregue apenas porque o horário previsto passou | Publicação registrada apenas após aceitação de `NotificationManagerCompat.notify` em `LembreteAlarmeReceiver`/`exibirAgora`; sincronização antes de reconciliar/reavaliar; odômetro dispara se alarme por data atrasou sem publicação | `NotificacoesLembretesNativeTest.kt`; `notificacoes_lembretes_test.dart` | Confirma publicação pelo Android (não visualização pelo usuário); deduplicação *best-effort* |
| R2-05 | 2ª | Revisão independente (Codex) | Entrega / Preservação | Reconciliação ou edição podia cancelar notificações publicadas ainda pertinentes | Preservação explícita de notificações publicadas enquanto o estágio permanece pertinente; cancelamento apenas ao voltar a `emDia`, concluir ou excluir | `notificacoes_lembretes_test.dart` | Nenhuma |
| R2-06 | 2ª | Revisão independente (Codex) | Entrega / Limites 31-bit | `AUTOINCREMENT` do SQLite (64-bit) não era limitado ao intervalo positivo de 31 bits do Android (`1..2147483647`) | Validação `idNotificacaoAndroidValido` (`1..0x7fffffff`) no Dart e Kotlin, com busca de slot livre sem truncamento | `notificacoes_lembretes_test.dart` | Falha fechada (`StateError`) apenas no caso teórico de 2.147.483.647 notificações simultâneas |
| R2-07 | 2ª | Revisão independente (Codex) | Backup / D-R1 | Estado final efetivo precisava diferenciar mantidos, substituídos e importados, além de reconstrução pós-restauração sob falha | Classificação `_DestinoRegistro { mantido, substituido, importado }` em 3 fases em `backup_local.dart` + `reconstruirAposRestauracao()` com `reconstrucaoPendente` persistida em `SharedPreferences` | `backup_lembretes_test.dart`; `notificacoes_lembretes_test.dart`; `odometro_lembretes_test.dart` | Nenhuma |
| R2-08 | 2ª | Revisão independente (Codex) | Migração 6 → 7 | Teste de migração usava banco atual em vez de banco gerado pelo código histórico da 1.4.0 (`bfc9849`) | Fixture binária real `banco_v6_bfc9849.sqlite` gerada pelo commit `bfc9849`, validada antes e após migração 6 → 7 | `migracao_test.dart` | Nenhuma |

## Matriz de achados — Rodada 3 (Autorrevisão — Antigravity, intervalo `198aaf0..4c8ad30`)

> **Nota de governança:** Os achados `N-01` a `N-06` foram levantados em autorrevisão estática do Antigravity (não revisão independente). A revisão e aprovação final permanecem a cargo do Codex.

| ID | Categoria | Achado | Solução implementada | Teste correspondente |
| --- | --- | --- | --- | --- |
| N-01 | Segurança / Persistência | Retorno booleano de `SharedPreferences.Editor.commit()` era ignorado em todas as gravações críticas (exceto `registrarAgendamento`) | Verificação explícita do retorno de `commit()` em todas as mutações críticas de `NotificacoesLembretesStore.kt`; modo fail-closed (`estadoAutorizacaoIncerto = true`) em falha de persistência, com gravação mínima de emergência e retorno `"falhaPendente"` sem jamais reportar `"limpo"` | `NotificacoesLembretesNativeTest.falhaDeCommitNaInvalidacaoMantemFailClosedENaoReportaLimpo` |
| N-02 | Segurança / Concorrência | `@Synchronized` em métodos de instância de `NotificacoesLembretesStore` era inócuo (nova instância por chamada) e havia janela TOCTOU entre `podeEntregar`, `publicarNotificacaoGenerica` e `registrarEntrega` | Lock compartilhado `NotificacoesLembretesStore.lock` em todas as operações críticas de `NotificacoesLembretesStore` e `NotificacoesLembretesManager`; `registrarEntrega` revalida autorização/escopo/geração sob o mesmo lock | `NotificacoesLembretesNativeTest.concorrenciaEntreAlarmeReceiverEInvalidacaoRespeitaLockCompartilhado` |
| N-03 | Integridade / IDs | `processarAlarmeRecebido` cancelava o `PendingIntent` e removia o registro do store sem validar se o `id` já pertencia a outra geração/sessão ou a uma publicação ainda não sincronizada com o Dart | `classificarAlarmeBloqueado()` diferencia `IGNORAR` (ID reutilizado por outra sessão/geração/lembrete), `APENAS_CANCELAR_ALARME` (publicação já registrada aguardando sincronização) e `CANCELAR_E_REMOVER` (mesmo registro não entregue) | `NotificacoesLembretesNativeTest.alarmeObsoletoNaoCancelaNemRemoveAgendamentoValidoDaNovaSessao`; `NotificacoesLembretesNativeTest.alarmeDuplicadoAposPublicacaoPreservaRegistroNaoSincronizadoComDart` |
| N-04 | Segurança / Recuperação | Fallback de `invalidarSessaoELimpar` chamava `marcarLimpezaConcluida()` mesmo quando `cancelarAlarme` falhou no `AlarmManager`; `agendar` não fazia rollback no store em falha do `AlarmManager` | `invalidarSessaoELimpar` mantém `limpezaPendente = true` e persiste `ids_pendentes_limpeza` sempre que `cancelarAlarme` ou `cancelAll()` falhar; `recuperarLimpezaPendente` só conclui após sucesso total; `agendar` executa rollback no store se `AlarmManager` falhar | `NotificacoesLembretesNativeTest.falhaDeCancelamentoDeAlarmeMantemLimpezaPendenteMesmoComCancelAllOkERecupera`; `NotificacoesLembretesNativeTest.falhaAoAgendarNoAlarmManagerFazRollbackNoStore` |
| N-05 | Confiabilidade / Dart | `CoordenadorSessaoNotificacoes.executar` executava `acao` mesmo após falha de `ativarSessao` e podia re-executar `acao` em exceção; `_reconstrucaoPendente` ficava apenas em memória | `ativarSessao` isolado em `try/catch` próprio com fail-closed (`geracaoNativa <= 0` ou exceção retorna `null`); `acao` executada fora do `catch`; `reconstrucao_pendente` persistida em `SharedPreferences` via `definirReconstrucaoPendente` | `notificacoes_lembretes_test.dart` (`coordenador não executa ação quando ativarSessao falha e não duplica ação em exceção`; `pendência de reconstrução pós-restauração persiste entre reinicializações do serviço`) |
| N-06 | Evidências / Kotlin | Nenhum teste automatizado exercitava o código Kotlin nos cenários críticos de falha, concorrência e reboot | Nova suíte nativa `NotificacoesLembretesNativeTest.kt` (JUnit 4 + Robolectric 4.16) exercitando `NotificacoesLembretesStore`, `NotificacoesLembretesManager`, `LembreteAlarmeReceiver` e `LembreteBootReceiver` + modos `preparar_ativo`/`verificar_pos_reboot_ativo` e `--no-uninstall` no UAT de reboot no `emulator-5556` | `:app:testDebugUnitTest` (7/7 passaram) + UAT e reboots reais no `emulator-5556` |

## Rodada 4 — Correções da 3ª revisão independente (Codex sobre `198aaf0..3a00279`) e decisão arquitetural definitiva (Alternativa B)

> **Decisão arquitetural aprovada (Alternativa B):** aprovada explicitamente a manutenção do funcionamento offline dos lembretes (inclusive após morte do processo e reboot) com aceitação explícita e limitada do risco residual descrito abaixo. A **aprovação definitiva para integração** depende da revisão independente final do Codex considerando esta decisão arquitetural, sem exigir garantias impossíveis sob falha total de armazenamento.

| Item | Categoria | Achado (3ª revisão independente — Codex) | Estado / Solução implementada | Teste / Evidência |
| --- | --- | --- | --- | --- |
| 1 | Segurança / Arquitetura | Flag em memória (`estadoAutorizacaoIncerto`) não garante revogação após morte do processo quando todas as gravações persistentes falham | **APROVADA ALTERNATIVA B.** Reconhecido explicitamente que nenhuma flag em memória ou nova tentativa de escrita garante revogação sob falha total de persistência + morte do processo. Mantidos: implementação nativa Kotlin, autorização persistente, lock compartilhado, revogação antes do cancelamento, verificação dos retornos de persistência, limpeza pendente com recuperação automática, identificadores locais opacos, notificações estritamente genéricas e ausência de `INTERNET`/`SCHEDULE_EXACT_ALARM` no APK pessoal. Risco residual formalmente delimitado em `proposal.md`, `design.md`, `specs/lembretes/spec.md` e abaixo | `NotificacoesLembretesNativeTest` (10/10, incluindo toque na notificação sem extras e troca direta de conta); `aapt2 dump permissions app-pessoal.apk`; `proposal.md`; `design.md`; `specs/lembretes/spec.md` |
| 2 | Confiabilidade / Backup | Janela entre commit da restauração no SQLite e callback de reconstrução; retornos `false` e exceções da camada nativa podiam ser ignorados | Tabela local `estado_notificacoes_escopo` (schema 7, não exportada em backup formato 4) com geração transacional (`geracao_restauracao` incrementada na **mesma transação** de `BackupLocal.restaurar()`); `cancelar` e `limparEmissao` retornam `bool` verificado; `geracao_reconciliada` só avança quando todas as etapas concluem sem `false` ou exceção | `notificacoes_lembretes_test.dart` (morte abrupta após commit sem callback, `false` em `cancelar`/`limparEmissao`, falha em `agendar`, reinicialização); `NotificacoesLembretesNativeTest.cancelarELimparEmissaoRetornamFalseQuandoCamadaNativaFalha`; `migracao_test.dart` |
| 3 | Backup / D-R1 | Fase 3 de `backup_local.dart` validava vínculos do registro do backup mesmo para registros locais mantidos (`substituir: false`) | Fase 3 corrigida para usar vínculos locais nos registros mantidos e vínculos efetivamente gravados nos substituídos/importados, preservando validação estrutural, isolamento de conta/veículo e bloqueio de vínculos inválidos no estado final | `backup_lembretes_test.dart` (`D-R1: registro local válido mantido não é recusado quando versão no backup tem vínculo ausente (mas substituir bloqueia)`) |
| 4 | Concorrência / Kotlin | Teste de concorrência dependia de `Thread.sleep` / espera temporal e não comprovava bloqueio da revogação nem ordem determinística | Teste reescrito com `CountDownLatch`, `CopyOnWriteArrayList`, verificação de `Thread.State.BLOCKED`, prova de não conclusão durante a seção crítica, ordem `publicacao:inicio → publicacao:fim → entrega:registrada → invalidacao:persistida → logout:concluido`, bloqueio pós-revogação e falha determinística sem o lock | `NotificacoesLembretesNativeTest.concorrenciaEntreAlarmeReceiverEInvalidacaoRespeitaLockCompartilhado` |
| 5 | Privacidade / Docs | Documentação afirmava ausência de dados de conta no armazenamento nativo e alarmes, mas `issuer`/`subject` eram persistidos como `escopoConta` | Substituído envio de `issuer`/`subject` para a camada nativa por identificador local opaco aleatório (`escopo_opaco` gerado via `Random.secure()` em `estado_notificacoes_escopo`), preservando isolamento de sessão e texto estritamente genérico; documentação corrigida | `notificacoes_lembretes_test.dart` (`camada nativa recebe apenas identificador local opaco, sem expor issuer ou subject`); `design.md`; `revisoes.md` |

## Rodada 5 — Finalização após a 4ª revisão independente (Codex sobre `3a00279..1a517cb`, branch `fix/mobile-lembretes-finalizacao`)

A decisão arquitetural (Alternativa B), a implementação Kotlin, os escopos opacos, a autorização persistente, o lock compartilhado e a reconstrução transacional foram **preservados sem alteração**. Schema 7 e backup formato 4 inalterados. Mudança restrita a `notificacoes_lembretes.dart` (Dart) e seus testes.

| # | Área | Achado | Correção | Evidência |
| --- | --- | --- | --- | --- |
| 1 | Confiabilidade / Reconstrução | `_reavaliarPorOdometroInterno` usava `continue` quando `exibirAgora` retornava `false` (vencimento e antecedência) sem marcar falha; `reconciliarTodas` podia avançar `geracao_reconciliada` | Extraído `_publicarPorOdometro`: `exibirAgora == false`, sessão invalidada ou cancelamento incompleto de alarmes redundantes retornam `false`; falha de um lembrete não aborta os demais, mas invalida o resultado (`tudoOk = false`). `reavaliarPorOdometro` passou a absorver exceções de persistência sem propagar | `notificacoes_lembretes_test.dart`, grupo "falhas de publicação por odômetro…": 4 variantes `exibirAgora` (false/exceção × antecedência/vencimento) |
| 2 | Confiabilidade / Recuperação | `_cancelarERemoverAlocacao` removia a linha local antes de `limparEmissao`; falha posterior deixava a marcação nativa de emissão sem referência (estágio bloqueado). `cancelarParaLembrete` ignorava o resultado de `limparEmissao` | Nova ordem **cancelar → limpar emissão → remover linha** (`_cancelarLimparERemoverAlocacao` por estágio e `_cancelarELimparLembrete` por lembrete: só remove linhas após todos os cancelamentos e a limpeza). Em falha as linhas permanecem e a próxima reconciliação (ou nova chamada) repete de forma idempotente. `cancelarParaLembrete` agora retorna `bool` | testes de exclusão, conclusão, `agendarParaLembrete` de concluído, odômetro não pertinente e lembrete inativo, todos com recuperação após reinicialização simulada |

### Matriz de operações, falhas, estado persistido e recuperação

| Operação | Falhas possíveis | Estado persistido que guia a recuperação | Mecanismo de recuperação | Tratamento |
| --- | --- | --- | --- | --- |
| `exibirAgora` (odômetro) | retorna `false` (permissão negada, sessão/geração inválida, emissão já registrada ainda não sincronizada); exceção | linha em `notificacoes_lembretes` (`entregue_em` nulo), `notificado*_em` nulo, `geracao_restauracao > geracao_reconciliada` | próxima reconciliação/reavaliação: sincroniza entregas confirmadas (marca `notificado*`), reaproveita a mesma alocação (`_obterOuAlocarId`) e repete | **falha recuperável**: `tudoOk=false`, reconstrução não confirmada; nunca marca notificado sem publicação |
| `exibirAgora` dispensado | lembrete já notificado (`notificado*_em` ≠ nulo) ou sem critério de km atingido | `notificado*_em` | — | **dispensado legitimamente**: não chama a camada nativa |
| `agendar` | `false`, exceção | linha sem `agendada_para` atualizado; marcador de reconstrução | reconciliação reagenda individualmente (comparação com `agendadosPendentesIds`) | falha recuperável (`tudoOk=false`) |
| `cancelar` | `false`, exceção | linha mantida | reconciliação / `encerrarEscopo` / `cancelarTodas` como fallback | falha recuperável; linha nunca removida antes do sucesso |
| `limparEmissao` | `false`, exceção | **linha local mantida** (referência) + marcação nativa de emissão | reconciliação (lembrete inativo, odômetro/data não pertinente) ou nova chamada de `cancelarParaLembrete`/`agendarParaLembrete` repetem cancelar+limpar (idempotentes) | falha recuperável; linha só é removida após `true` |
| Remoção de alocação | exceção do Drift | linha permanece | idem | falha recuperável |
| Cancelamento de alarmes por data redundantes após emissão por km | `cancelar` falha | linha da alocação por data | reconciliação (`!pendenteNoAgendador`/`jaEmitidoEstagio`) | falha recuperável (`tudoOk=false`); não limpa emissão, pois a marcação pertence ao estágio emitido |
| Reconciliação / reconstrução pós-restauração | qualquer falha acima, `obterEstado`, `recuperarLimpezaPendente` | `geracao_restauracao`/`geracao_reconciliada` no Drift | repetição em cada reconciliação (inicialização, foco, fuso/relógio); reinicialização do processo preserva o marcador | `geracao_reconciliada` só avança sem nenhuma falha |
| Conclusão / exclusão de lembrete | cancelamento ou limpeza falha | linhas mantidas; lembrete concluído/excluído sai de `listarTodosAtivos` | reconciliação trata "lembrete inativo" (passo 5) com `_cancelarELimparLembrete` | falha recuperável; `cancelarParaLembrete` retorna `false` |
| Edição de lembrete (`agendarParaLembrete`) | falhas de `agendar`/`cancelar`/`limparEmissao` | linhas e `agendada_para` | reconciliação completa seguinte | falha recuperável (sem confirmar reconstrução) |
| Atualização de odômetro (`reavaliarPorOdometro`) | falhas do passo odômetro, exceção do Drift | idem | próxima reavaliação/reconciliação | exceções absorvidas; sem propagação à interface |
| Encerramento de sessão / troca de conta | falha de cancelamento ou de limpeza nativa | `limpezaPendente` persistido **na camada nativa** e linhas residuais no Drift | `recuperarLimpezaPendente` e limpeza de escopos alheios na reconciliação | inalterado (decisão Alternativa B); isolamento entre contas preservado (consultas sempre filtradas por `escopo_conta`) |

### Evidência de regressão (falha antes, passa depois)

- Sobre o código anterior (`1a517cb`, com apenas o ajuste de assinatura de `cancelarParaLembrete` para retornar `bool`) os testes novos produziram **6 falhas em 9**: `exibirAgora` retornando `false` na antecedência e no vencimento (geração reconciliada avançava), exclusão, conclusão, odômetro não pertinente e lembrete inativo (linha removida com a marcação nativa ainda presente). As variantes com exceção já passavam (já eram tratadas). O teste de `agendarParaLembrete` de concluído também cobre o caminho corrigido.
- Após a correção: 9/9 novos testes passam.

### Achado adicional (edição de critérios)

Resolvido na Rodada 6 abaixo.

### Evidências de validação da rodada (emulador `Pixel8`, `emulator-5554`; Samsung não utilizado)

- `flutter analyze`: 0 issues. `flutter test`: **358/358** (349 anteriores + 9 novos).
- Kotlin/Robolectric `:app:testDebugUnitTest`: **10/10**, sem alteração de código nativo.
- `openspec validate mobile-lembretes-e-vencimentos --strict`: válido.
- `:app:assembleDebug :app:assemblePessoal`: BUILD SUCCESSFUL. APK pessoal: apenas `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED` e a permissão de receiver dinâmico próprio; sem `INTERNET` nem `SCHEDULE_EXACT_ALARM`; `LembreteAlarmeReceiver` e `LembreteBootReceiver` com `exported="false"`.
- UAT (`integration_test/lembretes_uat_test.dart`, com `POST_NOTIFICATIONS` concedida ao pacote `.debug`, dados fictícios e banco em memória, sem migração): passou, inclusive `ESPERAR_PERMISSAO=true`; reboot real com sessão ativa (`preparar_ativo` → `verificar_pos_reboot_ativo`) e após logout (`preparar_logout` → `verificar_pos_reboot`) passaram.

## Rodada 6 — Revisão dos critérios de notificação e resultado de `exibirAgora`

Autorizada após a aprovação de `8ce855c`/`c42ec1b`. Decisões aprovadas: coluna Drift (opção recomendada) e código de resultado no canal `exibirAgora`.

### Problema
Ao editar critérios, `LembretesLocais.salvar` zera `notificado*_em`, mas uma entrega nativa de critérios antigos continuava em `entregasConfirmadas` e era sincronizada de novo, re-marcando a revisão atual como notificada (supressão de aviso futuro). `entregue_em` × `atualizado_em` foi rejeitado por ser frágil (edição só descritiva, entrega não sincronizada).

### Solução (mínima)
- *(Superada pela Rodada 7: revisão persistente.)* **Assinatura estável** `assinaturaCriterios(Lembrete)` = data alvo, hora, km alvo, antecedência em dias e em km. Título, observação, recorrência e categoria **não** a alteram.
- **Persistência:** coluna nullable `assinatura_criterios` em `notificacoes_lembretes` (definição do schema 7, ainda não publicado; criada junto com a tabela na migração 6→7; **fora do backup**, formato 4 inalterado). Linhas sem assinatura (legadas) são compatíveis; sem backfill. A assinatura é gravada **antes** de agendar/publicar, de modo que uma publicação vigente ainda não sincronizada continua reconhecida após crash.
- **Sincronização:** entrega cuja linha tem assinatura diferente da atual é ignorada (não atualiza a linha nem marca `notificado*`).
- **Descarte de obsoletas** (`_descartarAlocacoesObsoletas`, na reconciliação e antes de publicar por odômetro): cancelar → limpar emissão do estágio → remover linha; se existir publicação vigente do mesmo estágio, só cancela/remove (não limpa a marcação), evitando duplicata. Em falha a linha obsoleta permanece como referência e é repetida (idempotente, inclusive após reinicialização); o estágio afetado fica como falha recuperável (reconstrução não confirmada).
- **`exibirAgora`:** o canal devolve `publicada | jaRegistrada | semPermissao | sessaoInvalida | falha` (`NotificacoesLembretesManager.exibirAgoraDetalhado`; `exibirAgora` booleano mantido como `== publicada`). `jaRegistrada` só é sucesso se houver entrega **vigente** do estágio (marca o lembrete a partir dela, sem republicar); marcação órfã/obsoleta é limpa e tratada como falha recuperável (autocorreção na tentativa seguinte). `semPermissao`, `sessaoInvalida` e `falha` nunca são sucesso.

### Matriz complementar
| Cenário | Estado persistido | Resultado |
| --- | --- | --- |
| Edição só de título/observação | assinatura inalterada | notificação e linha preservadas; sem republicação |
| Edição de km/data/hora/antecedência | assinatura difere | linhas antigas descartadas; entrega antiga ignorada; nova revisão reavaliada e agendada/publicada com novas alocações |
| Entrega antiga não sincronizada durante edição | linha obsoleta + entrega nativa | ignorada na sincronização; marcação limpa no descarte |
| Publicação vigente não sincronizada | linha com assinatura atual | reconhecida na sincronização ou via `jaRegistrada`; sem duplicata |
| Limpeza falha no descarte | linha obsoleta mantida | repetida em nova reconciliação/reinicialização |
| Marcação nativa órfã | marcação sem entrega vigente | limpa e republicada na tentativa seguinte |
| Permissão/sessão/falha | sem `notificado*` | reconstrução não confirmada |

### Evidências
- Mutação (assinatura desativada: `_obsoleta` sempre `false`): **4 dos 9 testes novos falham** (entrega antiga na edição, km de vencimento, data e antecedência, falha de limpeza com reinicialização); os demais são testes de garantia (título/observação, `jaRegistrada`, órfã, falhas reais) que também devem passar.
- `flutter analyze`: 0 issues. `flutter test`: **367/367** (358 + 9). Kotlin/Robolectric: **11/11** (10 + `exibirAgoraDetalhadoDistingueMotivosDaRecusa`). `openspec validate --strict`: válido. `:app:assembleDebug :app:assemblePessoal`: BUILD SUCCESSFUL. APK pessoal: apenas `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED` e permissão de receiver dinâmico próprio; sem `INTERNET`/`SCHEDULE_EXACT_ALARM`; receivers `exported="false"`.
- **Migração histórica 6→7** (`migracao_test.dart`, fixture binária real `banco_v6_bfc9849.sqlite`, dados fictícios): passa, com verificação adicional da coluna `assinatura_criterios` (nula por padrão, utilizável), `user_version = 7`, índices e dados v6 preservados; reabertura idempotente.
- UAT no `emulator-5554` (Pixel8), pacote `.debug` apenas (instalado com `adb install -r`, permissão `POST_NOTIFICATIONS` concedida só a ele): roteiro principal (`ESPERAR_PERMISSAO=true`) e reboots com sessão ativa e após logout, todos aprovados.

### Registro de incidente de dispositivo (rodada anterior)
Na Rodada 5, ao depurar a permissão de notificação, o pacote `com.meusveiculos.meus_veiculos` (versão 1.3.0, variante pessoal/instalação anterior) foi **desinstalado do emulador `emulator-5554` (Pixel8)** com `adb uninstall`, sem verificar dados, sem backup e sem autorização específica. Era um emulador de testes (não o Samsung), mas os dados desse pacote foram perdidos e não há como recuperá-los. Medidas a partir desta rodada: nenhuma desinstalação nem limpeza de dados sem verificar dados importantes, preservar backup quando aplicável e obter autorização específica; usar somente o pacote `.debug`; o Samsung não é tocado.

## Evidências de verificação final executadas (rodada 4, preservadas)

- **Testes nativos Android (Kotlin/Robolectric)**: `.\gradlew.bat :app:testDebugUnitTest` → **10/10 testes passaram** (`BUILD SUCCESSFUL`), cobrindo: falha de `commit()` (fail-closed), falha de cancelamento de alarme e recuperação, rollback em falha do `AlarmManager`, alarme obsoleto com ID reutilizado, alarme duplicado preservando registro não sincronizado, concorrência determinística com `CountDownLatch` + `Thread.State.BLOCKED`, retorno `false` de `cancelar`/`limparEmissao`, boot ativo vs boot pós-logout, toque na notificação (intent explícita para `MainActivity` sem ação/dados/categorias/extras) e troca direta de conta.
- **`flutter analyze`**: **0 issues** (`No issues found!`).
- **`flutter test`**: **349/349 testes passaram** (`All tests passed!`).
- **`openspec validate mobile-lembretes-e-vencimentos --strict`**: **válido** (`Change 'mobile-lembretes-e-vencimentos' is valid`).
- **Builds Android**: `.\gradlew.bat :app:assembleDebug :app:assemblePessoal` → **BUILD SUCCESSFUL** (incluindo `lintVitalPessoal`).
- **Inspeção de permissões do APK pessoal final** (`aapt2 dump permissions` e `aapt2 dump xmltree --file AndroidManifest.xml` em `src/mobile/build/app/outputs/apk/pessoal/app-pessoal.apk`):
  - Permissões presentes: apenas `android.permission.POST_NOTIFICATIONS`, `android.permission.RECEIVE_BOOT_COMPLETED` e `com.meusveiculos.meus_veiculos.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`.
  - **Confirmada ausência** de `android.permission.INTERNET` e `android.permission.SCHEDULE_EXACT_ALARM`.
  - `LembreteAlarmeReceiver` e `LembreteBootReceiver` com `android:exported="false"`.
- **UAT no emulador exclusivo `MV_Antigravity` (`emulator-5556`)**:
  - UAT principal (`flutter test integration_test/lembretes_uat_test.dart -d emulator-5556 --no-uninstall --dart-define=ESPERAR_PERMISSAO=true`): **PASSOU** (`All tests passed!`), cobrindo fuso IANA, agendamento 31-bit, entrega por odômetro com permissão concedida, cancelamento individual, recorrência 31/01 → 28/02, reconstrução pós-restauração v4, logout/revogação e smoke visual de `InicioPage`/`LembretesPage`.
  - Reboot com sessão ativa (`preparar_ativo` → reboot real no `emulator-5556` → `verificar_pos_reboot_ativo`): **PASSOU** (`autorizado == true`, `limpezaPendente == false`, 2 agendamentos preservados).
  - Reboot após logout (`preparar_logout` → reboot real no `emulator-5556` → `verificar_pos_reboot`): **PASSOU** (`autorizado == false`, `limpezaPendente == false`, 0 alarmes pendentes).

## Riscos residuais e limitações formalmente documentados

### 1. Risco residual aceito em notificações locais (Alternativa B)
- **Escopo exclusivo aceito:** em caso extremo de falha das gravações persistentes necessárias à revogação, seguida de morte do processo antes da recuperação, uma ou mais notificações genéricas obsoletas podem ser publicadas. A existência e o horário de um aviso genérico ainda podem revelar indiretamente a existência de um lembrete.
- **Limites inegociáveis (não autorizados):** esta aceitação **não** autoriza exposição de nome, placa, veículo, quilometragem, título do lembrete ou identificadores reais da conta; acesso direto a detalhes de lembretes de sessão anterior; ativação automática de sessão por notificação; ignorar falhas de persistência ou cancelamento; ou falhas de isolamento em condições normais de funcionamento.

### 2. Limitação separada do módulo de autenticação (fora da aceitação acima)
- A aceitação do risco residual de notificações **não se estende à autenticação**.
- Ao tocar em uma notificação, o `PendingIntent` abre exclusivamente a `MainActivity` pelo fluxo normal (sem extras, ação, dados ou categorias), respeitando integralmente o estado vigente da sessão sem restaurar conta nem navegar para registros a partir do alarme.
- **Limitação registrada separadamente (sem alterar o módulo de autenticação nesta mudança):** não se declara garantia de impossibilidade de acesso à conta anterior quando a própria exclusão persistente das credenciais (`ArmazenamentoTokens.limpar()`, `flutter_secure_storage`) também falhar.

### 3. Limitações reais da plataforma Android
1. **Publicação pelo Android × visualização pelo usuário**: o registro `entregueEmUtcMs` confirma que o sistema operacional aceitou a publicação (`NotificationManagerCompat.notify` retornou sem erro), não que o usuário efetivamente visualizou ou interagiu com a notificação na bandeja. É suficiente para deduplicação *best-effort* de disparo.
2. **Alarmes inexatos (`AlarmManager.setAndAllowWhileIdle`)**: sem `SCHEDULE_EXACT_ALARM`, o sistema pode atrasar disparos durante Doze, App Standby ou políticas agressivas de economia de bateria do fabricante.
3. **Sem garantia *exactly-once***: o Android não garante entrega exatamente uma vez diante de quedas de energia, encerramento abrupto do processo durante `NotificationManager.notify` ou ajustes manuais extremos de relógio. A deduplicação implementada é *best-effort* apoiada em estado persistente local e nativo.
4. **Forçar parada (*Force Stop*)**: se o usuário acionar "Forçar parada" nas configurações do Android, o sistema suspende alarmes e o `BOOT_COMPLETED` até que o aplicativo seja aberto manualmente novamente.
5. **Expiração de sessão com processo Flutter encerrado**: no modelo offline-first de `ServicoSessao`, tokens expirados com `refreshToken` mantêm acesso local em `EstadoSessao.offline` até tentativa de renovação em rede; `EstadoSessao.expirado` só ocorre com o app aberto. O receiver nativo não invalida sessões por relógio em segundo plano, coerente com notificações estritamente genéricas sem PII.

## Rodada 7 — Correção do parecer BLOCKED da auditoria independente (revisão persistente e publicação durável)

Autorização: aprovação condicional do desenho N1→D→N2 e implementação no worktree `fix/mobile-lembretes-finalizacao`. Nada commitado, sem push/merge/rebase/arquivamento; Samsung, `main`, financeiro e worktree do Antigravity não foram tocados; nenhum aplicativo foi desinstalado nem teve dados limpos. Desenho em `design.md` §7; requisitos em `specs/lembretes/spec.md`.

### Matriz de falhas (achado → correção → prova)
| Achado | Falha | Correção | Testes |
|---|---|---|---|
| 1 | `registrarEntrega` ignorado (imediato e receiver); `PUBLICADA` sem commit; geração confirmada em falha | `publicarComIntencao` (intenção → notify → commit único); `PUBLICADA_NAO_CONFIRMADA` = falha; retentativas 5 min × 3; esgotamento preserva referência | Kotlin: commit falho imediato/receiver, intenção, promoção, republicação, esgotamento, recuperação; Dart: não marca `notificado*`, republica e confirma |
| 2 | `cancelarTodas` engolia falhas; Dart apagava linhas | `Boolean`, ids pendentes persistidos, falha se não persistir; Dart só apaga com `true` | Kotlin: parcial, persistente após reinício, idempotente, falha de persistência; Dart: logout parcial |
| 3 | A→B→A revalidava; assinatura nula compatível | revisão monotônica; NULL/diferente = obsoleta; emissão por revisão | Dart: A→B→A, A→B→C; Kotlin: A→B→A, B→C, limpar emissão de revisão anterior |
| 4 | Corrida edição × publicação; `notificado*` incondicional | protocolo N1→D→N2 + CAS; retenção durável de alarme; marcação condicional | Dart: N1 aborta, CAS/exclusão, transições interrompidas; Kotlin: alarme na transição + morte de processo + boot |
| 5 (baixo) | `design.md:128` dizia "aguarda aprovação" | Alternativa B referenciada como aprovada | `openspec validate --strict` |

### Evidências de validação
- `flutter analyze`: 0 issues. `flutter test`: **389/389** (367 + 22 novos em `protocolo_revisao_test.dart`; fake nativo fiel em `agendador_nativo_fake.dart`). Kotlin/Robolectric: **35/35** (11 existentes adaptados + 24 em `NotificacoesLembretesRevisaoNativeTest`).
- `openspec validate mobile-lembretes-e-vencimentos --strict`: válido. `:app:assembleDebug :app:assemblePessoal`: BUILD SUCCESSFUL. APK pessoal: apenas `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED` e a permissão de receiver dinâmico próprio; sem `INTERNET`/`SCHEDULE_EXACT_ALARM`; receivers de lembrete `exported="false"`. `git diff --check`: sem erros de espaço (apenas avisos LF/CRLF de arquivos gerados).
- Migração real 6→7 (`banco_v6_bfc9849.sqlite`): passa, agora verificando `revisao_criterios` nas duas tabelas e ausência de `assinatura_criterios`; reparo de v7 intermediário só com flag, idempotente; sem flag falha fechado.
- Prova de schema 7 não publicado: `main` e a tag `v1.5.0+7` têm `schemaVersion = 6` (a `main` nem possui as tabelas de lembretes).

### Testes de mutação (cada proteção removida; todas detectadas por falha de teste, nenhuma por erro de compilação)
| Mutação | Resultado |
|---|---|
| D1 `marcarNotificado` sem condição de revisão | detectada (1 teste) |
| D2 CAS de revisão em `salvar` removido | detectada |
| D3 logout apaga linhas Drift com `cancelarTodas` parcial | detectada |
| D4 revisão não sobe em mudança de critérios | detectada (3 testes) |
| D5 falha de N1 não aborta a edição | detectada (2 testes) |
| D6 publicada-não-confirmada tratada como sucesso | detectada (2 testes) — a primeira variante (apenas `return true`) sobreviveu e foi trocada por uma mutação que de fato marca a entrega |
| D7 reconciliação não resolve transições | detectada (3 testes) |
| K1 falha de commit reportada como `PUBLICADA` | detectada |
| K2 retentativas sem limite | detectada (2 falhas) |
| K3 alarme em transição descartado em vez de retido | detectada |
| K4 `cancelarTodas` devolve `true` com falha | detectada |
| K5 gate de revisão obsoleta removido do diagnóstico | detectada |
| K6 `resolverIntencao` sem revalidação | detectada |
Script de apoio fora do repositório (scratchpad da sessão); mutações aplicadas e revertidas automaticamente.

### Riscos residuais
1. **Melhor esforço, sem garantia absoluta (nem exactly-once):** a publicação depende de permissão, sessão, armazenamento e `AlarmManager`. Risco residual de republicação: se a notificação foi aceita pelo Android, o commit falhou e o usuário a dispensou antes da recuperação, a recuperação pode republicá-la (ausência na bandeja não prova que nunca foi exibida); possível aviso repetido. Não há supressão deliberada de aviso legítimo, mas também não há garantia de entrega.
2. **Janela anterior ao N1:** uma notificação já publicada antes de N1 para critérios que serão editados permanece na bandeja até a próxima reconciliação/limpeza da revisão antiga.
3. **Reagendamento falho + reboot antes de abrir o app:** o registro retido/esgotado só é rearmado na próxima abertura (ou boot com autorização vigente); sem permissão de notificação ou com falhas persistentes de armazenamento/`AlarmManager` não há publicação.
4. **Falha total de armazenamento + morte de processo:** continua coberta pela Alternativa B (notificação genérica obsoleta possível, sem PII).
5. **UAT em emulador das novas rotas nativas:** executada na Rodada 8 (abaixo) com 14 cenários PASS e 1 NÃO EXECUTADO (logout); tarefa 11.12 permanece aberta.

### Gradle Wrapper (investigação separada, sem alterações)
- `android/.gitignore` ignora `/gradlew`, `/gradlew.bat` e `gradle-wrapper.jar` (padrão do `flutter create`); só `gradle/wrapper/gradle-wrapper.properties` é versionado (Gradle 9.3.1-all, sem `distributionSha256Sum`).
- O Flutter tool injeta `gradlew`, `gradlew.bat` e o `gradle-wrapper.jar` a partir do cache do SDK (`injectGradleWrapperIfNeeded`) quando ausentes. **A injeção foi identificada, mas não equivale à comprovação de um build reproduzível a partir de um checkout limpo** (não foi feito build em clone novo; o jar local vem do cache do SDK e não há `distributionSha256Sum`). Executar `gradlew` direto em clone novo exige que o Flutter tenha rodado antes (ou o wrapper seja gerado).
- Jar local (SHA-256 `16caeaf6…42da`) vem do cache do Flutter. **Possíveis melhorias que dependem de aprovação:** fixar `distributionSha256Sum` e/ou versionar os arquivos do wrapper (exigiria alterar `.gitignore`). Nenhuma foi aplicada.

## Rodada 8 — UAT em emulador das novas rotas nativas (tarefa 11.12)

Executada em 2026-12-22, a pedido, **manualmente pela interface** (toques via `adb`), sem testes automatizados contados como UAT. Os testes automatizados citados abaixo são apenas referência de cobertura e **não** constam como UAT executada.

### Ambiente e segurança operacional
- Emulador `Pixel8` confirmado (`ro.boot.qemu.avd_name`), serial `emulator-5554`; todos os comandos com `adb -s emulator-5554`. Samsung e pacote base não foram tocados (o pacote base nem está instalado no emulador).
- Somente o pacote `com.meusveiculos.meus_veiculos.debug`, versão 1.4.0 (+6), assinatura de depuração idêntica. Atualização por `adb install -r` do APK gerado do worktree (`flutter build apk --debug`); sem desinstalação, sem `pm clear`, sem limpeza de dados.
- Estado anterior verificado: o pacote debug **não tinha banco SQLite** (só `shared_prefs/meusveiculos_notif_auth.xml`: geração 27, 4 emissões, sessão `autorizado=false`; os UATs anteriores usaram banco em memória). Backup não destrutivo desse arquivo copiado antes da atualização (cópia fora do repositório).
- Build debug sem `dart-define` de OIDC: `permiteAutenticacao = false`; o app abre em `AreaLocal` (sessão local, sem login).
- Fuso do emulador GMT; `POST_NOTIFICATIONS` já concedida ao pacote debug. Modo avião alterado só no cenário 13 e restaurado ao valor original (`airplane_mode_on=0`).
- Registros de teste identificáveis (`UAT-C1…C6`, veículo `UATMarca`), mantidos no pacote debug.
- Evidência coletada por: `uiautomator dump`/capturas de tela, cópia somente leitura do banco e das preferências nativas via `run-as`, `dumpsys notification`/`dumpsys alarm`. O resumo de grupo do Android (id 2147483647) é do sistema e foi excluído da contagem de notificações do app.

### Resultado por cenário
| # | Cenário | Esperado | Observado | Resultado |
| --- | --- | --- | --- | --- |
| 1 | Lembrete por data | Criar `C1` (19:20) e receber a notificação | Alarme inexato agendado (`vencido`, rev. 1); notificação id 1 publicada às 19:23:27 (fim da janela do alarme inexato); ao reabrir o app a entrega foi sincronizada (`notificado_vencido_em` e `entregue_em` gravados) | PASS |
| 2 | Lembrete por odômetro | Receber `próximo` e `vencido` | `C2` (alvo 10.150, antec. 200 km) publicou `próximo` (id 2) na criação; `C4` (alvo 10.180) publicou `próximo` (id 10) e, após leitura de 10.200 km, `vencido` (id 12, rev. 4) | PASS |
| 3 | Alterar critérios de lembrete agendado | Revisão incrementa; alarme antigo removido; novo agendado | `C3` 19:55→20:10: rev. 1→2; agendamento 3 removido, 4 criado (20:10); um único alarme | PASS |
| 4 | Alterar antecedência | Revisão incrementa; marcação e notificação antigas descartadas | `C2` 200→100 km: rev. 1→2, `notificado_proximo_em` limpo, notificação id 2 cancelada (bandeja 0); 100→200: rev. 3, nova publicação id 11 (uma notificação) | PASS |
| 5 | Editar só título (observação não exercitada isoladamente) | Revisão e entrega preservadas | `C2` título alterado: rev. 1 mantida, marcação e agendamento id 2 preservados, bandeja com 1 notificação, sem republicação | PASS |
| 6 | A → B → A | Somente a revisão final vigente | `C3` 20:10→20:30→20:10: rev. 3 e 4; uma única linha/agendamento (id 6, rev. 4, 20:10); um alarme | PASS |
| 7 | Edições sucessivas | Somente o último estado vigente | `C3`: três edições seguidas (20:20, 20:25, 20:35): rev. 7; um único agendamento (id 9, rev. 7, 20:35). Limitação: a UI serializa as edições (~10 s cada); a concorrência real "antes da reconciliação" não é reproduzível manualmente e segue coberta apenas por testes automatizados | PASS (com limitação) |
| 8 | Entrega anterior não marca a nova revisão | Revisão nova sem `notificado*` herdado | `C2`: entrega rev. 1 (id 2) descartada após a edição; rev. 2 sem marcação e sem linha de rev. 1; `C6`: rev. 1→2 trocou id 13 por id 15 (rev. 2), sem acúmulo | PASS |
| 9 | Excluir e desfazer | Exclusão cancela; desfazer restaura | `C4`: exclusão (rev. 3) cancelou a notificação id 10 e removeu agendamentos; desfazer (rev. 4) restaurou o lembrete (`excluido_em` nulo). **Observação:** `notificado_proximo_em` foi preservado e a notificação cancelada **não** foi republicada (bandeja 0), coerente com "demais dados intactos" da spec; sem duplicata. Uma primeira tentativa em `C3` não pôde desfazer (o snackbar expirou durante a latência do ADB), então `C3` permanece excluído | PASS (com observação) |
| 10 | Concluir | Sem notificação obsoleta | `C2` com notificação id 11 ativa foi concluído (rev. 4): notificação cancelada, agendamentos removidos, bandeja sem o lembrete | PASS |
| 11 | Reboot com sessão ativa | Alarme rearmado e publicação sem abrir o app | `adb reboot` (uptime 1 min confirmado); o `LembreteBootReceiver` iniciou o processo e o alarme de `C5` (19:40) foi rearmado; publicação do `C5` (id 14) às 19:49:31 (fim da janela de 9m31s do alarme inexato) com o app fechado e offline; entregas anteriores (ids 1, 12, 13) **não** foram republicadas | PASS |
| 12 | Reboot após logout | Notificações antigas não publicadas | Não há login/logout nesta build (OIDC desabilitado) e não há credenciais de staging; logout só existe em `AreaAutenticada`. Não simulado | **NÃO EXECUTADO** |
| 13 | Offline | Funciona sem rede | Modo avião ativo (0 redes conectadas): `C5` e `C6` criados, `C6` publicou `próximo` (id 13) e o alarme de `C5` disparou após o reboot, tudo offline | PASS |
| 14 | Ausência de duplicatas | Uma notificação por (lembrete, estágio, revisão) | Em todas as inspeções os ids na bandeja eram únicos; nenhuma republicação após o reboot ou as edições; nenhuma intenção pendente nem registro retido/esgotado ao final | PASS |
| 15 | Preservação dos registros anteriores do pacote debug | Dados anteriores intactos | As 4 emissões e as chaves anteriores foram preservadas (4/4 iguais); geração 27→28; não havia banco SQLite anterior; versão 1.4.0 mantida | PASS (escopo restrito às preferências, único dado anterior) |

Totais: 14 PASS (2 com ressalva), 0 FAIL, 1 NÃO EXECUTADO.

### Cenários de falha (reproduzíveis sem alterar a implementação)
| Tentativa | Procedimento | Observado | Resultado |
| --- | --- | --- | --- |
| F1 | `kill -9` do processo ~300 ms após salvar edição do `C6` | Edição já concluída: rev. 2, publicação id 15 consistente, sem intenção pendente | PASS |
| F2, F3 | `kill -9` imediatamente após o toque em salvar (alvos 10.270 e 10.280) | Processo morto antes do commit: edição não aplicada, estado anterior íntegro (rev. 2, 10.260, entrega rev. 2 mantida, bandeja inalterada); reabertura sem inconsistência | PASS |
| F4 | Interrupção entre N1→D→N2, entre `notify` e o commit durável e durante a recuperação | Janela de milissegundos, não reproduzível de forma determinística por toque/ADB | **NÃO EXECUTADO** — coberto por `protocolo_revisao_test.dart` e `NotificacoesLembretesRevisaoNativeTest` (testes automatizados, não UAT) |

A injeção de falhas de armazenamento, de `commit()` e de cancelamento não foi executada em emulador; depende exclusivamente das evidências automatizadas existentes.

### Observações
- **Janela do alarme inexato:** a entrega ocorreu ao fim da janela (≈75% da antecedência do agendamento): 3m27s após o horário no `C1` e 9m31s no `C5` (agendado ~12 min antes). É o trade-off aceito (sem `SCHEDULE_EXACT_ALARM`), mas é perceptível para o usuário.
- **Reboot limpa a bandeja:** o Android remove as notificações exibidas no reboot e o app não as republica por já terem entrega confirmada; o aviso não lido desaparece (coerente com a deduplicação por revisão).
- **Desfazer exclusão não republica** a notificação cancelada na exclusão (ver cenário 9); decisão confirmada: marcações preservadas para evitar duplicatas.

### Gradle Wrapper
Sem alterações em `.gitignore` nem no wrapper. A injeção dos arquivos pelo Flutter foi identificada, mas **não equivale à comprovação de um build reproduzível a partir de um checkout limpo**.

### Decisões da pessoa responsável (pós-UAT)
- **Cenário 12 permanece NÃO EXECUTADO na UAT manual.** Não são 15/15 cenários manuais aprovados: são 14 PASS (cenários 7, 9 e 15 com limitações/ressalvas explícitas nas linhas da tabela), 0 FAIL e 1 NÃO EXECUTADO; F4 também permanece NÃO EXECUTADO.
- A cobertura automatizada do boot pós-logout (Kotlin/Robolectric e testes Dart correspondentes) é **aceita condicionada à reprodução independente pelo Codex** e será submetida à auditoria independente. Não é necessária build com OIDC de staging nesta etapa.
- **Atrasos dos alarmes inexatos** (3m27s e 9m31s observados) são **aceitos como risco residual documentado** (sem `SCHEDULE_EXACT_ALARM`).
- **Entregas confirmadas não devem ser republicadas** apenas porque o Android limpou a bandeja após o reinício (comportamento observado no cenário 11 é o esperado).
- **Ao desfazer a exclusão, as marcações `notificado*` anteriores são preservadas**, evitando duplicatas (comportamento observado no cenário 9 é o esperado; deixa de ser pendência de produto).
- **Pré-requisito de publicação:** a validação de logout em ambiente autenticado real (OIDC habilitado) deve ser realizada **antes de qualquer publicação futura com autenticação habilitada**.
- Tarefa 11.12 **aguarda a confirmação da auditoria independente**.

### Parecer
**BLOCKED (pendência única, sem falhas; aceita condicionalmente conforme decisões acima, aguardando auditoria):** nenhum cenário falhou, mas o cenário obrigatório 12 não pôde ser executado por limitação do ambiente. Para concluí-lo é preciso uma build debug com OIDC de staging e credenciais de teste, ou aceitar explicitamente a cobertura automatizada do boot pós-logout. Nenhum código foi alterado; sem commit, push, merge, rebase ou arquivamento.


## Rodada 9 — Parecer BLOCKED da nova auditoria independente: desvio do protocolo, CAS total e inconsistência editorial

Autorização: corrigir exclusivamente os dois novos achados e a inconsistência editorial, no worktree `fix/mobile-lembretes-finalizacao`, preservando as correções anteriores. Nada commitado; sem push/merge/rebase/arquivamento; sem GSD; Samsung, emulador, `main`, financeiro, outros worktrees e Gradle Wrapper não foram tocados. **Tarefa 11.12 permanece aberta (auditoria final bloqueada); o cenário 12 da UAT manual permanece NÃO EXECUTADO.**

### Achados e correções
| Achado | Falha | Correção |
|---|---|---|
| 1 | `_mutarComProtocolo` executava `drift(...)` direto quando o coordenador devolvia `null` (escopo, ativação nativa, invalidação), contornando N1 → D → N2 | Removido o fallback. `null` do coordenador ⇒ `FalhaProtocoloLembrete(sessaoIndisponivel)` sem tocar no Drift; N1 falho ⇒ `FalhaProtocoloLembrete(transicaoNaoFechada)`; sessão invalidada durante N1 aborta antes de D e não reautoriza; N2/rollback só rodam com a sessão ainda válida. Plataforma sem camada nativa (não Android) ativa a sessão como no-op e não cai nesse caminho, portanto `null` é sempre falha de autorização. UI: `mensagemFalhaLembrete` (avisos "nada foi alterado" / "alterado por outra operação"; recarrega a lista em conflito). |
| 2 | Só `salvar` tinha CAS; `concluir`, `excluir` e `desfazerExclusao` gravavam `WHERE id` sem revisão/estado/escopo | `revisaoEsperada` propagada pelo serviço (lida na vigência) e validada na leitura **e** no UPDATE (revisão + estado esperado + escopo); 0 linhas ⇒ `ConflitoRevisaoLembrete`. Conclusão recorrente cria o sucessor após o UPDATE condicional (só o vencedor do CAS o cria). Após N1 ok + CAS falho a autorização volta à revisão REAL do Drift (ou revoga); se isso falhar, a transição fica pendente (fail-closed) e a reconciliação converge. `desfazerExclusao`: checagem de duplicidade do sucessor passou a filtrar o escopo. |
| 3 (editorial) | `design.md:128` dizia "Nota arquitetural pendente" | Agora "Nota arquitetural (decisão aprovada)", referenciando a Alternativa B aprovada; sem pendência arquitetural. |

### Inventário dos caminhos de escrita (tabelas `lembretes` e `notificacoes_lembretes`)
| # | Ponto de escrita | Classe | Sujeito ao protocolo? | Como não contorna |
|---|---|---|---|---|
| 1 | `LembretesLocais.salvar` (update, `id != null`) | Alteração de critérios / descritiva | Sim | Único chamador de produção: `ServicoNotificacoesLembretes.salvarLembrete` → `_mutarComProtocolo` (N1 só se `criteriosMudam`; CAS sempre) |
| 2 | `LembretesLocais.salvar` (insert, `id == null`) | Criação de vigência nova | Não há autorização anterior a fechar | Id novo; a autorização é concedida em `agendarParaLembrete`/`_garantirAutorizacao` pela revisão do Drift |
| 3 | `LembretesLocais.concluir` (+ sucessor recorrente, inserido na mesma transação) | Alteração de vigência / recorrência | Sim | `concluirLembrete` → `_mutarComProtocolo`; CAS no UPDATE; sucessor só após CAS bem-sucedido |
| 4 | `LembretesLocais.excluir` | Alteração de vigência | Sim | `excluirLembrete` → protocolo; CAS |
| 5 | `LembretesLocais.desfazerExclusao` | Alteração de vigência (reativação) | Sim | `desfazerExclusaoLembrete` → protocolo; CAS |
| 6 | `LembretesLocais.vincularManutencaoConclusao` | Exclusivamente descritiva (`manutencaoConclusaoId`) | Não altera vigência/revisão | Sem chamadores em `lib/`; update agora também restrito a não excluído + escopo |
| 7 | `LembretesLocais.marcarNotificado` | Marcação técnica de entrega | Não (CAS próprio) | UPDATE condicional por revisão + ativo + escopo; retorna `false` sem gravar se algo mudou |
| 8 | `veiculo_repositorio_local` `customUpdate` (issuer/subject NULL → conta) | Migração/adoção de dados legados | Não altera critérios, revisão, conclusão nem exclusão | Operação de escopo, fora do protocolo por natureza |
| 9 | `backup_local` restauração (`gravarEm`) | Migração/restauração | Não passa por N1/N2, por desenho aprovado (rodada 7) | Revisão sobe quando a vigência muda; `registrarRestauracaoPendenteNotificacoes` + `reconstruirAposRestauracao`/`sincronizarAutorizacoes` tratam o Drift como verdade e ressincronizam o nativo |
| 10 | `banco_local` migrações (`createTable`, índices, `revisao_criterios`) | Migração de schema | Não | Somente estrutura; testada na migração real 6 → 7 |
| 11 | `notificacoes_lembretes`: alocação/atualização/remoção de ids e `entregueEm` (serviço, dentro de `executar`) | Marcação técnica de entrega / alocação de identificadores | Não toca critérios nem vigência | Executam na fila do coordenador com `aindaValido`; nunca alteram a revisão |
| 12 | `notificacoes_lembretes`: remoção de linhas no logout e na reconstrução (`_invalidarECancelarEscopo`, `_limparAlocacoesParaReconstrucao`, `_recuperarLimpezasPendentes`) | Manutenção/recuperação | Não | Só após cancelamento confirmado; falha parcial preserva as linhas |

Prova automatizada de que nenhum caminho sujeito ao protocolo o contorna: o teste estático "auditoria estática dos caminhos de escrita" varre `lib/` e exige que `concluir/excluir/desfazerExclusao/salvar` de `LembretesLocais` só sejam chamados por `notificacoes_lembretes.dart`, que toda chamada propague `revisaoEsperada: revisaoEsperada` e que `return drift(` (fallback) não exista.

### Testes de regressão (novos: `protocolo_falhas_cas_test.dart` — 35; `lembretes_falhas_ui_test.dart` — 5)
- Para cada operação (editar critérios, concluir, excluir, desfazer): falha de resolução do escopo (banco que lança), falha de ativação nativa, geração nativa inválida, invalidação concorrente da sessão durante N1 ⇒ falha explícita, Drift idêntico (revisão, critérios, conclusão, exclusão, `notificado*`), nenhuma chamada de N1/`autorizarRevisao` indevida, nada publicado/agendado. Troca de conta antes da operação; plataforma sem camada nativa continua operando.
- Revisão divergente (concorrência injetada logo após N1) em edição, conclusão (sem sucessor), exclusão e desfazer ⇒ `ConflitoRevisaoLembrete`, alteração concorrente preservada, autorização nativa = revisão real; conclusão concorrente não duplica sucessor; N1 ok + CAS falho + autorização falha ⇒ fail-closed sem publicação (mesmo com leitura de odômetro) e recuperação por `reconciliarTodas`.
- Camada de dados: revisão antiga/esperada correta; escrita concorrente **entre a leitura e o UPDATE** (hook `entreLeituraEGravacao`, `@visibleForTesting`) é recusada em `concluir`, `excluir`, `desfazerExclusao` e `salvar`.
- Interface: excluir/concluir/desfazer/cadastro com falha de protocolo mostram o aviso e preservam os dados; conflito de revisão avisa e recarrega.

### Evidências de mutação (reproduzíveis)
Script: `evidencias-rodada9/mutacoes.py` (executar a partir de `src/mobile`); patches exatos em `evidencias-rodada9/patches/*.patch`; saída em `evidencias-rodada9/resultado-mutacoes.txt`. Cada mutação compila (`flutter analyze` sem erro), roda `protocolo_falhas_cas_test`, `lembretes_falhas_ui_test` e `protocolo_revisao_test` e é detectada por **falha de teste**; o original é restaurado em `finally` e a identidade byte a byte foi verificada (não resta mutação no código).
| Mutação | Alteração | Testes que falham |
|---|---|---|
| M1 | Reintroduz o fallback direto ao Drift quando o coordenador devolve `null` | 15 |
| M2a | Remove a condição de revisão dos UPDATEs (concluir/excluir/desfazer/salvar) | 4 |
| M2b | Remove a verificação da revisão esperada na leitura | 9 |
| M2c | O serviço não propaga a revisão esperada (`drift(null)`) | 7 |
| M3a | Ignora a falha de N1 | 5 |
| M3b | Ignora a invalidação da sessão após N1 | 4 |
| M3c | Ignora a falha de autorização do coordenador (retorna sucesso silencioso) | 14 |
| M4a | CAS malsucedido (0 linhas) tratado como sucesso na camada de dados | 4 |
| M4b | O protocolo engole `ConflitoRevisaoLembrete` e devolve sucesso | 7 |

### Cobertura automatizada do reboot após logout
O boot após logout é coberto por `NotificacoesLembretesNativeTest.bootComSessaoAtivaPreservaEReagendaEBootAposLogoutBloqueia` (Kotlin/Robolectric: boot com sessão ativa reagenda; após logout bloqueia) e pelo fake Dart (`simularBoot`), além do UAT automatizado anterior (`preparar_logout` → reboot → `verificar_pos_reboot`: `autorizado == false`, 0 alarmes). Conforme informado pela pessoa responsável, a auditoria independente do Codex reproduziu essa cobertura. Isso **não** altera a classificação do cenário 12 (NÃO EXECUTADO na UAT manual).

### Validações (todas nesta rodada)
- `flutter analyze`: 0 issues. `flutter test` completo: **429/429** (389 + 40 novos).
- Kotlin/Robolectric `:app:testDebugUnitTest --rerun-tasks`: **35/35** (11 + 24), sem alteração de código nativo.
- Migração real 6 → 7, backup e restauração: cobertos em `migracao_test` e `backup_lembretes_test`, incluídos no `flutter test` completo (passam).
- `openspec validate mobile-lembretes-e-vencimentos --strict`: válido.
- `:app:assembleDebug :app:assemblePessoal`: BUILD SUCCESSFUL. Permissões do APK pessoal: somente `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED` e a permissão de receiver dinâmico próprio; sem `INTERNET`/`SCHEDULE_EXACT_ALARM`; `LembreteAlarmeReceiver` e `LembreteBootReceiver` com `exported=false` (o único receiver exportado é o `ProfileInstallReceiver` do AndroidX).
- `git diff --check`: sem erros de espaço (apenas avisos LF/CRLF).

## Rodada 10 — Bloqueio persistente de restauração (parecer BLOCKED: janela de publicação obsoleta durante a restauração)

Parecer da auditoria: BLOCKED exclusivamente pela janela entre o commit da restauração no Drift e a revogação das autorizações nativas anteriores. As correções das rodadas anteriores foram preservadas (429 testes Flutter e 35 Kotlin continuam passando; os 429 originais não foram enfraquecidos). Desenho em `design.md` (seção 9); requisito em `specs/lembretes/spec.md`.

### Alteração em teste existente (declarada)
`notificacoes_lembretes_test.dart` › "reconstrução de identificadores após restauração recupera automaticamente após falha inicial": passou a gravar o marcador (`registrarRestauracaoPendenteNotificacoes`) antes de `reconstruirAposRestauracao()`, porque o callback deixou de incrementar `geracao_restauracao` por conta própria (esse incremento fora da transação quebraria a identificação da operação pelo contador). A semântica verificada (falha de agendamento mantém a pendência; a próxima reconciliação recupera) é a mesma.

### Matriz de falhas (ponto → comportamento → prova)
| Ponto | Comportamento esperado | Prova |
|---|---|---|
| Antes do bloqueio | nada alterado; fluxo atual | caminho completo |
| Durante a persistência (R1) | `commit()` falso ⇒ restauração aborta antes do Drift; flag de divergência retém tudo; ressincronização libera | Dart "falha de persistência do bloqueio…"; Kotlin `falhaDeCommitDoBloqueio…` |
| Bloqueado, antes do Drift | alarme retido (não publica/cancela/consome); morte/reboot ⇒ Drift == g ⇒ cancela e rearma | Dart "morte ANTES do commit"; Kotlin `alarmeAntigoDuranteOBloqueio…`, `bloqueioSobreviveAMorteDoProcessoEAoBoot` |
| Durante a transação Drift | SQLite atômico; exceção ⇒ cancelamento; CAS divergente ⇒ `RestauracaoInconsistente` sem alterar dados | Dart "restauração cancelada/falha do Drift…", "escritor externo…", "compare-and-set…" |
| Após o commit, antes de R2 | receiver retém; morte ⇒ Drift == g+1 ⇒ confirma e conclui | Dart "alarme antigo entre o commit…", "morte DEPOIS do commit…"; Kotlin `alarmeAposCommitDoDriftMasAntesDeR2NaoPublica` |
| Durante R2 | commit único (fase + revogação das autorizações) | Kotlin `…R2…`, mutação K3/K15 |
| Durante a reconstrução | falha ⇒ permanece `CONFIRMADA` (fail-closed); recuperação retoma | Dart "falha de reagendamento mantém CONFIRMADA…" |
| Durante a liberação / após falha | fica bloqueado; morte volta a `CONFIRMADA`; ressincronização ou recuperação concluem | Dart "falha de liberação…", "divergência memória/disco…"; Kotlin `falhaDeCommitDaLiberacao…`, `ressincronizarPersiste…` |
| Falha ao finalizar | publicação já ocorreu uma vez; recuperação só finaliza (sem duplicar) | Dart "falha ao finalizar…" |
| Logout concorrente (antes/depois do commit) | referência preservada; callbacks antigos ⇒ `sessaoInvalida`; novo login (mesmo escopo) conclui; outro escopo não herda | Dart (3 testes de logout), Kotlin `logoutPreserva…`, `outroEscopoNaoHerda…` |
| Alarme antigo / intenções pendentes | retido; `resolverIntencao` preserva a intenção; `exibirAgora` ⇒ `restauracaoPendente` | Kotlin `exibirAgoraEhBloqueado…`; Dart "resolverIntencao e iniciarTransicao…" |
| Contador inesperado / segunda restauração | permanece bloqueado, sem publicar nem cancelar; segunda é recusada | Dart "contador inesperado…", "restaurações concorrentes…" |
| Lembretes vencidos (data e odômetro) | preparação não grava `notificado*`; odômetro publicado 1 vez após a liberação; geração só avança depois | Dart "lembretes de data e odômetro já vencidos…" |

### Resultados
- `flutter analyze`: 0 issues. `flutter test`: **450/450** (429 + 21 novos em `protocolo_restauracao_test.dart`).
- Kotlin/Robolectric `:app:testDebugUnitTest --rerun-tasks`: **48/48** (35 + 13 em `NotificacoesLembretesRestauracaoNativeTest`).
- `openspec validate mobile-lembretes-e-vencimentos --strict`: válido. `:app:assembleDebug :app:assemblePessoal`: BUILD SUCCESSFUL. APK pessoal: permissões `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED` e a permissão de receiver dinâmico próprio; sem `INTERNET`/`SCHEDULE_EXACT_ALARM`; receivers com `exported=false`. `git diff --check`: apenas avisos LF/CRLF.
- Sem alteração de schema, de backup formato 4, do Gradle Wrapper, da `main`, do financeiro ou de outros worktrees. Sem Samsung/emulador (UAT em dispositivo não executado nesta rodada).

### Mutações reproduzíveis (25; todas detectadas por falha de teste, não por compilação)
Script: `evidencias-rodada10/mutacoes.py` (a partir de `src/mobile`: `python ../../openspec/changes/mobile-lembretes-e-vencimentos/evidencias-rodada10/mutacoes.py`). Melhorias pedidas pelo Codex: logs reais de análise/compilação e testes por mutação (`logs/`), linha de base obrigatória, erro de compilação nunca conta como detecção, SHA-256 de **todos** os arquivos do catálogo antes/depois de cada mutação e ao final (`integridade.txt`), patches validados com `git apply --check` e `git apply --check -R` (`patches/`).

| Mutação | Alteração | Testes que falham |
|---|---|---|
| M10-D1 | dart | Ignora a falha de persistência do bloqueio (R1) e segue para o Drift | 1 |
| M10-D2 | dart | Recuperação nunca cancela uma restauração não confirmada (Drift == g) | 3 |
| M10-D3 | dart | Confirma com contador inesperado (remove a exatidão de g + 1) | 1 |
| M10-D4 | dart | A preparação avança geracao_reconciliada artificialmente | 1 |
| M10-D5 | dart | Libera o bloqueio mesmo quando a preparação falhou | 1 |
| M10-D6 | dart | Remove a recuperação da restauração pendente da reconciliação | 9 |
| M10-D7 | dart | Ignora estado incerto (divergência memória/disco) do registro nativo | 1 |
| M10-D8 | dart | A preparação passa a publicar lembretes por odômetro | 8 |
| M10-D9 | dart | Compare-and-set do contador sempre bem-sucedido | 2 |
| M10-D10 | dart | A transação de restauração deixa de validar a geração esperada | 1 |
| M10-K1 | kotlin | Remove a verificação do bloqueio no receiver (processarAlarmeRecebido) | 7 |
| M10-K2 | kotlin | Remove o bloqueio de podeEntregar (defesa em profundidade) | 1 |
| M10-K3 | kotlin | R2 (confirmar) deixa de revogar as autorizações anteriores | 1 |
| M10-K4 | kotlin | O logout (invalidarSessao) apaga a referência durável da restauração | 2 |
| M10-K5 | kotlin | Aceita token ausente/inválido nas operações de restauração | 1 |
| M10-K6 | kotlin | Aceita callbacks de sessão anterior (sem validar escopo/geração) | 3 |
| M10-K7 | kotlin | Permite liberar a partir de PREPARADA (pula R2) | 1 |
| M10-K8 | kotlin | Cancelar a restauração deixa de rearmar os alarmes retidos (supressão) | 1 |
| M10-K9 | kotlin | Rearme na sincronização deixa de ser adiado sob bloqueio (ciclo de retenção) | 1 |
| M10-K10 | kotlin | O boot rearma alarmes retidos sob restauração pendente | 1 |
| M10-K11 | kotlin | resolverIntencao deixa de respeitar o bloqueio | 1 |
| M10-K12 | kotlin | Falha de commit do registro deixa de sinalizar divergência memória/disco | 2 |
| M10-K13 | kotlin | iniciarTransicao (edição) deixa de respeitar o bloqueio | 1 |
| M10-K14 | kotlin | exibirAgora deixa de recusar publicação sob restauração pendente | 1 |
| M10-K15 | kotlin | R2 libera a publicação em vez de manter o bloqueio (fase PUBLICANDO) | 5 |

### Riscos residuais (sem garantia absoluta)
- **Atraso, não perda — mas sem prazo.** Enquanto houver restauração pendente sem condições seguras de recuperação, as notificações ficam retidas. A retomada depende de o aplicativo ser aberto e de a reconciliação posterior concluir; não há TTL nativo e não se promete atraso de poucos segundos. Se o aplicativo nunca for reaberto após uma interrupção, os alarmes permanecem retidos.
- **Estado irrecuperável pelo próprio protocolo:** registro ilegível ou contador do Drift fora de `g`/`g+1` mantêm o bloqueio (fail-closed) até intervenção. *(Rodada 11: limpar os dados do aplicativo NÃO é aceito como recuperação; ver Rodada 11.)*
- **Escritor externo no contador** (fora dos invariantes documentados) seria lido como "confirmada"; o efeito é reconstruir a partir do Drift, sem reativar dados obsoletos.
- Lembretes **por data** já vencidos antes da restauração continuam sem notificação retroativa (decisão registrada na Rodada 11); por odômetro são publicados uma vez. Avisos de vigência **preservada** que vencem durante o bloqueio passam a ser publicados (Rodada 11).
- Falha total de persistência na revogação do **logout** continua sob a Alternativa B (inalterada); a restauração, ao contrário, aborta antes do Drift se o bloqueio não persistir.
- A garantia de `commit()` depende do Android (`SharedPreferences`); o aparelho pode perder dados após um `commit()` bem-sucedido (limite da plataforma).

## Rodada 11 — Encerramento do ciclo: registro nativo malformado, avisos por data e metadados irrecuperáveis

Escopo autorizado e restrito; sem nova camada, mecanismo de persistência ou alteração de schema. Sem commit/push/merge/instalação no Samsung.

| # | Achado | Correção | Prova |
|---|---|---|---|
| 1 | Entrada de `restauracoes_json` não-objeto (nula/texto/lista) era lida como "sem restauração" (fail-open); token vazio/ausente ou `g` inválido com `fase = PUBLICANDO` liberava a publicação | `entradaValida` estrita (token texto não vazio, fase conhecida, `g` inteiro >= 0); inválida ⇒ bloqueado, `estadoIncerto`, registro preservado; JSON ilegível ⇒ bloqueia tudo; outro escopo não é afetado | Kotlin: `entradaMalformadaDoEscopoFalhaFechadoEmTodasAsOperacoes` (17 formas), `tokenInvalidoOuVazio...`, `jsonIlegivel...`, `entradaMalformadaDeOutroEscopo...`, `registroValidoPublicando...` |
| 2 | Aviso por data de vigência **preservada** que vencia durante o bloqueio era perdido (a limpeza cancelava o alarme retido e a reconciliação só agenda futuros) | A limpeza mantém linha e alarme das vigências preservadas já vencidas e não entregues; substituídas/novas inalteradas; mesmo `agora` na limpeza e no agendamento | Dart: `vigência PRESERVADA que vence durante o bloqueio é publicada...` (mutação que remove a preservação é detectada) |
| 3 | Data já vencida antes da restauração (importada/substituída) | **Decisão:** sem notificação retroativa automática; documentada em `design.md` §10 e na spec | Dart: `vigência SUBSTITUÍDA...` e `lembrete NOVO...` (nenhuma exibição, `notificado*` nulo) |
| 4 | Contador inesperado em `PUBLICANDO` | **Não alcançável por operações normais e suportadas** (só a transação de restauração o incrementa, +1 com CAS; registro existente impede outra restauração). Risco residual documentado; publicação liberada, registro preservado, nova restauração recusada, diagnóstico `contadorInesperado` | Dart: `não bloqueia avisos, preserva o registro, recusa nova restauração e diagnostica...` |
| 5 | Corrupção irrecuperável dos metadados técnicos | Comportamento seguro mantido; diagnóstico (`diagnostico` nativo + `FalhaProtocoloRestauracao.diagnostico`); limitação e não-aceitação de limpar dados documentadas | Kotlin/Dart acima |

### Riscos residuais (Rodada 11)
- Corrupção real do registro técnico mantém o escopo bloqueado (avisos retidos, restauração recusada) até intervenção assistida a partir do diagnóstico; não há reparo automático nem TTL. Dados do Drift nunca são tocados.
- Contador fora de `g`/`g+1` por escritor externo: risco residual aceito (ver acima).
- Aviso por data vencido entre o último ciclo de reconciliação e o início do bloqueio **sem** linha/alarme preservados (instalação sem agendamento prévio) não é recuperado retroativamente (decisão do item 3).
- Limites de plataforma anteriores (atraso por Doze, `commit()` do Android, Alternativa B) inalterados.

### Validação (Rodada 11, 2026-12-22)
`flutter analyze`: 0 issues · `flutter test`: 455 aprovados (450 + 5 novos) · Kotlin/Robolectric `--rerun-tasks`: 53 aprovados, 0 falhas (48 + 5 novos) · `openspec validate --strict`: válido · `assembleDebug` e `assemblePessoal`: OK · mutação manual (desativar a preservação de vigência) detectada pelo teste de aviso preservado. UAT em dispositivo/emulador **não** executado nesta rodada.

## Rodada 12 — Parecer PASS da auditoria independente e UAT complementar de restauração (2026-12-22)

Sem alteração de código, sem commit/push/merge/rebase/arquivamento, sem GSD.

### Auditoria independente
O Codex concluiu a auditoria da Rodada 11 com parecer **PASS**, sem achados bloqueantes nos fluxos avaliados (informado pela pessoa responsável). O cenário 12 (reboot após logout) teve a cobertura automatizada aceita e reproduzida independentemente; **permanece NÃO EXECUTADO manualmente** e não houve build OIDC nem pedido de credenciais.

### Ambiente e segurança operacional
- Somente `emulator-5554` (AVD `Pixel8`, confirmado por `ro.boot.qemu.avd_name`), todos os comandos com `adb -s`; somente `com.meusveiculos.meus_veiculos.debug`. Samsung e pacote base não tocados; sem desinstalação, sem `pm clear`.
- APK debug gerado do worktree (código da Rodada 11) e instalado com `adb install -r` (1.4.0+6, atualização preservando dados).
- Backup não destrutivo antes dos testes: cópias do banco e das preferências nativas (fora do repositório) e backup do próprio app (`uat-r11-pre.json`, 1 veículo, 6 lembretes) salvo em Downloads do emulador. Dados fictícios (`UAT-*`).
- Modo avião usado apenas no cenário offline e restaurado a 0. Relógio do emulador em GMT. Evidência por `uiautomator`, capturas, leitura somente de banco/preferências via `run-as`, `dumpsys notification/alarm`.

### Resultado por cenário
| # | Cenário | Observado | Resultado |
|---|---|---|---|
| U1 | Restauração (sem substituir) com lembrete local com alarme pendente fora do arquivo (`UAT-R-pendente`, 21:55) | Lembrete preservado, revisão 1, alarme único mantido (mesma identidade, rearmado uma vez), demais lembretes e revisões intactos, registro `restauracoes_json` vazio ao final, bandeja vazia | PASS |
| U2 | Restauração com substituição de vigência (R-pendente 21:55→22:20) + lembrete novo (`UAT-R-novo`, 22:08) | R-pendente revisão 1→2, alarme antigo removido e novo agendado 22:20; R-novo revisão 1 com um alarme (22:08); sem duplicata | PASS |
| U3 | Ausência de alarme obsoleto | Passado o horário antigo (21:55) até 22:06 nada foi publicado para R-pendente | PASS |
| U4 | Alarme legítimo preservado/novo após restauração | R-novo publicado uma vez (id 22, ~22:08–22:16); após reboot, R-pendente (22:20) publicado uma vez com o app fechado (id 21) | PASS |
| U5 | Reinício do emulador com lembretes ativos | `adb reboot` (uptime 1 min): alarmes rearmados; entregas anteriores (ids 22 e 23) **não** republicadas | PASS |
| U6 | Editar (antecedência de odômetro), concluir, excluir e desfazer | Edição: revisão 1→2 e publicação única; excluir (rev. 2) e desfazer (rev. 3) preservaram `notificado*` e não duplicaram; concluir registrou revisão 2 sem notificação | PASS |
| U7 | Offline | Em modo avião (0 redes): restauração sem substituir concluída; lembretes locais (rev. de C1, C5, C6) preservados, sem duplicatas, bloqueio nativo liberado | PASS |
| U8 | Preservação dos dados | `PRAGMA integrity_check` = ok; veículo e leituras intactos; 6 lembretes anteriores presentes | PASS |
| U9 | Interrupção/reabertura | Reboot (U5) com recuperação sem intervenção; janelas de falha não determinísticas **não** foram reproduzidas (cobertura automatizada auditada, conforme instrução) | PASS / janelas NÃO EXECUTADAS |

Totais: 9 itens, 0 FAIL, 1 ressalva (achado F1 abaixo); cenário 12 e janelas de falha não determinísticas NÃO EXECUTADOS manualmente (aceitos).

### Achado F1 (observação, sem impacto de usuário observado; correção NÃO iniciada)
**Fato:** restaurar com **substituir** um backup cujos lembretes têm a **mesma vigência** do aparelho **reinicia a revisão para 1**. Evidência: após U1 as revisões eram C2=4, C3=8, C4=4, C6=2 (iguais ao estado anterior); após o restore com substituir de `uat-r11-subst.json` ficaram todas em 1 (e `autorizacoes_lembrete_json` nativo também em rev 1). Reproduzido de forma isolada: backup `uat-r11-mid.json` do estado atual (C6 rev 2, R-pendente rev 2) restaurado com substituir → C6 e R-pendente voltaram a rev 1. O mesmo ocorreu em ambas as restaurações com substituir; **sem substituir** as revisões foram preservadas.
**Divergência:** a spec (formato 4: "lembrete local já existente SHALL manter sua revisão (incremento apenas se a vigência mudar em `substituir`)") e o comentário em `backup_local.dart` (~linha 1585, `Value.absent()` quando a vigência não muda) indicam preservação. Hipótese (não confirmada): `update(...).replace(dados)` regrava a coluna ausente com o valor padrão. Os testes existentes usam lembretes em revisão 1, por isso não detectam a regressão.
**Impacto observado:** nenhum. Após o reset, editar o C6 (rev 2 novamente) publicou a notificação normalmente (id 23), sem supressão por reutilização de revisão; marcações `notificado*` foram preservadas e não houve republicação. **Risco:** perda de monotonicidade da revisão em lembretes já editados; teórico para colisões de identidade (lembrete, estágio, revisão).
**Decisão pendente da pessoa responsável:** corrigir (e acrescentar teste com revisão > 1) ou aceitar como risco residual documentado.

### Observação (sem divergência de spec)
Restaurar cancela notificações já exibidas de lembretes cuja vigência foi tocada pela substituição, e não as republica por já terem entrega marcada (coerente com a decisão de não republicar entregas confirmadas).

### Estado das tarefas abertas (6)
| Tarefa | Decisão | Base |
|---|---|---|
| 11.12 | Encerrada | UAT Rodada 8 + UAT desta rodada; cenário 12 NÃO EXECUTADO aceito (cobertura automatizada reproduzida na auditoria) |
| 11.13 | Encerrada | Parecer BLOCKED da auditoria na Rodada 9, superado pelo PASS final |
| 12.7 | Encerrada | Parecer BLOCKED da auditoria na Rodada 10, superado pelo PASS final |
| 13.7 | Encerrada | PASS da auditoria da Rodada 11 |
| 9.6 | **Pendente** | Só há registro agregado do parecer BLOCKED pré-Rodada 7; não há parecer individual comprovando a revisão incremental |
| 10.6 | **Pendente** | Idem: sem parecer individual da "revisão final" desta seção |

### Parecer de prontidão
Módulo de lembretes **pronto para consolidação dos commits** da Rodada 11 do ponto de vista de UAT e auditoria (0 FAIL; PASS independente), **condicionado a**: (a) decisão sobre o achado F1; (b) confirmação das tarefas 9.6 e 10.6 (ou anexar os pareceres) antes do arquivamento; (c) validação de logout com OIDC real antes de publicar com autenticação habilitada. Merge, push, rebase, arquivamento e instalação no Samsung seguem não autorizados.

## Rodada 13 — Correção do achado F1 e encerramento das tarefas 9.6/10.6 (2026-12-22)

Escopo exclusivo: F1 e tarefas 9.6/10.6. Sem commit/push/merge/arquivamento, sem instalação no Samsung, sem mudança de arquitetura ou de schema.

### F1 — causa e correção
**Causa confirmada:** `BackupLocal` gravava lembrete existente com `update(...).replace(dados)`; no Drift, `replace` regrava coluna ausente com o valor padrão (`revisao_criterios` = 1). A `Value.absent()` usada quando a vigência não mudava, portanto, reiniciava a revisão (hipótese da Rodada 12 confirmada pela documentação de `UpdateStatement.replace`).
**Correção** (`backup_local.dart`, restauração de lembretes): lembrete existente recebe sempre valor explícito — `revisão local` se critérios/vigência inalterados; `revisão local + 1` se houve mudança efetiva (monotônica, nunca reutiliza). Só lembrete novo usa o padrão 1 (nunca existiu no aparelho).

### Testes (novos, `protocolo_restauracao_test.dart`, grupo F1; todos com revisão > 1)
- vigência inalterada, `substituir=true` e `substituir=false`: revisão permanece 3; autorização nativa (`autorizacoes[id]`) = 3, sem pendência; 2 alarmes agendados; sem bloqueio residual;
- `substituir=true` com vigência local alterada (rev. 4): restaura a vigência do arquivo e gera revisão 5 (não reutiliza 3 nem 4); autorização nativa = 5;
- `substituir=false` com vigência local alterada: mantém data e revisão 4; autorização nativa = 4.
Mutação: revertida a correção, o teste `substituir=true` falha (revisão volta a 1); com a correção, passa. (`substituir=false` já passava: não toca o registro.)

### Validação
`flutter analyze`: 0 problemas; `flutter test`: 459 aprovados (455 + 4 novos); Kotlin `:app:testDebugUnitTest`: sucesso (sem alteração nativa); `openspec validate --strict`: válido.

### Tarefas 9.6 e 10.6
Encerradas. As tarefas pediam revisão independente incremental (9.6) e final (10.6) do módulo; os pareceres BLOCKED anteriores foram superados pelo parecer **PASS** do Codex sobre a Rodada 11, que auditou o estado integral e final (protocolo N1→D→N2, CAS, bloqueio persistente de restauração, avisos por data), cobrindo todos os critérios das duas tarefas. Evidências: PASS da Rodada 11 (informado pela pessoa responsável), UAT 11.12 (Rodadas 8 e 12), mutações e suítes das Rodadas 10–11. O PASS não tem registro individual por tarefa; a vinculação acima é inferência documentada.

### Pendências (inalteradas)
Revisão pontual do Codex restrita ao F1; validação de logout com OIDC real antes de publicar com autenticação; commits, merge, push e arquivamento não autorizados.


## Validação física no Samsung e encerramento (2026-12-22)

Aprovada pelo usuário em 2026-12-22. Versão **1.6.0+8** (`pubspec.yaml`, `CHANGELOG.md`), schema 7, backup formato 4; main local em `0d926b0` antes do arquivamento.

- **Integração:** fast-forward da `fix/mobile-lembretes-finalizacao` (merge da main `cdd831f`); `flutter analyze` 0; `flutter test` 532 aprovados; Kotlin `testDebugUnitTest` ok; `openspec validate --all --strict` 22/22; `git diff --check` limpo.
- **APK:** `meusveiculos-1.6.0+8-pessoal.apk`, SHA-256 `05314d9aedf66dc8ef584ca191bded9480c59073961e2dd3cef74e632cd99092`; versionCode 8; sem `INTERNET`; mesmo certificado do app instalado (`51b1f9…`). Instalado com `adb -s RXCY603D0CB install -r`, sem desinstalar/limpar dados.
- **Preservação de dados:** backup pré (SHA-256 `be27febf…`, duas cópias) e pós (`4c0fdc4d…`) em `D:\Projetos\MeusVeiculos-backups-pessoais\1.6.0+8\`. Veículos 3, combustíveis 7, leituras 102, abastecimentos 48, manutenções 51, postos 7: idênticos (0 divergências); referências quebradas 0; migração 6→7 sem perda.
- **Funcionalidade:** módulo de lembretes abre; lembrete de teste criado, editado, alarme nativo agendado e notificação recebida às 20:28 (janela inexata de ~3 min); teste excluído (exclusão reversível). Funcionamento offline garantido pela ausência de `INTERNET`.
- **Pré-requisito preservado:** a validação de logout em ambiente autenticado real (OIDC) segue obrigatória antes de qualquer publicação com autenticação habilitada (cenário 12 da UAT 11.12 não executado manualmente).
- **Melhoria futura (não bloqueante):** lembrete por data com horário posterior ao atual aparece como "Vencido / vence hoje". A spec define a transição para `vencido` na data-alvo (granularidade de dia), logo é coerente com ela; o rótulo é apenas inconsistente visualmente. Considerar status/rótulo sensível ao horário.
