import '../../inicio/dominio/consumo.dart';

/// Mínimo de intervalos válidos do veículo para sinalizar atípicos (R8).
const minimoIntervalosParaAtipicos = 5;

double kmPorLitro(IntervaloConsumo i) =>
    i.distanciaKm / (i.litrosMilesimos / 1000);

/// Sinalização de possíveis consumos atípicos: estritamente fora de 50%–200%
/// da mediana do próprio veículo. Só sinaliza; não classifica como erro nem
/// altera registros.
class AnaliseAtipicos {
  AnaliseAtipicos._(this.medianaKmPorLitro, this._atipicos);

  factory AnaliseAtipicos.de(List<IntervaloConsumo> historico) {
    if (historico.length < minimoIntervalosParaAtipicos) {
      return AnaliseAtipicos._(null, const {});
    }
    final valores = historico.map(kmPorLitro).toList()..sort();
    final m = valores.length ~/ 2;
    final mediana = valores.length.isOdd
        ? valores[m]
        : (valores[m - 1] + valores[m]) / 2;
    return AnaliseAtipicos._(mediana, {
      for (final i in historico)
        if (kmPorLitro(i) < mediana * 0.5 || kmPorLitro(i) > mediana * 2) i,
    });
  }

  /// Nula quando há menos de [minimoIntervalosParaAtipicos] intervalos.
  final double? medianaKmPorLitro;
  final Set<IntervaloConsumo> _atipicos;

  bool atipico(IntervaloConsumo i) => _atipicos.contains(i);

  int get quantidade => _atipicos.length;

  /// Média alternativa ponderada (Σ km ÷ Σ L) sem os atípicos.
  ResumoConsumo? semAtipicos(Iterable<IntervaloConsumo> intervalos) =>
      ResumoConsumo.de(intervalos.where((i) => !atipico(i)));
}
