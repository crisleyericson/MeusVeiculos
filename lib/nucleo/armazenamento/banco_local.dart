import 'dart:math';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

import '../../funcionalidades/veiculos/dados/tabelas/veiculos.dart';

part 'banco_local.g.dart';

/// Gera um identificador opaco e estavel para um registro local.
///
/// Nao e sequencial nem reversivel para um indice de insercao: combina o
/// instante atual com bytes aleatorios (ver D-02 em 01-CONTEXT.md). Usa
/// apenas `dart:math`, sem dependencia externa adicional.
String gerarIdOpaco() {
  final agora = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
  final aleatorio = Random.secure().nextInt(1 << 32).toRadixString(36);
  return '$agora-$aleatorio';
}

QueryExecutor _abrirConexaoLocal() {
  return driftDatabase(
    name: 'meus_veiculos',
    native: DriftNativeOptions(databaseDirectory: getApplicationSupportDirectory),
  );
}

/// Banco de dados local (SQLite via Drift) do aplicativo.
///
/// Aberto exclusivamente atraves do helper `drift_flutter`, que resolve o
/// diretorio privado de dados da plataforma (nunca um caminho fixo ou a
/// pasta do projeto). Nenhuma camada de UI deve importar este arquivo
/// diretamente; a composicao acontece no bootstrap (`lib/main.dart`).
///
/// `schemaVersion` permanece em 1: esta e a primeira versao de producao,
/// sem historico anterior inventado (D-06). O mecanismo de migracao em si
/// e exercitado por uma fixture sintetica isolada em testes, nunca por um
/// upgrade forjado aqui.
@DriftDatabase(tables: [Veiculos])
class BancoLocal extends _$BancoLocal {
  BancoLocal() : super(_abrirConexaoLocal());

  BancoLocal.comExecutor(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) => m.createAll(),
      );

  /// Insere um veiculo minimo (usado pelos testes de durabilidade) e
  /// devolve o id opaco gerado. Nao representa o contrato de repositorio
  /// completo (FUND-03), que e definido em outro plano.
  Future<String> inserirVeiculo() async {
    final id = gerarIdOpaco();
    await into(veiculos).insert(VeiculosCompanion.insert(id: id));
    return id;
  }

  Future<Veiculo?> buscarVeiculoPorId(String id) {
    return (select(veiculos)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
  }
}
