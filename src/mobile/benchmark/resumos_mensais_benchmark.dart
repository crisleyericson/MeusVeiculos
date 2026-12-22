// Benchmark NÃO bloqueante do cálculo dos resumos mensais do Início.
//
// Não faz parte da suíte (`flutter test`) e não afirma nada sobre tempo: só
// verifica que as duas implementações dão o mesmo resultado e imprime as
// medições. Executar manualmente:
//
//   flutter test benchmark/resumos_mensais_benchmark.dart
//
// Os números dependem da máquina e do momento; trate-os como indicativos.
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/inicio/dominio/consumo.dart';
import 'package:meus_veiculos/funcionalidades/inicio/dominio/historico.dart';
import 'package:meus_veiculos/funcionalidades/relatorios/dominio/distancia.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/registros.dart';

import '../test/funcionalidades/relatorios/revisao_incremental_test.dart'
    show historicoExtenso;

/// Distância como no commit 990eaa8: as leituras já chegam ordenadas (uma
/// única ordenação), mas cada mês ainda percorre o histórico inteiro para
/// separar "antes" e "dentro".
DistanciaPeriodo _distanciaVarrendo(
  List<Leitura> ordenadas,
  DateTime inicio,
  DateTime fimExclusivo,
) {
  final antes = [
    for (final l in ordenadas)
      if (l.dataHora.isBefore(inicio)) l,
  ];
  final dentro = [
    for (final l in ordenadas)
      if (!l.dataHora.isBefore(inicio) && l.dataHora.isBefore(fimExclusivo)) l,
  ];
  int anterior;
  Iterable<Leitura> seguintes;
  if (antes.isNotEmpty) {
    if (dentro.isEmpty) return DistanciaPeriodo.indisponivel;
    anterior = antes.last.km;
    seguintes = dentro;
  } else {
    if (dentro.length < 2) return DistanciaPeriodo.indisponivel;
    anterior = dentro.first.km;
    seguintes = dentro.skip(1);
  }
  var soma = 0;
  var ajustes = 0;
  for (final l in seguintes) {
    final corrige = l.motivoCorrecao != null && l.km != anterior;
    if (corrige || l.km < anterior) {
      ajustes++;
    } else {
      soma += l.km - anterior;
    }
    anterior = l.km;
  }
  return DistanciaPeriodo(km: soma, ajustes: ajustes);
}

/// `resumosMensais` como no commit 990eaa8: ordena uma vez, mas varre as
/// leituras e os intervalos para cada mês.
List<(int, int, int?, int?, bool, int?)> _resumosAnteriores(
  List<Abastecimento> abastecimentos,
  List<Leitura> leituras,
) {
  final porMes = <int, List<Abastecimento>>{};
  int chave(DateTime d) => d.year * 12 + d.month - 1;
  for (final a in abastecimentos) {
    porMes.putIfAbsent(chave(a.dataHora), () => []).add(a);
  }
  for (final l in leituras) {
    porMes.putIfAbsent(chave(l.dataHora), () => []);
  }
  final intervalos = intervalosDeConsumo(abastecimentos);
  final ordenadas = ordenarLeiturasCronologicamente(leituras);
  final chaves = porMes.keys.toList()..sort((a, b) => b.compareTo(a));
  return [
    for (final k in chaves)
      () {
        final ano = k ~/ 12;
        final mes = k % 12 + 1;
        final d = _distanciaVarrendo(
          ordenadas,
          DateTime(ano, mes),
          DateTime(ano, mes + 1),
        );
        final doMes = porMes[k]!;
        final c = ResumoConsumo.de(
          intervalos.where((i) => chave(i.fim.dataHora) == k),
        );
        return (
          ano,
          mes,
          doMes.isEmpty
              ? null
              : doMes.fold<int>(0, (s, a) => s + a.totalCentavos),
          d.km != null && d.km! > 0 ? d.km : null,
          d.estimada,
          c?.kmPorLitroDecimos,
        );
      }(),
  ];
}

List<(int, int, int?, int?, bool, int?)> _resumosAtuais(
  List<Abastecimento> abastecimentos,
  List<Leitura> leituras,
) => [
  for (final r in resumosMensais(abastecimentos, leituras))
    (
      r.ano,
      r.mes,
      r.gastoCentavos,
      r.distanciaKm,
      r.distanciaEstimada,
      r.consumo?.kmPorLitroDecimos,
    ),
];

double _medianaMs(List<int> micros) {
  final s = [...micros]..sort();
  final m = s.length ~/ 2;
  final v = s.length.isOdd ? s[m].toDouble() : (s[m - 1] + s[m]) / 2;
  return v / 1000;
}

void main() {
  const repeticoes = 15;
  for (final anos in [5, 25, 60]) {
    test('resumosMensais: $anos anos de histórico (mesmos dados)', () {
      final h = historicoExtenso(anos, 5);
      // Mesmos dados e a mesma ordem de chegada para as duas implementações.
      expect(
        _resumosAtuais(h.abast, h.leituras),
        _resumosAnteriores(h.abast, h.leituras),
      );

      // Aquecimento e execução alternada, para não favorecer a ordem.
      _resumosAnteriores(h.abast, h.leituras);
      _resumosAtuais(h.abast, h.leituras);
      final anterior = <int>[];
      final atual = <int>[];
      for (var i = 0; i < repeticoes; i++) {
        final a = Stopwatch()..start();
        _resumosAnteriores(h.abast, h.leituras);
        a.stop();
        anterior.add(a.elapsedMicroseconds);
        final b = Stopwatch()..start();
        _resumosAtuais(h.abast, h.leituras);
        b.stop();
        atual.add(b.elapsedMicroseconds);
      }
      final ma = _medianaMs(anterior);
      final mb = _medianaMs(atual);
      // ignore: avoid_print
      print(
        'BENCHMARK $anos anos: ${h.leituras.length} leituras, '
        '${h.abast.length} abastecimentos, ${repeticoes}x | '
        '990eaa8 (ordena 1x, varre por mês): mediana ${ma.toStringAsFixed(2)} ms | '
        'atual (busca binária + agrupamento): mediana ${mb.toStringAsFixed(2)} ms | '
        'razão ${(ma / mb).toStringAsFixed(1)}x (indicativo)',
      );
    });
  }
}
