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

### 2. Modelo de dados — Tabelas `lembretes`, `notificacoes_lembretes` e `estado_notificacoes_escopo` (Schema 7)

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

Tabela auxiliar local `estado_notificacoes_escopo` (Schema 7 — estado estritamente local do dispositivo, **não exportado em backup**):
- `escopo_conta` (TEXT PK — `''` para garagem local ou `issuer\u001fsubject` para conta autenticada).
- `escopo_opaco` (TEXT NOT NULL UNIQUE — identificador local opaco aleatório gerado no dispositivo via `Random.secure()`, enviado à camada nativa Android e aos `PendingIntent`s para evitar armazenar `issuer`/`subject` em `SharedPreferences` ou alarmes).
- `geracao_restauracao` (INT NOT NULL DEFAULT 0 — incrementada atomicamente (+1, com *compare-and-set* contra o valor lido antes do bloqueio nativo) na mesma transação que confirma `BackupLocal.restaurar()`; elimina a janela entre o commit do backup e o callback no lado Drift — a janela correspondente na camada nativa é fechada pelo bloqueio persistente descrito na seção 9).
- `geracao_reconciliada` (INT NOT NULL DEFAULT 0 — atualizada somente quando a reconstrução pós-restauração conclui integralmente sem retornos `false` nem exceções da camada nativa).
- Índice: `CREATE UNIQUE INDEX estado_notificacoes_escopo_opaco_unico ON estado_notificacoes_escopo (escopo_opaco)`.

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
  - Persiste em `SharedPreferences` privado (`meusveiculos_notif_auth`, `MODE_PRIVATE`, `commit()` síncrono verificado) `escopo_ativo` (identificador local opaco, sem `issuer`/`subject`), `geracao_sessao` (monotônico), `autorizado`, `limpeza_pendente`, agendamentos e controle de emissão por `(escopoOpaco, lembreteId, estagio)`.
  - **Sincronização compartilhada e fail-closed:** todas as leituras/gravações críticas e a sequência autorização → publicação → registro em `NotificacoesLembretesStore` e `NotificacoesLembretesManager` compartilham um único lock (`NotificacoesLembretesStore.lock`) entre `MainActivity`, `LembreteAlarmeReceiver` e `LembreteBootReceiver`. Todas as mutações críticas verificam o retorno booleano de `commit()`; em caso de falha de persistência, o store ativa modo fail-closed em memória (`estadoAutorizacaoIncerto = true`), bloqueia novas entregas/reagendamentos durante o processo atual e nunca reporta revogação ou limpeza como concluída (`"falhaPendente"`). **Nota arquitetural (decisão aprovada):** quando todas as gravações persistentes falham e o processo morre, uma flag em memória não garante revogação na próxima execução; a decisão arquitetural entre isolamento estrito (A) e risco residual documentado com notificações genéricas (B) foi **aprovada: Alternativa B** (decisão fechada, não há pendência arquitetural) (ver "Decisão arquitetural aprovada — Alternativa B" abaixo, `proposal.md` e `revisoes.md`, rodada 4).
  - **Revogação antes do cancelamento externo:** no logout, expiração ou troca de conta (`invalidarSessao`), incrementa `geracao_sessao`, grava `autorizado = false` e `limpeza_pendente = true` em disco **antes** de cancelar alarmes/notificações no `AlarmManager`/`NotificationManager`. Se algum cancelamento de alarme no `AlarmManager` ou `cancelAll()` falhar, `limpeza_pendente = true` e `ids_pendentes_limpeza` permanecem persistidos mesmo que o fallback parcial tenha sucesso, sendo recuperados no boot ou na próxima inicialização sem jamais bloquear o logout.
  - **Reutilização segura de IDs e rollback:** alarmes obsoletos de gerações anteriores nunca cancelam nem removem agendamentos válidos de outra sessão/geração que reutilizaram o mesmo `id`, e registros de publicação ainda não sincronizados com o Dart (`entregueEmUtcMs > 0L`) são preservados. Falhas ao agendar no `AlarmManager` executam rollback imediato do registro no store.
- **Privacidade por concepção (notificações estritamente genéricas e escopo local opaco):**
  - Toda notificação local exibe exclusivamente título `"Meus Veículos"` e corpo `"Você tem um lembrete. Abra o MeusVeiculos para consultar."`, sem título específico do lembrete, placa, veículo, quilometragem ou dados da conta. `NotificationCompat.VISIBILITY_PRIVATE` permanece como defesa em profundidade.
  - A camada nativa Android (`SharedPreferences` e `Intent` extras do `AlarmManager`) não recebe nem persiste `issuer`, `subject`, e-mail ou dados pessoais: utiliza exclusivamente um identificador de escopo local opaco aleatório (`escopo_opaco`, mapeado localmente em `estado_notificacoes_escopo` no banco Drift) e o `lembreteId` opaco para isolamento de sessão e deduplicação.
- **Publicação confirmada pelo Android, concorrência Data × Odômetro e limites 31-bit:**
  - **Publicação vs visualização pelo usuário:** um aviso agendado por data só é considerado publicado quando `LembreteAlarmeReceiver` registra que `NotificationManagerCompat.notify` foi aceito pelo Android (`entregueEmUtcMs`), nunca apenas porque o horário previsto passou. Essa marcação confirma a publicação pelo sistema operacional (suficiente para deduplicação *best-effort*), não havendo confirmação técnica de que o usuário efetivamente visualizou ou interagiu com a notificação na bandeja.
  - **Concorrência Data × Odômetro:** se o alarme inexato atrasar sem publicação registrada e o odômetro atingir o critério antes, o odômetro dispara imediatamente, persiste a emissão por `(escopoOpaco, lembrete, estágio)` e cancela o alarme atrasado.
  - **Preservação de notificações pertinentes:** notificações publicadas que continuam pertinentes ao estágio atual do lembrete são preservadas na reconciliação e em edições irrelevantes; edições que trazem o lembrete de volta a `emDia` cancelam e limpam a emissão.
  - **IDs positivos de 31 bits (`1..2147483647`):** validados tanto no Dart (`idNotificacaoAndroidValido`) quanto na camada Android, alocando slot livre seguro caso a sequência SQLite exceda `0x7fffffff`, sem truncamento bit-a-bit nem colisões.
  - **Reconstrução pós-restauração transacional no Drift:** `BackupLocal.restaurar()` incrementa `geracao_restauracao` em `estado_notificacoes_escopo` na **mesma transação** que confirma a restauração (lado Drift). A janela entre esse commit e a revogação das autorizações nativas anteriores **não** era coberta por essa garantia e é fechada pelo protocolo de bloqueio persistente da seção 9 (rodada 10). `ServicoNotificacoesLembretes.reconciliarTodas()` só avança `geracao_reconciliada` quando todas as etapas (cancelamento, limpeza de emissões, sincronização e reagendamento) concluem sem retornos `false` nem exceções da camada nativa, garantindo recuperação idempotente após encerramento abrupto do processo.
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

### 7. Revisão persistente, protocolo N1 → D → N2, publicação com intenção durável e recuperação (rodada 7)

Substitui a "assinatura de critérios" (hash) da rodada 6, que permitia A→B→A revalidar a entrega da primeira A e tratava linhas sem assinatura como compatíveis.

- **Revisão persistente:** `lembretes.revisao_criterios` INTEGER NOT NULL DEFAULT 1 e `notificacoes_lembretes.revisao_criterios` INTEGER NULL (substitui `assinatura_criterios`; **NULL, ausente ou diferente da vigente = obsoleta**). A revisão é monotônica e nunca reutilizada: incrementa em mudança efetiva de critérios (data, hora, km, antecedências), conclusão, exclusão e desfazer exclusão; zera `notificado*` quando os critérios mudam. **Fica fora do backup formato 4** (metadado técnico local). O schema permanece **7** (não publicado: `main` e a tag `v1.5.0+7` têm `schemaVersion = 6`).
- **Centralização das edições:** todo caminho que altera critérios, vigência ou estado passa por `ServicoNotificacoesLembretes` (`salvarLembrete`, `concluirLembrete` — inclui o sucessor recorrente —, `excluirLembrete`, `desfazerExclusaoLembrete`), que aplica o protocolo abaixo; a UI não chama `LembretesLocais` diretamente para essas operações. Restauração de backup usa a política não destrutiva e incrementa a revisão **somente** se a vigência do lembrete local mudou em `substituir`; lembrete novo restaurado nasce com revisão 1 e não herda estado nativo (ids de lembrete nunca são reutilizados e `sincronizarAutorizacoes` purga entradas nativas desconhecidas).
- **Protocolo (dentro da fila do `CoordenadorSessaoNotificacoes`):** **N1** `iniciarTransicao` fecha de forma durável a autorização nativa do lembrete (`{revisao: 0, pendente: R+1}`); se não persistir, a edição é abortada com `FalhaProtocoloLembrete` **sem tocar no Drift**. **D** = transação Drift com *compare-and-set* (revisão esperada, não excluído, não concluído, escopo vigente) e incremento de revisão na mesma transação (`ConflitoRevisaoLembrete` em divergência). **N2** `autorizarRevisao` com a revisão efetivamente persistida (ou revogação se o lembrete ficou inativo). O Drift é a fonte de verdade; o espelho nativo pode ficar atrás, nunca à frente. Qualquer interrupção entre as etapas é resolvida por `_resolverTransicao` e por `sincronizarAutorizacoes` na reconciliação.
- **Alarme durante a transição:** `classificarAlarmeBloqueado` → `RETER`: o registro é marcado `retido = true` de forma durável (sobrevive a morte de processo/reboot), sem cancelar nem consumir. Ao autorizar a revisão vigente, o nativo rearma com **alarme novo** (não presume que o original ainda existe); registros de outras revisões são descartados.
- **Publicação com intenção durável:** intenção persistida (write-ahead) → `notify(id)` (mesmo id, `setOnlyAlertOnce(true)`) → `registrarEntrega` (um único `commit()` grava entrega + emissão e remove a intenção). Falha do commit → `PUBLICADA_NAO_CONFIRMADA` (Dart: `ResultadoExibicao.publicadaNaoConfirmada`), **tratada como falha**: não marca `notificado*`, não confirma geração reconciliada. A intenção é resolvida por `resolverIntencao`, que **revalida** sessão, autorização, revisão e estado do lembrete: ativa na bandeja → promove; ausente → tenta republicar (a ausência em `getActiveNotifications` não prova que nunca foi exibida; a republicação é uma tentativa condicionada a permissão, sessão e armazenamento, não uma garantia); obsoleta/não pertinente → descarta e cancela a notificação. Notificações obsoletas nunca são republicadas.
- **Receiver e retentativas:** caminhos imediato (`exibirAgoraDetalhado`) e receiver (`processarAlarmeRecebido`) usam o mesmo `publicarComIntencao`. Falha de confirmação agenda nova tentativa em 5 min, no máximo 3 (contador no `PendingIntent`, válido mesmo sem persistência). Esgotado: `esgotado = true` no registro — **a referência recuperável é preservada**, nada é marcado como notificado nem confirmado; recuperado por `autorizarRevisao`, `sincronizarAutorizacoes`, `retomarPendencias` ou boot.
- **Emissões** com chave `escopo ␞ lembrete ␞ estágio ␞ revisão`; `limparEmissao(..., revisao)` limpa só aquela revisão, sem afetar a emissão válida da atual.
- **Marcação condicional:** `marcarNotificado(id, revisao:)` é `UPDATE` condicional (revisão, não excluído, não concluído, escopo); `false` ⇒ nada é gravado e a sincronização é tratada como não concluída.
- **`cancelarTodas`:** devolve `Boolean`; falhas individuais preservam o registro e enviam os ids a `ids_pendentes_limpeza`; se não for possível persistir, retorna `false` (fail-closed). O Dart só apaga as linhas de `notificacoes_lembretes` quando recebe `true`; caso contrário o resultado é `falhaPendente` e as referências do Drift são preservadas.
- **Identidade de notificação:** ids 31-bit alocados a partir do `AUTOINCREMENT` de `notificacoes_lembretes` (nunca reutilizados) evitando `idsReservados` do nativo (agendamentos, entregas e intenções).
- **Bases intermediárias v7 (somente desenvolvimento):** `beforeOpen` verifica por `PRAGMA table_info` as tabelas `lembretes`, `notificacoes_lembretes` e `estado_notificacoes_escopo`. Só com `repararSchemaIntermediario7` (padrão `kDebugMode`; `comExecutor` padrão `false`) e `user_version == 7` adiciona `revisao_criterios` (idempotente, transacional, dados preservados). **Qualquer outra divergência, ou build de produção, lança `StateError` (fail-closed) sem reparo silencioso.** A migração oficial 6→7 continua validada pela fixture binária real `banco_v6_bfc9849.sqlite`.
- **Garantias e limites:** não há garantia absoluta de entrega nem *exactly-once*; ausência de permissão, falhas persistentes de armazenamento/`AlarmManager` e certas interrupções (ex.: morte do processo entre `notify` e o commit com a notificação dispensada pelo usuário antes da recuperação) podem impedir ou duplicar a publicação. O comportamento é de **melhor esforço**: a publicação depende de permissão de notificação, sessão/autorização vigentes, disponibilidade de armazenamento e do `AlarmManager`; quando as condições existem, a recuperação tenta republicar e deduplica por revisão, sem suprimir deliberadamente aviso legítimo. *At-least-once* descreve a intenção da recuperação, **não** uma garantia absoluta. **Risco residual explícito:** se a notificação foi aceita pelo Android, o commit durável falhou e a pessoa a dispensou antes da recuperação, ela pode ser republicada (aviso repetido).

## Risks / Trade-offs

- **[Dependências nativas em `pubspec.yaml` e Gradle]** → Conforme `docs/coordenacao.md`, alterações em `pubspec.yaml` exigem coordenação; mitigar registrando explicitamente `flutter_local_notifications` e `timezone` para aprovação junto ao plano e mantendo a versão `1.4.0+6` intocada até a integração.
- **[Agendamento inexato no Android (Doze mode)]** → Notificações podem atrasar conforme economia de bateria do Android e não possuem garantia absoluta de entrega *exactly-once* em cenários extremos de sistema; trade-off aceito explicitamente em L3 para evitar permissão restrita `SCHEDULE_EXACT_ALARM`, mitigado com deduplicação *best-effort* persistente.
- **[Colisão de IDs de notificação 32-bit]** → Eliminado via alocação persistente `AUTOINCREMENT` na tabela local `notificacoes_lembretes`, diferenciando conta, lembrete, critério e estágio, e reconstruída localmente em restaurações.
- **[Conflito de merge em `inicio_page.dart` e `detalhes_veiculo_page.dart` com branch do Claude]** → Mitigado mantendo as edições nessas telas estritamente isoladas em pontos de entrada mínimos e em commit dedicado, conforme `docs/coordenacao.md`.

## Migration Plan

1. **Banco (`schemaVersion` 6 → 7):**
   - Em `BancoLocal.onUpgrade`: dentro da transação existente, `if (from < 7)` executa `await m.createTable(lembretes);`, `await m.createTable(notificacoesLembretes);`, `await m.createTable(estadoNotificacoesEscopo);` e cria os índices `lembretes_veiculo_idx`, `lembretes_origem_unica`, `notificacoes_lembretes_chave_unica`, `notificacoes_lembretes_escopo_idx` e `estado_notificacoes_escopo_opaco_unico`.
   - Em `onCreate`: `m.createAll()` cria `lembretes`, `notificacoes_lembretes` e `estado_notificacoes_escopo` e chama `_indicesLembretes()`.
   - Migração estritamente aditiva e idempotente; nenhuma tabela existente (`veiculos`, `veiculo_combustiveis`, `leituras_odometro`, `abastecimentos`, `postos`, `manutencoes`) é modificada. Como o schema 7 ainda não foi publicado, a tabela auxiliar entra diretamente no schema 7 sem introduzir schema 8.
2. **Backup (`versaoBackup` 3 → 4):**
   - Formatos `1`, `2` e `3` continuam restauráveis sem alteração.
3. **Rollback:**
   - Caso seja necessário reverter para a `1.4.0+6`, a `1.4.0+6` não lê backup formato 4; por isso o UAT no emulador `MV_Antigravity` (`emulator-5556`) valida backup v3 antes da atualização e ida/volta de v3 e v4 antes de qualquer integração.

## Decisão arquitetural aprovada — Alternativa B (revogação persistente e risco residual)

### Contexto e reconhecimento
Quando todas as gravações persistentes necessárias à revogação falham e o processo morre antes da recuperação, nenhuma flag em memória (`estadoAutorizacaoIncerto`), novo `commit()`/`apply()`, arquivo auxiliar ou flag estática garante a revogação na próxima execução: o novo processo só enxerga o que foi persistido. O design **não declara** essa garantia.

### Alternativas avaliadas
- **A — Isolamento estrito:** restringiria a entrega sempre que não fosse possível comprovar a sessão (exigindo prova em fonte autoritativa lida pelo receiver, ou reautorização após cold start/reboot). Rejeitada: acopla o receiver ao armazenamento de credenciais (`flutter_secure_storage`/Keystore) ou interrompe lembretes offline após reboot com sessão ativa, contrariando o requisito offline-first; e ainda não fecha o caso em que a própria exclusão das credenciais falha.
- **B — Notificações genéricas com risco residual documentado (APROVADA).**

### Decisão
Manter: implementação nativa Kotlin; autorização persistente em `SharedPreferences` privado; lock compartilhado (`NotificacoesLembretesStore.lock`); revogação em disco **antes** de cancelar alarmes/notificações; verificação dos retornos de `commit()` e de cancelamento (fail-closed enquanto o processo vive); `limpeza_pendente` com recuperação automática (inicialização do canal, boot, reconciliação); identificadores locais opacos (`escopo_opaco`); notificações estritamente genéricas; funcionamento offline após morte do processo e reboot; APK pessoal sem `INTERNET` e sem `SCHEDULE_EXACT_ALARM`.

### Risco residual aceito (exclusivo e limitado)
Em caso extremo de falha das gravações necessárias à revogação, seguida de morte do processo antes da recuperação, uma ou mais notificações genéricas obsoletas podem ser publicadas. A existência e o horário de um aviso genérico ainda podem revelar indiretamente a existência de um lembrete.

Não autoriza: expor nome, placa, veículo, quilometragem, título do lembrete ou identificadores reais da conta; dar acesso direto a detalhes de lembretes de sessão anterior; ativar sessão automaticamente por notificação; ignorar falhas de persistência ou cancelamento; aceitar falhas de isolamento em condições normais.

### Toque na notificação e autenticação
O `contentIntent` é explícito para `MainActivity`, sem ação, dados, categorias nem extras (coberto por teste Robolectric e UAT real). O aplicativo abre pelo fluxo normal de inicialização e respeita o estado vigente da sessão; nada é restaurado ou navegado a partir do alarme. Os extras do `PendingIntent` do alarme (escopo opaco, geração, `lembreteId` opaco, estágio) vão apenas ao `LembreteAlarmeReceiver` (`exported=false`) e nunca à interface.

**Limitação de autenticação (separada, módulo não alterado):** a aceitação do risco residual **não se estende à autenticação**. Se a exclusão persistente das credenciais (`ArmazenamentoTokens.limpar()`, `flutter_secure_storage`) também falhar, a sessão anterior pode permanecer restaurável na abertura seguinte; não se declara impossibilidade de acesso à conta anterior nesse caso. O módulo de autenticação não foi modificado nesta mudança.


### 8. Protocolo sem desvio e compare-and-set total (rodada 9)
- **Sem fallback:** `ServicoNotificacoesLembretes._mutarComProtocolo` é o único caminho de escrita de vigência. Se o coordenador não executar a ação (escopo opaco não resolvido, `ativarSessao` falha ou devolve geração inválida, sessão invalidada/troca de conta), lança `FalhaProtocoloLembrete(MotivoFalhaProtocolo.sessaoIndisponivel)` **sem** tocar no Drift; falha de N1 lança `FalhaProtocoloLembrete(transicaoNaoFechada)`. Invalidação da sessão durante N1 também aborta antes de D e não reautoriza (o logout já revogou as autorizações nativas). Indisponibilidade legítima da camada nativa (plataforma não Android) não cai nesse caminho: o adaptador ativa a sessão e responde N1/N2 como no-op bem-sucedidos; qualquer `null` do coordenador é falha de autorização.
- **CAS total:** `concluir`, `excluir`, `desfazerExclusao` e `salvar` recebem `revisaoEsperada` (propagada pelo serviço a partir da vigência lida) e a validam na leitura **e** no `UPDATE` (revisão + estado esperado — ativo/não concluído, ativo, ou excluído — + escopo). 0 linhas ⇒ `ConflitoRevisaoLembrete` (nunca sucesso). A conclusão cria o sucessor recorrente na mesma transação, depois do UPDATE condicional, portanto só o vencedor do CAS o cria.
- **Recuperação após N1 ok + CAS falho:** o serviço lê a vigência real do Drift e autoriza essa revisão (ou revoga se inativo), nunca a obsoleta; se essa autorização também falhar, a transição permanece pendente (fail-closed, sem publicação) e a reconciliação converge.
- **Interface:** `mensagemFalhaLembrete` apresenta aviso específico (nada alterado / alterado por outra operação) e as telas recarregam a lista em conflito.

### 9. Bloqueio persistente de restauração (rodada 10)

**Problema.** Entre o commit da transação Drift da restauração e o `sincronizarAutorizacoes` nativo, o nativo ainda tinha `autorizado = true` e as autorizações `{revisao: R}` anteriores; um alarme antigo (ou o boot) podia publicar um aviso com identidade/revisão obsoletas. A Alternativa B não cobre isso (ela trata falha de gravação da revogação, não a ausência de revogação).

**Escopo do bloqueio: por escopo de conta (escopo opaco).** Global foi rejeitado (um bloqueio sem chave de escopo poderia vazar para outra conta após logout/login). Por conjunto de lembretes foi rejeitado (o conjunto afetado depende do diff do backup e de vínculos indiretos; omitir um item seria *fail-open*). Por escopo é um único registro, não erra por omissão, e o custo é só **atraso** de alarmes (retenção), nunca supressão.

**Registro durável** `restauracoes_json` (mesmo `SharedPreferences`, mesmo lock, `commit()` verificado): `{escopo → {token, g, fase}}`, onde `g` é o `geracao_restauracao` do Drift lido antes do bloqueio. `invalidarSessao` e `ativarSessao` nunca o tocam: sobrevive a logout, novo login, morte do processo e reboot.

| Fase | Receiver / publicação / intenções / boot | Significado |
|---|---|---|
| `PREPARADA` | bloqueado (alarme correspondente é **retido**, nunca publicado, cancelado ou consumido) | R1 persistido; Drift ainda não confirmado |
| `CONFIRMADA` | bloqueado | Drift confirmado (R2): autorizações anteriores do escopo revogadas no **mesmo** commit |
| `PUBLICANDO` | liberado | autorizações vigentes, limpeza das identidades anteriores e alarmes futuros já preparados; o registro **permanece** (referência durável) até a reconciliação do Drift concluir |

**Protocolo** (dentro da fila do `CoordenadorSessaoNotificacoes`): (0) `prever` valida o backup inteiro sem gravar; (R1) `iniciarRestauracao` persiste o bloqueio — se falhar, a restauração **aborta antes de alterar o Drift**; (D) transação Drift com *compare-and-set* do contador (`RestauracaoInconsistente` em divergência, tudo desfeito); (R2) `confirmarRestauracao`; (preparação) reconciliação em modo `preparar`; (liberação) `liberarRestauracao`, que rearma **uma única vez** os alarmes legítimos retidos; (publicação) reconciliação em modo `publicar`, que só então avança `geracao_reconciliada`; (finalização) `finalizarRestauracao` remove o registro.

**Dependência circular resolvida.** A reconciliação foi separada em duas passagens: *preparar* (autorizações vigentes via `sincronizarAutorizacoes`, limpeza das identidades anteriores, alarmes futuros, entregas já confirmadas; **não** publica, **não** resolve intenções, **não** avança `geracao_reconciliada`) e *publicar* (intenções, publicação dos vencidos por odômetro com confirmação durável, e só então `geracao_reconciliada = geracao_restauracao`). Entre as duas o bloqueio é liberado (fase `PUBLICANDO`); assim a publicação não depende de uma reconciliação que depende da publicação. Preparar uma notificação nunca é entrega: o estado "pendente" é o próprio Drift (`geracao_reconciliada < geracao_restauracao` + critérios vencidos recalculados), e `notificado*Em` só é gravado após `publicada` confirmada.

**Recuperação (primeiro passo de toda reconciliação e de `executarRestauracao`)** — compara o registro com o Drift:

| Registro | `geracao_restauracao` no Drift | Ação |
|---|---|---|
| ausente | qualquer | fluxo normal; **ausência de marcador nunca reativa dados antigos** |
| `PREPARADA` | `== g` | não confirmada: `cancelarRestauracao`; alarmes retidos rearmados |
| `PREPARADA` | `== g + 1` | confirmada: R2 e continuação |
| `CONFIRMADA`/`PUBLICANDO` | `== g + 1` | retoma preparação/publicação |
| qualquer | ≠ `g`/`g + 1` | inconsistência: **permanece bloqueado** (fail-closed), nada é inferido |
| incerto (ilegível/divergente) | — | ressincroniza; se não persistir, permanece bloqueado |

**Por que o contador existente basta (sem alterar o schema 7):** (1) só a transação de restauração o incrementa, sempre +1 e com CAS; (2) enquanto existe registro nativo nenhuma outra restauração inicia (`jaExistente`) e, no mesmo processo, a fila serializa; (3) importações/migrações não o alteram e ele nunca decresce. Um incremento por escritor externo (fora dos invariantes) seria interpretado como "confirmada" e levaria à reconstrução a partir do Drift — comportamento seguro (nada obsoleto é reativado), documentado como limite.

**Logout e novo login.** `invalidarSessao` continua prioritário e revoga as autorizações da sessão, mas **não** apaga o registro. Toda operação do protocolo exige escopo ativo + geração de sessão + token coerentes: callback atrasado de sessão anterior retorna `sessaoInvalida`, token ausente/inválido `tokenInvalido`, fase incorreta `faseInvalida`, registro ausente `inexistente`; apenas `ok` é sucesso. Novo login no mesmo escopo começa com autorizações vazias e geração nova, e o bloqueio continua até a recuperação concluir; outro escopo não herda o bloqueio.

**Persistência.** Falha de `commit()` é distinguível (`falhaPersistencia`) e, como a memória do `SharedPreferences` pode ficar à frente do disco, ativa uma flag de divergência que **retém tudo** no processo até uma regravação bem-sucedida (`ressincronizarRestauracoes`). Não há TTL: nenhum mecanismo libera automaticamente uma autorização potencialmente obsoleta. Enquanto houver restauração pendente e sem condições seguras de recuperação, as notificações são **atrasadas**; a retomada depende de o aplicativo ser aberto e da reconciliação posterior (sem prazo garantido). Rearmes durante o bloqueio são adiados (sem ciclo de reagendamento).

**Compatibilidade.** Schema 7, backup formato 4, migração 6 → 7, política não destrutiva e as correções das rodadas anteriores permanecem; a única chave nova é nativa e aditiva. Alternativa B inalterada.

### 10. Rodada 11: validação do registro, avisos por data na restauração e metadados irrecuperáveis

Escopo restrito (uso pessoal, offline, não crítico). Sem nova camada, sem novo mecanismo de persistência, **sem alteração de schema** (7) nem do backup (formato 4).

**Validação do registro nativo (`restauracoes_json`) — fail-closed.** Uma entrada só é válida se for objeto com `token` texto não vazio, `fase` texto conhecida e `g` inteiro >= 0. Entrada do escopo presente e inválida (nula, texto, lista, `{}`, token vazio/ausente/não texto, `g` ausente/texto/negativo/decimal, fase desconhecida) **bloqueia** o escopo (antes: valor não-objeto era lido como "sem restauração" e token/`g` inválidos com `fase = PUBLICANDO` liberavam a publicação), é reportada como `estadoIncerto` por todas as operações do protocolo e **nunca é sobrescrita nem removida**. Entrada inválida de **outro** escopo não bloqueia este escopo (a chave é por escopo) e é preservada em regravações. JSON ilegível (raiz não-objeto, truncado, vazio) bloqueia todos os escopos. Tokens vazios/ou inválidos nunca são sucesso (`tokenInvalido`).

**Avisos por data x bloqueio.** A reconstrução pós-restauração limpava todas as alocações do escopo (cancelava o alarme nativo, inclusive o **retido** durante o bloqueio, e apagava a linha). Um aviso por data que vencia entre o início do bloqueio e a preparação era perdido (a reconciliação só agenda datas futuras). Agora a limpeza distingue:

| Situação após a restauração | Critério | Tratamento |
|---|---|---|
| **Preservada** | linha de data não entregue, vencida (`agendadaPara <= agora`), mesma `revisao_criterios` do lembrete ativo e não concluído (vigência não mudou) | **mantida** (linha e registro/alarme nativo, inclusive retido); a liberação a rearma uma única vez e ela é publicada; entrega confirmada marca `notificado*` |
| **Substituída** | revisão da linha diferente da vigente (a restauração alterou a vigência) | descartada como antes; vence-se pela nova vigência |
| **Nova** | sem linha de alocação | agendada somente se a data é futura |

O mesmo `agora` é usado na limpeza e nos agendamentos (nenhum aviso fica entre as duas avaliações). Avisos futuros preservados continuam recriados com identidade nova (invariante da rodada 10 mantido).

**Decisão — vencidos antes da restauração (importados/substituídos):** lembretes por data cuja data **já havia vencido antes** da restauração (vigência nova ou substituída) **não geram notificação retroativa automática**; continuam visíveis como vencidos na lista/cartão do aplicativo. Motivo: o aviso original não existiu nesta instalação, notificar em massa após cada restauração é ruído e a decisão é coerente com o comportamento anterior (só datas futuras). Por odômetro, o comportamento por km vencido permanece (publicação única após a liberação).

**Contador inesperado em `PUBLICANDO`.** Só a transação de restauração incrementa `geracao_restauracao` (+1, com CAS), e enquanto existe registro nativo nenhuma outra restauração inicia (`jaExistente`; no mesmo processo a fila serializa). Importações, migrações e demais operações normais não o alteram. Logo, um contador fora de `g`/`g+1` em `PUBLICANDO` **não é alcançável por operações normais e suportadas**; exige escritor externo ou violação de invariante já protegida. Tratado como **risco residual**: a publicação já está liberada (nada é retido), o registro é preservado, nova restauração é recusada (`restauracaoPendente`) e o diagnóstico `contadorInesperado` é exposto — sem nova arquitetura.

**Corrupção irrecuperável dos metadados técnicos.** Comportamento seguro mantido (bloqueado, nada publicado, nada apagado). Diagnóstico: `obterRestauracao` devolve `diagnostico` ∈ {`nenhuma`, `preparada`, `confirmada`, `publicando`, `registroIlegivel`, `entradaMalformada`, `divergenciaMemoriaDisco`}; o Dart acrescenta `contadorInesperado`, e `FalhaProtocoloRestauracao.diagnostico` (visível em `toString`) o carrega quando a restauração é recusada. Sem dados pessoais. **Limitação:** não há reparo automático; o dado corrompido é preservado para análise. **Limpar os dados do aplicativo não é recuperação aceitável** (apagaria os dados do usuário); a intervenção é manual/assistida a partir do diagnóstico (ex.: corrigir ou remover somente a chave técnica `restauracoes_json` do escopo afetado, com backup prévio). Os dados dos veículos/lembretes no Drift nunca são tocados por esta condição.
