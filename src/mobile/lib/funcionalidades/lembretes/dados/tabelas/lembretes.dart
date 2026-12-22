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

  @override
  Set<Column> get primaryKey => {id};
}
