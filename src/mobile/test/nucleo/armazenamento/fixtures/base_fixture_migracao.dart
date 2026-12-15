import 'package:drift/drift.dart';

part 'base_fixture_migracao.g.dart';

/// Fixture sintetica e isolada para provar o mecanismo de migracao do
/// Drift (criar/versionar/preservar/reabrir), exigida pela Task 3 do plano
/// 01-01.
///
/// Esta classe e exclusiva de teste: nunca e importada por `lib/` e nunca
/// representa um historico real de producao. O banco local de producao
/// (`BancoLocal`, em `lib/nucleo/armazenamento/banco_local.dart`) permanece
/// em `schemaVersion = 1`, sem nenhuma versao anterior inventada (D-06 em
/// 01-CONTEXT.md). As versoes "anterior" e "seguinte" abaixo existem apenas
/// dentro desta fixture, para provar que a infraestrutura de migracao
/// funciona antes de uma primeira migracao real de producao ser necessaria.
class ItensFixtureMigracao extends Table {
  TextColumn get id => text()();

  TextColumn get descricao => text()();

  TextColumn get observacao => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(tables: [ItensFixtureMigracao])
class BaseFixtureMigracao extends _$BaseFixtureMigracao {
  BaseFixtureMigracao(super.executor);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) => m.createAll(),
        onUpgrade: (Migrator m, int from, int to) async {
          if (from < 2) {
            await m.addColumn(
              itensFixtureMigracao,
              itensFixtureMigracao.observacao,
            );
          }
        },
      );
}
