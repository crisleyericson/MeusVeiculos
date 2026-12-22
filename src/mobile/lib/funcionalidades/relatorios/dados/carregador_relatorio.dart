import '../../veiculos/dominio/manutencoes.dart';
import '../../veiculos/dominio/registros.dart';
import '../../veiculos/dados/manutencoes_locais.dart';
import '../../veiculos/dados/registros_locais.dart';
import '../dominio/indicadores.dart';

/// Leitura dos registros para os relatórios. Compõe os repositórios
/// existentes, que já excluem registros apagados e respeitam o escopo da
/// conta. Nunca grava.
class CarregadorRelatorio {
  CarregadorRelatorio(this._registros)
    : _manutencoes = ManutencoesLocais(_registros);

  final RegistrosLocais _registros;
  final ManutencoesLocais _manutencoes;

  Future<DadosRelatorio> veiculo(String id) async => DadosRelatorio(
    abastecimentos: await _registros.listarAbastecimentos(id),
    leituras: await _registros.listarLeituras(id),
    manutencoes: await _manutencoes.listar(id),
  );

  /// Só abastecimentos e manutenções: leituras de odômetro de veículos
  /// diferentes não se somam.
  Future<DadosRelatorio> todos(Iterable<String> ids) async {
    final abastecimentos = <Abastecimento>[];
    final manutencoes = <Manutencao>[];
    for (final id in ids) {
      abastecimentos.addAll(await _registros.listarAbastecimentos(id));
      manutencoes.addAll(await _manutencoes.listar(id));
    }
    return DadosRelatorio(
      abastecimentos: abastecimentos,
      manutencoes: manutencoes,
    );
  }
}
