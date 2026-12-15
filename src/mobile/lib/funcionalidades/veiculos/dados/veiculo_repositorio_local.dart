import 'package:drift/drift.dart' show OrderingTerm, Value;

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
  Future<String> cadastrar(CadastroVeiculo cadastro) async {
    final id = gerarIdOpaco();
    try {
      await _banco.into(_banco.veiculos).insert(
          VeiculosCompanion.insert(
            id: id,
            apelido: Value(cadastro.apelido),
            marca: Value(cadastro.marca),
            modelo: Value(cadastro.modelo),
            ano: Value(cadastro.ano),
            odometroInicialKm: Value(cadastro.odometroInicialKm),
            placaNormalizada: Value(cadastro.placaNormalizada),
          ),
        );
    } catch (e) {
      if (e.toString().contains('veiculos.placa_normalizada') ||
          e.toString().contains('veiculos_placa_normalizada_unica')) {
        throw PlacaDuplicada();
      }
      rethrow;
    }
    return id;
  }

  @override
  Future<List<Veiculo>> listarAtivos() async {
    final consulta = _banco.select(_banco.veiculos)
      ..where((t) => t.ativo.equals(true))
      ..orderBy([
        (t) => OrderingTerm.asc(t.apelido),
        (t) => OrderingTerm.asc(t.id),
      ]);
    final linhas = await consulta.get();
    return [
      for (final linha in linhas)
        Veiculo(
          id: linha.id,
          ativo: linha.ativo,
          principal: linha.principal,
          apelido: linha.apelido,
          marca: linha.marca,
          modelo: linha.modelo,
          ano: linha.ano,
          odometroInicialKm: linha.odometroInicialKm,
          placaNormalizada: linha.placaNormalizada,
        ),
    ];
  }
}
