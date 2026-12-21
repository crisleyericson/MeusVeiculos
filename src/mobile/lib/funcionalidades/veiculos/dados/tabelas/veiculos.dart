import 'package:drift/drift.dart';

/// Tabela local dos veiculos cadastrados pelo usuario.
///
/// Mantida isolada em `nucleo/armazenamento` via composicao: nenhuma camada
/// de UI deve importar este arquivo diretamente (ver ARCHITECTURE.md).
///
/// O identificador (`id`) e opaco e estavel: nao e um inteiro sequencial
/// exposto, e sim um valor textual gerado pela aplicacao (ver D-02 em
/// 01-CONTEXT.md). Os demais campos de cadastro completo (placa, marca,
/// modelo, etc.) pertencem a fases futuras (VEIC-*) e nao sao antecipados
/// aqui.
class Veiculos extends Table {
  TextColumn get id => text()();

  TextColumn get issuer => text().nullable()();

  TextColumn get subject => text().nullable()();

  BoolColumn get ativo => boolean().withDefault(const Constant(true))();

  BoolColumn get principal => boolean().withDefault(const Constant(false))();

  DateTimeColumn get criadoEm => dateTime().withDefault(currentDateAndTime)();

  DateTimeColumn get atualizadoEm =>
      dateTime().withDefault(currentDateAndTime)();

  TextColumn get apelido => text().nullable()();

  TextColumn get marca => text().nullable()();

  TextColumn get modelo => text().nullable()();

  IntColumn get ano => integer().nullable()();

  IntColumn get odometroInicialKm => integer().nullable()();

  TextColumn get placaNormalizada => text().nullable()();

  TextColumn get tipo => text().nullable()();

  IntColumn get capacidadeTanqueMl => integer().nullable()();

  IntColumn get capacidadeGnvMilesimosM3 => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
