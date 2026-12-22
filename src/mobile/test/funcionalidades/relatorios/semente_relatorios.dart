import 'package:meus_veiculos/funcionalidades/veiculos/dados/manutencoes_locais.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/registros_locais.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/manutencoes.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/registros.dart';

/// Dados fictícios para testes e UAT: 14 abastecimentos de tanque cheio a
/// cada 15 dias (≈12 km/L), um deles atípico (40 km/L), e manutenções.
Future<void> popularVeiculoFicticio(
  RegistrosLocais registros,
  String veiculoId, {
  bool comAtipico = true,
}) async {
  await registros.ajustarDataLeituraInicial(veiculoId, DateTime(2026, 1, 1));
  final manutencoes = ManutencoesLocais(registros);
  var km = 10000;
  for (var i = 0; i < 14; i++) {
    final data = DateTime(2026, 6, 5 + i * 15, 10);
    final atipico = comAtipico && i == 9;
    km += atipico ? 700 : 400;
    final milesimos = atipico ? 17500 : 33333;
    await registros.salvarAbastecimento(
      veiculoId,
      DadosAbastecimento(
        dataHora: data,
        km: km,
        combustivel: Combustivel.gasolinaComum,
        quantidadeMilesimos: milesimos,
        precoMilesimos: 5899,
        totalCentavos: (milesimos * 5899 / 10000).round(),
        tanqueCheio: true,
      ),
    );
    if (i % 3 == 1) {
      await manutencoes.salvar(
        veiculoId,
        DadosManutencao(
          dataHora: data.add(const Duration(days: 1)),
          km: km + 10,
          tipo: TipoManutencao.preventiva,
          categoria: i % 2 == 0
              ? CategoriaManutencao.oleo
              : CategoriaManutencao.pneus,
          totalCentavos: 18000 + i * 1000,
        ),
      );
    }
  }
}
