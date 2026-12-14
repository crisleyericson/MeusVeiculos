import 'package:drift/drift.dart' show OrderingTerm;

import '../../../nucleo/armazenamento/banco_local.dart' hide Veiculo;
import '../dominio/veiculo.dart';
import '../dominio/veiculo_repositorio.dart';

/// Adaptador local do [VeiculoRepositorio] sobre Drift/SQLite.
///
/// Os tipos gerados pelo Drift ficam restritos a este arquivo; o contrato
/// devolve apenas entidades de dominio.
class VeiculoRepositorioLocal implements VeiculoRepositorio {
  VeiculoRepositorioLocal(this._banco);

  final BancoLocal _banco;

  @override
  Future<List<Veiculo>> listarAtivos() async {
    final consulta = _banco.select(_banco.veiculos)
      ..where((t) => t.ativo.equals(true))
      ..orderBy([(t) => OrderingTerm.asc(t.criadoEm)]);
    final linhas = await consulta.get();
    return [
      for (final linha in linhas)
        Veiculo(id: linha.id, ativo: linha.ativo, principal: linha.principal),
    ];
  }
}
