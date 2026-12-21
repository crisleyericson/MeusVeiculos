import '../../veiculos/dominio/registros.dart';

/// Distância e litros entre dois abastecimentos de tanque cheio consecutivos.
class IntervaloConsumo {
  const IntervaloConsumo({
    required this.fim,
    required this.distanciaKm,
    required this.litrosMilesimos,
  });

  /// Abastecimento de tanque cheio que fecha o intervalo.
  final Abastecimento fim;
  final int distanciaKm;

  /// Litros abastecidos depois do tanque cheio anterior, até [fim] inclusive.
  final int litrosMilesimos;
}

/// Intervalos válidos, na ordem do tempo (D-1: tanque cheio a tanque cheio).
///
/// - O primeiro tanque cheio só estabelece a referência.
/// - Parciais entre dois tanques cheios acumulam litros.
/// - Um abastecimento marcado como "esqueci o anterior" invalida o intervalo
///   em que cai; o tanque cheio seguinte vira a nova referência.
/// - Intervalos com GNV (m³) não entram: a unidade difere de litros.
/// - Intervalos sem distância positiva são descartados.
List<IntervaloConsumo> intervalosDeConsumo(Iterable<Abastecimento> todos) {
  final ordenados = todos.toList()
    ..sort((a, b) {
      final porData = a.dataHora.compareTo(b.dataHora);
      return porData != 0 ? porData : a.km.compareTo(b.km);
    });
  final intervalos = <IntervaloConsumo>[];
  int? referencia;
  var litros = 0;
  var valido = true;
  for (final a in ordenados) {
    if (referencia == null) {
      if (a.tanqueCheio) {
        referencia = a.km;
        litros = 0;
        valido = true;
      }
      continue;
    }
    litros += a.quantidadeMilesimos;
    // GNV é medido em m³: misturar com litros falsearia o km/L.
    if (a.esqueceuAnterior || a.combustivel == Combustivel.gnv) valido = false;
    if (!a.tanqueCheio) continue;
    if (valido && a.km > referencia && litros > 0) {
      intervalos.add(
        IntervaloConsumo(
          fim: a,
          distanciaKm: a.km - referencia,
          litrosMilesimos: litros,
        ),
      );
    }
    referencia = a.km;
    litros = 0;
    valido = true;
  }
  return intervalos;
}

/// Médias de um conjunto de intervalos válidos.
class ResumoConsumo {
  const ResumoConsumo._(
    this.distanciaKm,
    this.litrosMilesimos,
    this.intervalos,
  );

  /// Nulo quando não há intervalo válido.
  static ResumoConsumo? de(Iterable<IntervaloConsumo> intervalos) {
    final lista = intervalos.toList();
    if (lista.isEmpty) return null;
    return ResumoConsumo._(
      lista.fold(0, (s, i) => s + i.distanciaKm),
      lista.fold(0, (s, i) => s + i.litrosMilesimos),
      lista.length,
    );
  }

  final int distanciaKm;
  final int litrosMilesimos;
  final int intervalos;

  /// Consumo médio em décimos de km/L: distância total ÷ litros totais.
  int get kmPorLitroDecimos => _dividir(distanciaKm * 10000, litrosMilesimos);

  /// Autonomia estimada em km: consumo médio × capacidade do tanque.
  int autonomiaEstimadaKm(int capacidadeMl) =>
      _dividir(distanciaKm * capacidadeMl, litrosMilesimos);

  /// Distância real média entre abastecimentos completos, em km.
  int get distanciaMediaEntreCompletosKm => _dividir(distanciaKm, intervalos);

  static int _dividir(int numerador, int denominador) =>
      (numerador + denominador ~/ 2) ~/ denominador;
}
