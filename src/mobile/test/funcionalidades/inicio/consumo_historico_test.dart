import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/inicio/dominio/consumo.dart';
import 'package:meus_veiculos/funcionalidades/inicio/dominio/historico.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/registros.dart';

var _n = 0;

Abastecimento abast(
  DateTime data,
  int km,
  double litros, {
  bool cheio = true,
  bool esqueceu = false,
  Combustivel combustivel = Combustivel.gasolinaComum,
  int centavos = 10000,
  String? posto,
}) => Abastecimento(
  id: 'a${_n++}',
  veiculoId: 'v',
  dataHora: data,
  km: km,
  combustivel: combustivel,
  quantidadeMilesimos: (litros * 1000).round(),
  precoMilesimos: 6000,
  totalCentavos: centavos,
  tanqueCheio: cheio,
  esqueceuAnterior: esqueceu,
  posto: posto,
);

Leitura leitura(
  DateTime data,
  int km, {
  OrigemLeitura o = OrigemLeitura.avulsa,
}) => Leitura(id: 'l${_n++}', dataHora: data, km: km, origem: o);

void main() {
  final d = DateTime(2026, 12);
  DateTime dia(int n) => d.add(Duration(days: n));

  group('consumo tanque cheio a tanque cheio (D-1)', () {
    test('o primeiro tanque cheio só estabelece a referência', () {
      expect(intervalosDeConsumo([abast(dia(1), 1000, 10)]), isEmpty);
      expect(
        intervalosDeConsumo([abast(dia(1), 1000, 10, cheio: false)]),
        isEmpty,
      );
    });

    test('dois tanques cheios geram um intervalo', () {
      final i = intervalosDeConsumo([
        abast(dia(1), 1000, 30),
        abast(dia(5), 1500, 40),
      ]);
      expect(i, hasLength(1));
      expect(i.single.distanciaKm, 500);
      expect(i.single.litrosMilesimos, 40000);
      expect(ResumoConsumo.de(i)!.kmPorLitroDecimos, 125);
    });

    test('parciais acumulam litros até o próximo tanque cheio', () {
      final i = intervalosDeConsumo([
        abast(dia(1), 1000, 30),
        abast(dia(3), 1100, 10, cheio: false),
        abast(dia(5), 1400, 30),
      ]);
      expect(i.single.distanciaKm, 400);
      expect(i.single.litrosMilesimos, 40000);
      expect(ResumoConsumo.de(i)!.kmPorLitroDecimos, 100);
    });

    test('abastecimento esquecido invalida o intervalo', () {
      final i = intervalosDeConsumo([
        abast(dia(1), 1000, 30),
        abast(dia(3), 1300, 10, cheio: false, esqueceu: true),
        abast(dia(5), 1500, 30), // fecha o intervalo inválido: vira referência
        abast(dia(8), 1800, 25),
      ]);
      expect(i, hasLength(1));
      expect(i.single.distanciaKm, 300);
      expect(i.single.litrosMilesimos, 25000);
    });

    test('esquecido no próprio tanque cheio invalida só esse intervalo', () {
      final i = intervalosDeConsumo([
        abast(dia(1), 1000, 30),
        abast(dia(5), 1500, 40, esqueceu: true),
        abast(dia(9), 2000, 40),
      ]);
      expect(i.map((e) => e.distanciaKm), [500]);
    });

    test('ignora a ordem da lista e distâncias não positivas', () {
      final i = intervalosDeConsumo([
        abast(dia(5), 1500, 40),
        abast(dia(1), 1000, 30),
        abast(dia(6), 1500, 5),
      ]);
      expect(i, hasLength(1));
      expect(i.single.distanciaKm, 500);
    });

    test('média ponderada, autonomia estimada e distância entre completos', () {
      final r = ResumoConsumo.de(
        intervalosDeConsumo([
          abast(dia(1), 1000, 30),
          abast(dia(3), 1500, 40),
          abast(dia(6), 1800, 30),
        ]),
      )!;
      // 800 km / 70 L = 11,43 km/L
      expect(r.kmPorLitroDecimos, 114);
      // 800 km × 15 L / 70 L = 171,4 km
      expect(r.autonomiaEstimadaKm(15000), 171);
      expect(r.distanciaMediaEntreCompletosKm, 400);
    });

    test('sem intervalo válido não há resumo', () {
      expect(ResumoConsumo.de(const []), isNull);
    });
  });

  group('histórico unificado', () {
    test('une abastecimentos e leituras sem duplicar as do abastecimento', () {
      final h = montarHistorico(
        [abast(dia(5), 1500, 40, posto: 'Shell')],
        [
          leitura(dia(1), 1000, o: OrigemLeitura.inicial),
          leitura(dia(5), 1500, o: OrigemLeitura.abastecimento),
          leitura(dia(3), 1200),
        ],
      );
      expect(h.map((e) => e.categoria), [
        CategoriaHistorico.abastecimento,
        CategoriaHistorico.odometro,
        CategoriaHistorico.odometro,
      ]);
      expect(h.map((e) => e.km), [1500, 1200, 1000]);
    });

    test('filtra por categoria e por texto', () {
      final h = montarHistorico(
        [abast(dia(5), 1500, 40, posto: 'Shell Centro')],
        [leitura(dia(3), 1200)],
      );
      expect(
        filtrarHistorico(h, categoria: CategoriaHistorico.odometro),
        hasLength(1),
      );
      expect(filtrarHistorico(h, busca: 'shell'), hasLength(1));
      expect(filtrarHistorico(h, busca: '1200'), hasLength(1));
      expect(filtrarHistorico(h, busca: 'inexistente'), isEmpty);
    });
  });

  group('resumo mensal', () {
    test(
      'mostra só o que tem dados e atribui o consumo ao mês do fechamento',
      () {
        final abast1 = abast(DateTime(2026, 11, 20), 1000, 30, centavos: 20000);
        final abast2 = abast(DateTime(2026, 12, 2), 1500, 40, centavos: 25000);
        final r = resumosMensais(
          [abast1, abast2],
          [
            leitura(
              DateTime(2026, 11, 20),
              1000,
              o: OrigemLeitura.abastecimento,
            ),
            leitura(
              DateTime(2026, 12, 2),
              1500,
              o: OrigemLeitura.abastecimento,
            ),
          ],
        );
        expect(r.map((m) => (m.ano, m.mes)), [(2026, 12), (2026, 11)]);
        final dez = r.first;
        expect(dez.gastoCentavos, 25000);
        expect(dez.distanciaKm, 500);
        expect(dez.consumo!.kmPorLitroDecimos, 125);
        final nov = r.last;
        expect(nov.gastoCentavos, 20000);
        expect(nov.consumo, isNull); // primeiro tanque cheio: só referência
        expect(nov.distanciaKm, isNull); // uma única leitura no mês
      },
    );

    test('mês só com leitura não inventa gasto nem consumo', () {
      final r = resumosMensais(const [], [
        leitura(DateTime(2026, 12, 1), 1000),
        leitura(DateTime(2026, 12, 9), 1100),
      ]).single;
      expect(r.gastoCentavos, isNull);
      expect(r.consumo, isNull);
      expect(r.distanciaKm, 100);
    });
  });

  test('intervalo com GNV (m³) não entra no consumo', () {
    final r = intervalosDeConsumo([
      abast(DateTime(2026, 1, 1), 1000, 40),
      abast(
        DateTime(2026, 1, 5),
        1300,
        10,
        cheio: false,
        combustivel: Combustivel.gnv,
      ),
      abast(DateTime(2026, 1, 9), 1500, 30),
      abast(DateTime(2026, 1, 20), 1900, 40),
    ]);
    expect(r, hasLength(1));
    expect(r.single.distanciaKm, 400);
  });

  group('busca', () {
    final eventos = montarHistorico([
      abast(DateTime(2026, 1, 1), 12345, 40),
      abast(DateTime(2026, 1, 9), 12800, 10, cheio: false),
    ], const []);
    List<int> kms(String busca) => [
      for (final e in filtrarHistorico(eventos, busca: busca)) e.km!,
    ];

    test('km com ou sem separador de milhar', () {
      expect(kms('12.345'), [12345]);
      expect(kms('12345'), [12345]);
      expect(kms('12.8'), [12800]);
    });

    test('"parcial" e "tanque cheio"', () {
      expect(kms('parcial'), [12800]);
      expect(kms('tanque cheio'), [12345]);
    });
  });
}
