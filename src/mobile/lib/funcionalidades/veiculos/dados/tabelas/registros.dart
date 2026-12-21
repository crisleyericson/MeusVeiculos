import 'package:drift/drift.dart';

/// Colunas comuns dos registros ligados à garagem (schema 4). O escopo segue o
/// de `veiculos` e a exclusão é reversível (`excluidoEm`).
mixin _Registro on Table {
  TextColumn get id => text()();

  TextColumn get issuer => text().nullable()();

  TextColumn get subject => text().nullable()();

  DateTimeColumn get criadoEm => dateTime().withDefault(currentDateAndTime)();

  DateTimeColumn get atualizadoEm =>
      dateTime().withDefault(currentDateAndTime)();

  DateTimeColumn get excluidoEm => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('CombustivelLinha')
class VeiculoCombustiveis extends Table with _Registro {
  TextColumn get veiculoId => text()();

  TextColumn get combustivel => text()();
}

@DataClassName('LeituraLinha')
class LeiturasOdometro extends Table with _Registro {
  TextColumn get veiculoId => text()();

  DateTimeColumn get dataHora => dateTime()();

  IntColumn get km => integer()();

  /// `inicial`, `avulsa` ou `abastecimento`.
  TextColumn get origem => text()();

  TextColumn get abastecimentoId => text().nullable()();

  TextColumn get motivoCorrecao => text().nullable()();

  TextColumn get observacao => text().nullable()();
}

@DataClassName('AbastecimentoLinha')
class Abastecimentos extends Table with _Registro {
  TextColumn get veiculoId => text()();

  DateTimeColumn get dataHora => dateTime()();

  TextColumn get combustivel => text()();

  IntColumn get quantidadeMilesimos => integer()();

  IntColumn get precoMilesimos => integer()();

  IntColumn get totalCentavos => integer()();

  BoolColumn get tanqueCheio => boolean()();

  /// Marcado quando a pessoa esqueceu de registrar o abastecimento anterior:
  /// o intervalo até este lançamento não entra no consumo (schema 5).
  BoolColumn get esqueceuAnterior =>
      boolean().withDefault(const Constant(false))();

  TextColumn get postoId => text().nullable()();

  TextColumn get observacao => text().nullable()();
}

@DataClassName('PostoLinha')
class Postos extends Table with _Registro {
  TextColumn get nome => text()();

  TextColumn get bandeira => text().nullable()();

  TextColumn get cidade => text().nullable()();

  BoolColumn get ativo => boolean().withDefault(const Constant(true))();
}
