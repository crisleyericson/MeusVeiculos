import 'package:drift/drift.dart';

/// Tabela de lembretes e vencimentos por veículo (schema 7).
/// Segue o mesmo escopo de conta (`issuer`/`subject`) e exclusão lógica
/// (`excluidoEm`) das demais tabelas da garagem.
@DataClassName('LembreteLinha')
class Lembretes extends Table {
  TextColumn get id => text()();

  TextColumn get issuer => text().nullable()();

  TextColumn get subject => text().nullable()();

  DateTimeColumn get criadoEm => dateTime().withDefault(currentDateAndTime)();

  DateTimeColumn get atualizadoEm =>
      dateTime().withDefault(currentDateAndTime)();

  DateTimeColumn get excluidoEm => dateTime().nullable()();

  TextColumn get veiculoId => text()();

  TextColumn get titulo => text()();

  TextColumn get observacao => text().nullable()();

  /// Data civil alvo normalizada para 00:00:00 (ou nula se somente por km).
  DateTimeColumn get dataAlvo => dateTime().nullable()();

  /// Horário de notificação para critérios de data em minutos desde 00:00 (0..1439).
  IntColumn get horaNotificacaoMinutos =>
      integer().withDefault(const Constant(480))();

  IntColumn get odometroAlvoKm => integer().nullable()();

  /// Antecedência individual em dias (nula = desabilitada).
  IntColumn get antecedenciaDias => integer().nullable()();

  /// Antecedência individual em km (nula = desabilitada).
  IntColumn get antecedenciaKm => integer().nullable()();

  IntColumn get recorrenciaDias => integer().nullable()();

  IntColumn get recorrenciaMeses => integer().nullable()();

  IntColumn get recorrenciaKm => integer().nullable()();

  TextColumn get categoriaManutencao => text().nullable()();

  TextColumn get manutencaoOrigemId => text().nullable()();

  TextColumn get manutencaoConclusaoId => text().nullable()();

  /// Aponta para o lembrete concluído que gerou este sucessor recorrente.
  TextColumn get lembreteOrigemId => text().nullable()();

  DateTimeColumn get concluidoEm => dateTime().nullable()();

  IntColumn get odometroConclusaoKm => integer().nullable()();

  /// Marcadores anti-duplicidade de notificações por odômetro (L3).
  DateTimeColumn get notificadoProximoEm => dateTime().nullable()();

  DateTimeColumn get notificadoVencidoEm => dateTime().nullable()();

  /// Revisão persistente de vigência do lembrete (metadado técnico local, não
  /// exportado em backup). Monotônica e nunca reutilizada: incrementa a cada
  /// mudança efetiva de critérios (data, hora, km, antecedências), conclusão,
  /// exclusão ou reativação. Entregas, agendamentos e marcações `notificado*`
  /// só valem para a revisão em que foram criados (A → B → A gera 3 revisões).
  IntColumn get revisaoCriterios => integer().withDefault(const Constant(1))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Alocação persistente de identificadores de notificações locais (schema 7).
/// Estado estritamente local do dispositivo (não exportado em backup):
/// garante unicidade de ID positivo por `(conta, lembrete, critério, estágio)`
/// e permite reconciliação individual sem `cancelAll` indiscriminado.
@DataClassName('NotificacaoLembreteLinha')
class NotificacoesLembretes extends Table {
  /// ID único persistente gerado pelo SQLite (`INTEGER PRIMARY KEY AUTOINCREMENT`).
  IntColumn get id => integer().autoIncrement()();

  /// Chave de escopo de conta (`''` para garagem local; `'$issuer\u001f$subject'` para conta).
  TextColumn get escopoConta => text()();

  TextColumn get lembreteId => text()();

  /// Critério que originou a notificação: `'data'` ou `'odometro'`.
  TextColumn get criterio => text()();

  /// Estágio do aviso: `'proximo'` ou `'vencido'`.
  TextColumn get estagio => text()();

  /// Instante agendado (para critério `'data'`; nulo para disparo imediato por odômetro).
  DateTimeColumn get agendadaPara => dateTime().nullable()();

  /// Identificador IANA usado ao agendar (ex.: `'America/Sao_Paulo'`).
  TextColumn get fusoHorario => text().nullable()();

  /// Offset UTC em minutos no momento do agendamento (detecta mudança de relógio/DST).
  IntColumn get offsetMinutos => integer().nullable()();

  /// Revisão dos critérios (`lembretes.revisao_criterios`) vigente quando a
  /// alocação foi criada. Nula ou diferente da revisão vigente = obsoleta.
  IntColumn get revisaoCriterios => integer().nullable()();

  /// Título e corpo agendados para detectar edição sem reagendar o que não mudou.
  TextColumn get titulo => text().nullable()();

  TextColumn get corpo => text().nullable()();

  /// Preenchido quando entregue imediatamente por odômetro ou já disparado.
  DateTimeColumn get entregueEm => dateTime().nullable()();
}

/// Estado transacional local por escopo de conta para notificações (schema 7).
/// Estritamente local do dispositivo (não exportado em backup):
/// - [escopoOpaco]: identificador local opaco aleatório enviado à camada nativa
///   Android (`SharedPreferences` e `PendingIntent`), evitando armazenar
///   `issuer`/`subject` fora do banco local.
/// - [geracaoRestauracao]: incrementada atomicamente na mesma transação que
///   confirma uma restauração de backup, eliminando a janela entre commit e
///   callback de reconciliação.
/// - [geracaoReconciliada]: avançada somente quando a reconstrução pós-
///   restauração conclui integralmente sem falhas.
@DataClassName('EstadoNotificacoesEscopoLinha')
class EstadoNotificacoesEscopo extends Table {
  TextColumn get escopoConta => text()();

  TextColumn get escopoOpaco => text()();

  IntColumn get geracaoRestauracao =>
      integer().withDefault(const Constant(0))();

  IntColumn get geracaoReconciliada =>
      integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {escopoConta};
}
