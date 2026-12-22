import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/inicio/dominio/consumo.dart';
import 'package:meus_veiculos/funcionalidades/inicio/dominio/historico.dart';
import 'package:meus_veiculos/funcionalidades/relatorios/apresentacao/relatorios_page.dart';
import 'package:meus_veiculos/funcionalidades/relatorios/dominio/distancia.dart';
import 'package:meus_veiculos/funcionalidades/relatorios/dominio/indicadores.dart';
import 'package:meus_veiculos/funcionalidades/relatorios/dominio/periodo.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/registros.dart';
import 'package:meus_veiculos/nucleo/formatacao/limites_data.dart';

import 'dominio_relatorios_test.dart' show abast, leitura, manut;

final _agora = DateTime(2026, 12, 22, 12);

// ---- Implementação de referência (a anterior, com varreduras completas) ----

DistanciaPeriodo _distanciaIngenua(
  Iterable<Leitura> leituras,
  DateTime inicio,
  DateTime fim,
) {
  final entrada = leituras.toList().reversed.toList();
  final ordem = List<int>.generate(entrada.length, (i) => i)
    ..sort((a, b) {
      final c = entrada[a].dataHora.compareTo(entrada[b].dataHora);
      return c != 0 ? c : a.compareTo(b);
    });
  final ordenadas = [for (final i in ordem) entrada[i]];
  final antes = [
    for (final l in ordenadas)
      if (l.dataHora.isBefore(inicio)) l,
  ];
  final dentro = [
    for (final l in ordenadas)
      if (!l.dataHora.isBefore(inicio) && l.dataHora.isBefore(fim)) l,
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

class _ResumoRef {
  _ResumoRef(this.ano, this.mes, this.gasto, this.km, this.estimada, this.cons);
  final int ano, mes;
  final int? gasto, km;
  final bool estimada;
  final int? cons;
  @override
  String toString() => '$ano-$mes $gasto $km $estimada $cons';
}

/// resumosMensais como era: distância e consumo varrendo tudo para cada mês.
List<_ResumoRef> _resumosIngenuos(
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
  final chaves = porMes.keys.toList()..sort((a, b) => b.compareTo(a));
  return [
    for (final k in chaves)
      () {
        final ano = k ~/ 12;
        final mes = k % 12 + 1;
        final d = _distanciaIngenua(
          leituras,
          DateTime(ano, mes),
          DateTime(ano, mes + 1),
        );
        final doMes = porMes[k]!;
        final c = ResumoConsumo.de(
          intervalos.where((i) => chave(i.fim.dataHora) == k),
        );
        return _ResumoRef(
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

/// Histórico fictício extenso: leituras com repetições, regressões e
/// correções; abastecimentos tanque cheio a cada ~3 dias.
({List<Abastecimento> abast, List<Leitura> leituras}) _historicoExtenso(
  int anos,
  int semente,
) {
  final r = Random(semente);
  final ab = <Abastecimento>[];
  final ls = <Leitura>[];
  var km = 1000;
  final inicio = DateTime(2026 - anos, 1, 1);
  final dias = anos * 365;
  for (var d = 0; d < dias; d += 1) {
    final data = DateTime(
      inicio.year,
      inicio.month,
      inicio.day + d,
      8 + r.nextInt(10),
    );
    final passo = r.nextInt(60);
    km += passo;
    final sorte = r.nextInt(100);
    if (sorte < 3) {
      ls.add(leitura(data, km - 500 - r.nextInt(100), correcao: 'ajuste'));
    } else if (sorte < 5) {
      ls.add(leitura(data, km - 10)); // regressão sem motivo
    } else if (sorte < 10) {
      ls.add(leitura(data, km));
      ls.add(leitura(data, km)); // repetida, mesma data
    } else {
      ls.add(leitura(data, km));
    }
    if (d % 3 == 0) ab.add(abast(data, km, 20 + r.nextInt(20), centavos: 9000));
  }
  // Como o repositório: do mais recente ao mais antigo.
  ls.sort((a, b) => b.dataHora.compareTo(a.dataHora));
  return (abast: ab, leituras: ls);
}

void main() {
  group('1. gráfico cobre o período inteiro', () {
    List<Abastecimento> mensais(int meses) => [
      for (var i = 0; i < meses; i++)
        abast(DateTime(2025, 1 + i, 10), 100 + i, 1, centavos: 10000 + i),
    ];

    test('personalizado de 18 meses: série completa e soma = total', () {
      final a = mensais(18);
      final m = [
        manut(DateTime(2025, 3, 3), 777),
        manut(DateTime(2026, 6, 30), 333),
      ];
      final p = Periodo.personalizado(
        DateTime(2025, 1, 1),
        DateTime(2026, 6, 30),
      );
      final r = montarRelatorio(
        DadosRelatorio(abastecimentos: a, manutencoes: m),
        p,
        _agora,
      );
      expect(r.serie, hasLength(18));
      expect((r.serie.first.ano, r.serie.first.mes), (2025, 1));
      expect((r.serie.last.ano, r.serie.last.mes), (2026, 6));
      expect(
        r.serie.fold<int>(0, (s, g) => s + g.totalCentavos),
        r.atual.gastos.totalCentavos,
      );
    });

    test('personalizado de 30 meses com meses parciais nas pontas', () {
      final a = [
        abast(DateTime(2024, 1, 5), 1, 1, centavos: 1000), // fora
        for (var i = 0; i < 30; i++)
          abast(DateTime(2024, 2 + i, 15), 10 + i, 1, centavos: 2000),
        abast(DateTime(2026, 9, 1), 99, 1, centavos: 5000), // fora
      ];
      final p = Periodo.personalizado(
        DateTime(2024, 1, 10),
        DateTime(2026, 8, 31),
      );
      final r = montarRelatorio(DadosRelatorio(abastecimentos: a), p, _agora);
      expect(r.serie, hasLength(30));
      expect(r.atual.gastos.totalCentavos, 60000);
      expect(r.serie.fold<int>(0, (s, g) => s + g.totalCentavos), 60000);
    });

    test('tudo também não trunca em 12 meses', () {
      final a = mensais(24);
      final r = montarRelatorio(
        DadosRelatorio(abastecimentos: a),
        Periodo.tudo(),
        _agora,
      );
      expect(r.serie, hasLength(24));
      expect(
        r.serie.fold<int>(0, (s, g) => s + g.totalCentavos),
        r.atual.gastos.totalCentavos,
      );
    });

    test('meses sem gasto entre registros aparecem com zero', () {
      final a = [
        abast(DateTime(2024, 1, 10), 1, 1, centavos: 100),
        abast(DateTime(2026, 3, 10), 2, 1, centavos: 200),
      ];
      final r = montarRelatorio(
        DadosRelatorio(abastecimentos: a),
        Periodo.tudo(),
        _agora,
      );
      expect(r.serie, hasLength(27));
      expect(r.serie[1].totalCentavos, 0);
    });
  });

  group('2. limite de datas 1990', () {
    test('o limite é único e igual ao dos formulários', () {
      expect(primeiraDataPermitida, DateTime(1990));
    });

    test('registros anteriores a 2000 entram em personalizado e em tudo', () {
      final a = [
        abast(DateTime(1995, 6, 10), 100, 10, centavos: 5000),
        abast(DateTime(1995, 7, 10), 400, 10, centavos: 6000),
      ];
      final ls = [
        leitura(DateTime(1995, 7, 10), 400),
        leitura(DateTime(1995, 6, 10), 100),
      ];
      final dados = DadosRelatorio(abastecimentos: a, leituras: ls);
      final pers = montarRelatorio(
        dados,
        Periodo.personalizado(DateTime(1995, 6, 1), DateTime(1995, 12, 31)),
        _agora,
      );
      expect(pers.atual.gastos.totalCentavos, 11000);
      expect(pers.atual.distancia.km, 300);
      expect(pers.serie, hasLength(2));
      final tudo = montarRelatorio(dados, Periodo.tudo(), _agora);
      expect(tudo.atual.gastos.totalCentavos, 11000);
      final resumo = resumosMensais(a, ls);
      expect(resumo.map((x) => x.ano), everyElement(1995));
    });

    test('seletor: Tudo e períodos antigos ficam dentro de 1990–hoje', () {
      final tudo = intervaloInicialSeletor(Periodo.tudo(), _agora);
      expect(tudo.start.isBefore(primeiraDataPermitida), isFalse);
      expect(tudo.end.isAfter(DateTime(2026, 12, 22)), isFalse);
      final antigo = intervaloInicialSeletor(
        Periodo.personalizado(DateTime(1995, 3, 1), DateTime(1995, 3, 31)),
        _agora,
      );
      expect(antigo.start, DateTime(1995, 3, 1));
      expect(antigo.end, DateTime(1995, 3, 31));
      final anterior1990 = intervaloInicialSeletor(
        Periodo.personalizado(DateTime(1985, 1, 1), DateTime(1992, 1, 1)),
        _agora,
      );
      expect(anterior1990.start, primeiraDataPermitida);
    });
  });

  group('3. ignorar atípicos por período', () {
    // Jan–Jun/2026 a 12 km/L, junho com 100 km/L (atípico), depois 12 km/L.
    List<Abastecimento> serie() {
      const kms = [1000, 1120, 1240, 1360, 1480, 2480, 2600, 2720];
      return [
        for (var i = 0; i < kms.length; i++)
          abast(DateTime(2026, 1 + i, 5), kms[i], 10),
      ];
    }

    Relatorio rel(int mes, {required bool ignorar}) => montarRelatorio(
      DadosRelatorio(abastecimentos: serie()),
      Periodo.mensal(2026, mes),
      _agora,
      ignorarAtipicos: ignorar,
    );

    test('só a referência tem atípicos: filtro aplica na referência', () {
      final padrao = rel(7, ignorar: false);
      expect(padrao.consumoReferenciaExibido!.kmPorLitroDecimos, 1000);
      final r = rel(7, ignorar: true);
      expect(r.atual.temAtipicos, isFalse);
      expect(r.referencia!.temAtipicos, isTrue);
      expect(r.consumoExibido!.kmPorLitroDecimos, 120);
      // Referência só tinha o atípico: nada restou, comparativo indisponível.
      expect(r.consumoReferenciaExibido, isNull);
    });

    test('só o período atual tem atípicos', () {
      final r = rel(6, ignorar: true);
      expect(r.atual.temAtipicos, isTrue);
      expect(r.consumoExibido, isNull); // só o atípico
      expect(r.referencia!.temAtipicos, isFalse);
      expect(r.consumoReferenciaExibido!.kmPorLitroDecimos, 120);
    });

    test('nenhum dos dois tem atípicos: filtro não muda nada', () {
      final r = rel(8, ignorar: true);
      expect(r.atual.temAtipicos, isFalse);
      expect(r.referencia!.temAtipicos, isFalse);
      expect(r.consumoExibido, same(r.atual.consumo));
      expect(r.consumoReferenciaExibido, same(r.referencia!.consumo));
    });

    test('trocar de período com o filtro ativo reavalia cada lado', () {
      final estados = [
        for (final m in [5, 6, 7, 8])
          () {
            final r = rel(m, ignorar: true);
            return (
              r.consumoExibido?.kmPorLitroDecimos,
              r.consumoReferenciaExibido?.kmPorLitroDecimos,
            );
          }(),
      ];
      expect(estados, [(120, 120), (null, 120), (120, null), (120, 120)]);
    });
  });

  group('4. desempenho do cálculo mensal', () {
    test('distância equivalente à implementação anterior (aleatório)', () {
      final h = _historicoExtenso(3, 7);
      final r = Random(3);
      for (var i = 0; i < 300; i++) {
        final ini = DateTime(2023, 1, 1 + r.nextInt(1000), r.nextInt(24));
        final fim = ini.add(Duration(hours: 1 + r.nextInt(24 * 120)));
        final a = _distanciaIngenua(h.leituras, ini, fim);
        final b = calcularDistancia(h.leituras, ini, fim);
        expect(b.km, a.km, reason: '$ini – $fim');
        expect(b.ajustes, a.ajustes);
      }
      // Limites exatos: leitura no instante de início e de fim.
      final ls = [
        leitura(DateTime(2026, 4, 1), 1500),
        leitura(DateTime(2026, 3, 31, 23, 59), 1400),
        leitura(DateTime(2026, 3, 1), 1000),
      ];
      for (final (i, f) in [
        (DateTime(2026, 3), DateTime(2026, 4)),
        (DateTime(2026, 4), DateTime(2026, 5)),
        (DateTime(2026, 3, 31, 23, 59), DateTime(2026, 4, 1)),
      ]) {
        expect(calcularDistancia(ls, i, f).km, _distanciaIngenua(ls, i, f).km);
      }
    });

    test(
      'resumosMensais igual à implementação anterior em histórico extenso',
      () {
        final h = _historicoExtenso(8, 11);
        final novo = resumosMensais(h.abast, h.leituras);
        final ref = _resumosIngenuos(h.abast, h.leituras);
        expect(novo, hasLength(ref.length));
        for (var i = 0; i < ref.length; i++) {
          final n = novo[i];
          final e = ref[i];
          expect(
            (
              n.ano,
              n.mes,
              n.gastoCentavos,
              n.distanciaKm,
              n.distanciaEstimada,
              n.consumo?.kmPorLitroDecimos,
            ),
            (e.ano, e.mes, e.gasto, e.km, e.estimada, e.cons),
            reason: 'mês ${e.ano}-${e.mes}',
          );
        }
      },
    );

    test('benchmark: sem varredura completa por mês', () {
      final h = _historicoExtenso(25, 5); // ~9 mil dias, ~300 meses
      // Aquecimento.
      resumosMensais(h.abast, h.leituras);
      _resumosIngenuos(h.abast, h.leituras);
      final cn = Stopwatch()..start();
      for (var i = 0; i < 3; i++) {
        resumosMensais(h.abast, h.leituras);
      }
      cn.stop();
      final ci = Stopwatch()..start();
      for (var i = 0; i < 3; i++) {
        _resumosIngenuos(h.abast, h.leituras);
      }
      ci.stop();
      // ignore: avoid_print
      print(
        'BENCHMARK ${h.leituras.length} leituras, ${h.abast.length} '
        'abastecimentos: anterior ${ci.elapsedMilliseconds / 3} ms, '
        'novo ${cn.elapsedMilliseconds / 3} ms '
        '(${(ci.elapsedMicroseconds / cn.elapsedMicroseconds).toStringAsFixed(1)}x)',
      );
      expect(cn.elapsedMicroseconds, lessThan(ci.elapsedMicroseconds));
    });
  });

  testWidgets('sanidade: DateRangePicker aceita 1990', (tester) async {
    DateTimeRange? r;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) => TextButton(
            onPressed: () async => r = await showDateRangePicker(
              context: c,
              firstDate: primeiraDataPermitida,
              lastDate: DateTime(2026, 12, 22),
              initialDateRange: intervaloInicialSeletor(Periodo.tudo(), _agora),
            ),
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(r, isNull);
  });
}
