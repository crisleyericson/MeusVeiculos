# Design — mobile-lembretes-e-vencimentos

## Context

Ver `proposal.md` para motivação e escopo. Estado atual consolidado na `main` (`bfc9849`, versão `1.4.0+6`, `schemaVersion => 6`, `versaoBackup = 3`):

- **Worktree e coordenação (`docs/coordenacao.md`):** desenvolvimento isolado em `D:\Projetos\MeusVeiculos-agy` na branch `feat/mobile-lembretes`. Antigravity é dono único de `lib/funcionalidades/lembretes/`, `banco_local.dart` (schema 7) e `backup_local.dart` (formato 4). `lib/funcionalidades/relatorios/` pertence ao Claude e não é tocado. Emulador exclusivo para UAT/debug: `MV_Antigravity` (`emulator-5556`).
- **Persistência atual:** SQLite via Drift (`BancoLocal`), com mixin `_Registro` (`id`, `issuer`, `subject`, `criadoEm`, `atualizadoEm`, `excluidoEm`). O odômetro atual de cada veículo é derivado das leituras ativas em `LeiturasOdometro`.
- **UI atual:** `InicioPage` exibe cabeçalho com seletor de veículo, busca, chips de filtro (`CategoriaHistorico`) e linha do tempo mensal (`CabecalhoMes`, `LinhaLancamento`). `DetalhesVeiculoPage` exibe resumo do veículo e atalhos para histórico/abastecimento/manutenção/odômetro. `ManutencaoPage` registra serviços e grava leitura vinculada via `ManutencoesLocais`.
- **Android atual:** `android/app/build.gradle.kts` usa Java 17 sem `coreLibraryDesugaring`, e `AndroidManifest.xml` não declara permissões de notificação nem receivers de boot.

## Goals / Non-Goals

**Goals:**
- Entregar gestão completa de lembretes offline-first (CRUD, antecedência, recorrência, conclusão, exclusão com desfazer, notificações locais Android, tela inicial e backup v4).
- Manter cálculo de status, urgência, virada de mês e regras de recorrência em domínio puro Dart, 100% testável sem Flutter, SQLite ou plugin nativo (RNF-08).
- Garantir migração não destrutiva `6 → 7` (e `1 → 7`) e retrocompatibilidade total de backup `v1`, `v2`, `v3` e `v4` com política D-R1.
- Isolar o agendador de notificações por porta/adaptador para testabilidade completa e resiliência a permissão negada ou falhas de runtime.

**Non-Goals:**
- Estimativa de data por média de km/dia (`PrevisorDeVencimento` — decisão L5).
- Push remoto, endpoints da API ou fila de sincronização.
- Alteração de `lib/funcionalidades/relatorios/` ou incremento de versão no `pubspec.yaml` antes da integração.
- Alarme exato no Android (`SCHEDULE_EXACT_ALARM`).

## Decisions

### 1. Estrutura de módulos (separação de responsabilidades)

Novo módulo `src/mobile/lib/funcionalidades/lembretes/`:
- `dominio/lembretes.dart`: entidades imutáveis (`Lembrete`, `DadosLembrete`, `DadosConclusaoLembrete`), enum `StatusLembrete { emDia, proximo, vencido, concluido }`, `CriterioAtingido { data, odometro, ambos }`, `AvaliacaoLembrete`, constantes padrão (`antecedenciaPadraoDias = 7`, `antecedenciaPadraoKm = 200`, `horarioPadraoNotificacaoMinutos = 8 * 60`).
- `dominio/lembretes_regras.dart`: funções puras — `avaliarLembrete`, `ordenarLembretesPrioritarios`, `somarMesesCivil`, `calcularProximoVencimento`, `validarDadosLembrete`.
- `dados/tabelas/lembretes.dart`: definição Drift da tabela `Lembretes` (reutilizando o padrão de colunas de `_Registro`).
- `dados/lembretes_locais.dart`: repositório transacional (`criar`, `editar`, `listarAtivos`, `listarConcluidos`, `buscarPorId`, `concluir`, `excluir`, `desfazerExclusao`) com validação de veículo, escopo `(issuer, subject)` e vínculos de manutenção.
- `dados/notificacoes_lembretes.dart`: porta abstrata `AgendadorNotificacoes`, implementação Android `AgendadorNotificacoesAndroid` (via `flutter_local_notifications` + `timezone`) e coordenador `ServicoNotificacoesLembretes` (reconciliação, agendamento por data, disparo imediato por km, cancelamento e tratamento tolerante a falhas).
- `apresentacao/lembretes_page.dart`: listagem com abas/segmento "Ativos" e "Concluídos", filtro por status, exclusão com "Desfazer" e conclusão.
- `apresentacao/cadastro_lembrete_page.dart`: formulário de criação/edição reutilizando `CampoTexto` (`CapitalizarInicio`), `CampoNumero` e `CategoriaManutencao`.
- `apresentacao/conclusao_lembrete_dialog.dart`: modal/sheet solicitando data e odômetro reais da conclusão (quando recorrente ou para registro histórico) e oferecendo atalho "Registrar manutenção" quando relacionado (L4).
- `apresentacao/card_proximos_lembretes.dart`: componente compacto para a `InicioPage` (até 3 itens prioritários + "Ver todos").

*Alternativa rejeitada:* colocar lembretes dentro de `funcionalidades/veiculos/`. Rejeitada para respeitar a separação de contextos de `docs/modelo-de-dominio.md` e a divisão de propriedade em `docs/coordenacao.md`.

### 2. Modelo de dados — Tabelas `lembretes` e `notificacoes_lembretes` (Schema 7)

Colunas (PT-BR sem acentuação, seguindo `_Registro`):
- `id` (TEXT PK), `issuer` (TEXT NULL), `subject` (TEXT NULL), `criado_em` (DATETIME), `atualizado_em` (DATETIME), `excluido_em` (DATETIME NULL).
- `veiculo_id` (TEXT NOT NULL).
- `titulo` (TEXT NOT NULL), `observacao` (TEXT NULL).
- Critérios de vencimento (ao menos um não nulo):
  - `data_alvo` (DATETIME NULL — armazenada como data civil local `YYYY-MM-DD 00:00:00` normalizada em segundos).
  - `hora_notificacao_minutos` (INT NOT NULL DEFAULT 480 — `08:00`, intervalo `0..1439`).
  - `odometro_alvo_km` (INT NULL — `>= 0`).
- Antecedência (L1 — `NULL` significa antecedência desabilitada para aquele critério):
  - `antecedencia_dias` (INT NULL — padrão `7` no formulário; `>= 1` quando ativa).
  - `antecedencia_km` (INT NULL — padrão `200` no formulário; `>= 1` quando ativa).
- Recorrência opcional (L2 — todos `NULL` quando não recorrente; `>= 1` quando informado):
  - `recorrencia_dias` (INT NULL).
  - `recorrencia_meses` (INT NULL).
  - `recorrencia_km` (INT NULL).
- Vínculo opcional com manutenção (L4):
  - `categoria_manutencao` (TEXT NULL — nome do enum `CategoriaManutencao`).
  - `manutencao_origem_id` (TEXT NULL — manutenção a partir da qual o lembrete foi criado).
  - `manutencao_conclusao_id` (TEXT NULL — manutenção registrada a partir da conclusão).
- Conclusão e rastreabilidade de recorrência:
  - `concluido_em` (DATETIME NULL — data real da conclusão).
  - `odometro_conclusao_km` (INT NULL — odômetro real informado na conclusão).
  - `lembrete_origem_id` (TEXT NULL — aponta para o lembrete concluído que gerou este sucessor).
- Controle anti-duplicidade de notificações por odômetro (L3):
  - `notificado_proximo_em` (DATETIME NULL).
  - `notificado_vencido_em` (DATETIME NULL).

Índices adicionais na migração `schema 7`:
- `CREATE INDEX lembretes_veiculo_idx ON lembretes (veiculo_id, excluido_em, concluido_em)`
- `CREATE UNIQUE INDEX lembretes_origem_unica ON lembretes (lembrete_origem_id) WHERE lembrete_origem_id IS NOT NULL AND excluido_em IS NULL` (garantia em banco contra geração duplicada de sucessor recorrente).

Tabela auxiliar local `notificacoes_lembretes` (Schema 7 — estado estritamente local do dispositivo, **não exportado em backup**):
- `id` (`INTEGER PRIMARY KEY AUTOINCREMENT`): alocação persistente com garantia de unicidade de identificador 31-bit no Android (substituindo derivação exclusiva por hash).
- `escopo_conta` (TEXT NOT NULL — `''` para garagem local ou `issuer\u001fsubject` para conta autenticada).
- `lembrete_id` (TEXT NOT NULL).
- `criterio` (TEXT NOT NULL — `'data'` ou `'odometro'`).
- `estagio` (TEXT NOT NULL — `'proximo'` ou `'vencido'`).
- `agendada_para` (DATETIME NULL), `fuso_horario` (TEXT NULL — identificador IANA real), `offset_minutos` (INT NULL), `titulo` (TEXT NULL), `corpo` (TEXT NULL), `entregue_em` (DATETIME NULL).
- Índices:
  - `CREATE UNIQUE INDEX notificacoes_lembretes_chave_unica ON notificacoes_lembretes (escopo_conta, lembrete_id, criterio, estagio)`
  - `CREATE INDEX notificacoes_lembretes_escopo_idx ON notificacoes_lembretes (escopo_conta)`
- Ao restaurar backup em outro dispositivo, os identificadores locais são reconstruídos do zero durante a reconciliação pós-restauração, evitando qualquer colisão com o estado local do aparelho destino.

*Alternativa rejeitada:* persistir o campo `status` na tabela ou derivar IDs de notificação exclusivamente por hash. Rejeitadas porque o status muda dinamicamente e hashes 31-bit podem colidir entre contas/critérios/lembretes.

### 3. Regras puras de avaliação, urgência e recorrência

- **Comparação por data civil (imune a DST):** usar `diferencaDiasCivis(alvo, hoje)` calculada via `DateTime.utc(ano, mes, dia).difference(...).inDays`, sem depender de duração de 24 horas entre meias-noites locais (imune a dias de 23h ou 25h em transições de horário de verão):
  - `diasRestantes = diferencaDiasCivis(dataAlvo, hoje)`.
  - Se `diasRestantes <= 0` → critério de data **vencido**.
  - Senão, se `antecedenciaDias != null && diasRestantes <= antecedenciaDias` → critério de data **próximo**.
  - Senão → **em dia**.
- **Comparação por odômetro:** dado `odometroAtualKm` do veículo (se disponível):
  - `kmRestantes = odometroAlvoKm - odometroAtualKm`.
  - Se `kmRestantes <= 0` → critério de odômetro **vencido**.
  - Senão, se `antecedenciaKm != null && kmRestantes <= antecedenciaKm` → critério de odômetro **próximo**.
  - Senão → **em dia**.
- **Combinação (L1, RN-05):** se `concluidoEm != null` → `StatusLembrete.concluido`. Caso contrário, vence a maior severidade entre os critérios presentes (`vencido > proximo > emDia`).
- **Ordenação na tela inicial (L6):**
  1. Grupo de status: `vencido` (0) → `proximo` (1) → `emDia` (2).
  2. Dentro do grupo: menor margem restante primeiro (priorizando a menor proporção/distância relativa ou menor `diasRestantes` quando há data e menor `kmRestantes` quando só km, com desempate determinístico por `dataAlvo`, `odometroAlvoKm`, `criadoEm` e `id`).
- **Recorrência e virada de mês (L2):**
  - `somarMesesCivil(DateTime base, int meses)`: calcula `(anoDestino, mesDestino)` e faz clamp do dia em `min(base.day, ultimoDiaDoMes(anoDestino, mesDestino))` (ex.: `31/01/2027 + 1 mês → 28/02/2027`; `31/01/2028 + 1 mês → 29/02/2028`).
  - Se o lembrete tiver `recorrenciaMeses` e `recorrenciaDias`, aplica `somarMesesCivil` primeiro e depois soma `Duration(days: recorrenciaDias)` em data civil.
  - Se tiver `recorrenciaKm`, exige `odometroConclusaoKm` (pré-preenchido com `odometroAtualKm` se existir, editável pelo usuário) e calcula `novoOdometroAlvo = odometroConclusaoKm + recorrenciaKm`.
  - O novo lembrete herda `titulo`, `observacao`, `horaNotificacaoMinutos`, `antecedenciaDias`, `antecedenciaKm`, `recorrenciaDias`, `recorrenciaMeses`, `recorrenciaKm`, `categoriaManutencao`, e grava `lembreteOrigemId = original.id`, com `notificadoProximoEm = null` e `notificadoVencidoEm = null`.
  - Tudo ocorre dentro de `_banco.transaction(...)`: marca `concluidoEm` / `odometroConclusaoKm` no original e insere o sucessor. Se já estiver concluído ou já existir sucessor ativo para `lembreteOrigemId`, não cria duplicata.

### 4. Notificações locais no Android (L3), arquitetura nativa própria, autorização persistente e privacidade

- **Implementação Android própria (sem `flutter_local_notifications`):** os receivers padrão do plugin `flutter_local_notifications` (`ScheduledNotificationReceiver` e `ScheduledNotificationBootReceiver`) não verificam conta ativa nem geração da sessão no disparo ou no boot, podendo disparar ou reagendar notificações de sessões encerradas em caso de falha de cancelamento ou reinicialização. Por isso, a arquitetura adotada substitui o plugin por uma implementação nativa Android própria em Kotlin via `MethodChannel('meusveiculos/notificacoes')`, mantendo apenas `timezone: 0.10.1` no Dart para resolução IANA portável e `MethodChannel('meusveiculos/fuso_horario')` para leitura de `java.util.TimeZone.getDefault().id`.
- **Android Gradle e Manifest:**
  - `android/app/build.gradle.kts`: mantém `isCoreLibraryDesugaringEnabled = true` e `desugar_jdk_libs`.
  - `AndroidManifest.xml`: `android.permission.POST_NOTIFICATIONS` e `android.permission.RECEIVE_BOOT_COMPLETED`, com receivers próprios `android:exported="false"`: `.LembreteAlarmeReceiver` (disparo de alarme inexato) e `.LembreteBootReceiver` (`BOOT_COMPLETED`, `MY_PACKAGE_REPLACED`, `TIMEZONE_CHANGED`, `TIME_SET`, `QUICKBOOT_POWERON`). **Sem** `SCHEDULE_EXACT_ALARM` e **sem** `INTERNET`.
- **Autorização persistente verificável na camada Android (`NotificacoesLembretesStore`):**
  - Persiste em `SharedPreferences` privado (`meusveiculos_notif_auth`, `MODE_PRIVATE`, `commit()` síncrono verificado) `escopo_ativo`, `geracao_sessao` (monotônico), `autorizado`, `limpeza_pendente`, `reconstrucao_pendente`, agendamentos e controle de emissão por `(escopoConta, lembreteId, estagio)`.
  - **Sincronização compartilhada e fail-closed:** todas as leituras/gravações críticas e a sequência autorização → publicação → registro em `NotificacoesLembretesStore` e `NotificacoesLembretesManager` compartilham um único lock (`NotificacoesLembretesStore.lock`) entre `MainActivity`, `LembreteAlarmeReceiver` e `LembreteBootReceiver`. Todas as mutações críticas verificam o retorno booleano de `commit()`; em caso de falha de persistência, o store ativa modo fail-closed (`estadoAutorizacaoIncerto = true`), bloqueia novas entregas/reagendamentos e nunca reporta revogação ou limpeza como concluída (`"falhaPendente"`).
  - **Revogação antes do cancelamento externo:** no logout, expiração ou troca de conta (`invalidarSessao`), incrementa `geracao_sessao`, grava `autorizado = false` e `limpeza_pendente = true` em disco **antes** de cancelar alarmes/notificações no `AlarmManager`/`NotificationManager`. Se algum cancelamento de alarme no `AlarmManager` ou `cancelAll()` falhar, `limpeza_pendente = true` e `ids_pendentes_limpeza` permanecem persistidos mesmo que o fallback parcial tenha sucesso, sendo recuperados no boot ou na próxima inicialização sem jamais bloquear o logout.
  - **Reutilização segura de IDs e rollback:** alarmes obsoletos de gerações anteriores nunca cancelam nem removem agendamentos válidos de outra sessão/geração que reutilizaram o mesmo `id`, e registros de publicação ainda não sincronizados com o Dart (`entregueEmUtcMs > 0L`) são preservados. Falhas ao agendar no `AlarmManager` executam rollback imediato do registro no store.
- **Privacidade por concepção (notificações estritamente genéricas):**
  - Toda notificação local exibe exclusivamente título `"Meus Veículos"` e corpo `"Você tem um lembrete. Abra o MeusVeiculos para consultar."`, sem título específico do lembrete, placa, veículo, quilometragem ou informações da conta (nem no texto da notificação, nem no `PendingIntent`, nem em `SharedPreferences`). `NotificationCompat.VISIBILITY_PRIVATE` permanece como defesa em profundidade, sem ser o único controle de privacidade.
- **Publicação confirmada pelo Android, concorrência Data × Odômetro e limites 31-bit:**
  - **Publicação vs visualização pelo usuário:** um aviso agendado por data só é considerado publicado quando `LembreteAlarmeReceiver` registra que `NotificationManagerCompat.notify` foi aceito pelo Android (`entregueEmUtcMs`), nunca apenas porque o horário previsto passou. Essa marcação confirma a publicação pelo sistema operacional (suficiente para deduplicação *best-effort*), não havendo confirmação técnica de que o usuário efetivamente visualizou ou interagiu com a notificação na bandeja.
  - **Concorrência Data × Odômetro:** se o alarme inexato atrasar sem publicação registrada e o odômetro atingir o critério antes, o odômetro dispara imediatamente, persiste a emissão por `(escopo, lembrete, estágio)` e cancela o alarme atrasado.
  - **Preservação de notificações pertinentes:** notificações publicadas que continuam pertinentes ao estágio atual do lembrete são preservadas na reconciliação e em edições irrelevantes; edições que trazem o lembrete de volta a `emDia` cancelam e limpam a emissão.
  - **IDs positivos de 31 bits (`1..2147483647`):** validados tanto no Dart (`idNotificacaoAndroidValido`) quanto na camada Android, alocando slot livre seguro caso a sequência SQLite exceda `0x7fffffff`, sem truncamento bit-a-bit nem colisões.
  - **Reconstrução pós-restauração persistente:** `reconstruirAposRestauracao()` persiste `reconstrucao_pendente = true` em `SharedPreferences`, limpa alocações antigas do escopo e reconstrói IDs locais novos; em caso de falha, a pendência sobrevive inclusive a reinicializações do processo para recuperação automática na reconciliação seguinte.
  - **Limitações reais do Android (sem promessa *exactly-once*):** alarmes inexatos (`AlarmManager.setAndAllowWhileIdle`) sofrem atrasos de Doze/App Standby e restrições de bateria do fabricante; após "Forçar parada" (*Force Stop*) pelo usuário, o Android suspende alarmes e `BOOT_COMPLETED` até a reabertura do app; o Android não oferece garantia *exactly-once* — a deduplicação aplicada é *best-effort* apoiada em registro persistente de publicação; com o processo Flutter encerrado, o receiver nativo não invalida sessões por relógio (coerente com o modelo offline-first de `ServicoSessao`, onde notificações são estritamente genéricas sem PII).

### 5. Backup formato 4 e política D-R1

- `versaoBackup` passa de `3` para `4` em `backup_local.dart`.
- Exportação inclui `'lembretes': [...]` filtrado pelos veículos do escopo (sem `issuer`/`subject`, seguindo o padrão atual).
- Leitura aceita versões `1`, `2`, `3` e `4`; versão `> 4` lança `BackupInvalido` com mensagem de versão não suportada. Formatos `1–3` produzem `lembretes = const []`.
- Validação D-R1 contra o **estado final efetivo** da restauração (antes de gravar qualquer linha, considerando registros locais mantidos, substituídos e importados):
  - `ler()` valida apenas estrutura e tipos para que registros identificáveis com erros de regra ou vínculo sejam apresentados na prévia D-R1 com motivo claro (`RegistroRecusado`).
  - `veiculoId` existe no conjunto final aceito do escopo; conflitos de ID com outra conta ou com registro local de outro veículo são recusados.
  - `titulo` não vazio; ao menos `dataAlvo` ou `odometroAlvoKm` informado; valores numéricos/horário/categoria válidos.
  - `manutencaoOrigemId` e `manutencaoConclusaoId`, se presentes, existem no estado final efetivo de manutenções do escopo e pertencem ao **mesmo `veiculoId` e mesma conta**.
  - `lembreteOrigemId`, se presente, difere do próprio `id`, existe no estado final efetivo de lembretes do escopo, pertence ao mesmo `veiculoId` e mesma conta, e não viola unicidade de sucessor ativo no estado final.
  - Qualquer recusa bloqueia integralmente a restauração na transação atômica.
- Pós-restauração: se a restauração confirmar gravação, acionar `reconstruirAposRestauracao()` para limpar alocações antigas do escopo, reconstruir os IDs locais em `notificacoes_lembretes` (limitados a 31 bits) e reconciliar individualmente as notificações válidas, com recuperação automática em caso de falha.

### 6. Pontos de entrada mínimos em telas compartilhadas

- `InicioPage`: inserir `CardProximosLembretes` entre o cabeçalho/filtros e a lista da linha do tempo (ou no topo da área rolável), carregando até 3 lembretes ativos prioritários do veículo selecionado + botão "Ver todos" (abre `LembretesPage`) e "+".
- `DetalhesVeiculoPage`: adicionar linha/ação "Lembretes" levando para `LembretesPage(veiculo: _veiculo)`.
- `ManutencaoPage`: após salvar uma manutenção nova com sucesso, oferecer ação não bloqueante (SnackBar ou diálogo leve) "Criar lembrete para a próxima manutenção" que abre `CadastroLembretePage` pré-preenchida com `veiculo`, `categoriaManutencao`, `titulo` (descrição/categoria) e `manutencaoOrigemId` (data e km em branco).

## Risks / Trade-offs

- **[Dependências nativas em `pubspec.yaml` e Gradle]** → Conforme `docs/coordenacao.md`, alterações em `pubspec.yaml` exigem coordenação; mitigar registrando explicitamente `flutter_local_notifications` e `timezone` para aprovação junto ao plano e mantendo a versão `1.4.0+6` intocada até a integração.
- **[Agendamento inexato no Android (Doze mode)]** → Notificações podem atrasar conforme economia de bateria do Android e não possuem garantia absoluta de entrega *exactly-once* em cenários extremos de sistema; trade-off aceito explicitamente em L3 para evitar permissão restrita `SCHEDULE_EXACT_ALARM`, mitigado com deduplicação *best-effort* persistente.
- **[Colisão de IDs de notificação 32-bit]** → Eliminado via alocação persistente `AUTOINCREMENT` na tabela local `notificacoes_lembretes`, diferenciando conta, lembrete, critério e estágio, e reconstruída localmente em restaurações.
- **[Conflito de merge em `inicio_page.dart` e `detalhes_veiculo_page.dart` com branch do Claude]** → Mitigado mantendo as edições nessas telas estritamente isoladas em pontos de entrada mínimos e em commit dedicado, conforme `docs/coordenacao.md`.

## Migration Plan

1. **Banco (`schemaVersion` 6 → 7):**
   - Em `BancoLocal.onUpgrade`: dentro da transação existente, `if (from < 7)` executa `await m.createTable(lembretes);`, `await m.createTable(notificacoesLembretes);` e cria os índices `lembretes_veiculo_idx`, `lembretes_origem_unica`, `notificacoes_lembretes_chave_unica` e `notificacoes_lembretes_escopo_idx`.
   - Em `onCreate`: `m.createAll()` cria `lembretes` e `notificacoes_lembretes` e chama `_indicesLembretes()`.
   - Migração estritamente aditiva e idempotente; nenhuma tabela existente (`veiculos`, `veiculo_combustiveis`, `leituras_odometro`, `abastecimentos`, `postos`, `manutencoes`) é modificada. Como o schema 7 ainda não foi publicado, a tabela auxiliar entra diretamente no schema 7 sem introduzir schema 8.
2. **Backup (`versaoBackup` 3 → 4):**
   - Formatos `1`, `2` e `3` continuam restauráveis sem alteração.
3. **Rollback:**
   - Caso seja necessário reverter para a `1.4.0+6`, a `1.4.0+6` não lê backup formato 4; por isso o UAT no emulador `MV_Antigravity` (`emulator-5556`) valida backup v3 antes da atualização e ida/volta de v3 e v4 antes de qualquer integração.
