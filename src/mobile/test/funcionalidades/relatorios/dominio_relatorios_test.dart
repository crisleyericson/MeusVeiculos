import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/inicio/dominio/consumo.dart';
import 'package:meus_veiculos/funcionalidades/inicio/dominio/historico.dart';
import 'package:meus_veiculos/funcionalidades/relatorios/dominio/atipicos.dart';
import 'package:meus_veiculos/funcionalidades/relatorios/dominio/distancia.dart';
import 'package:meus_veiculos/funcionalidades/relatorios/dominio/indicadores.dart';
import 'package:meus_veiculos/funcionalidades/relatorios/dominio/periodo.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/manutencoes.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/registros.dart';

var _n = 0;
Leitura leitura(DateTime d, int km, {String? correcao}) => Leitura(
  id: 'l${_n++}',
  dataHora: d,
  km: km,
  origem: OrigemLeitura.avulsa,
  motivoCorrecao: correcao,
);

Abastecimento abast(
  DateTime d,
  int km,
  int litros, {
  int centavos = 10000,
  bool cheio = true,
  Combustivel comb = Combustivel.gasolinaComum,
  bool esqueceu = false,
}) => Abastecimento(
  id: 'a${_n++}',
  veiculoId: 'v',
  dataHora: d,
  km: km,
  combustivel: comb,
  quantidadeMilesimos: litros * 1000,
  precoMilesimos: 5000,
  totalCentavos: centavos,
  tanqueCheio: cheio,
  esqueceuAnterior: esqueceu,
);

Manutencao manut(
  DateTime d,
  int centavos, [
  CategoriaManutencao c = CategoriaManutencao.pneus,
]) => Manutencao(
  id: 'm${_n++}',
  veiculoId: 'v',
  dataHora: d,
  km: 0,
  tipo: TipoManutencao.preventiva,
  categoria: c,
  totalCentavos: centavos,
);

void main() {
  group('Periodo', () {
    test('mensal é inclusivo no último dia e exclusivo no seguinte', () {
      final p = Periodo.mensal(2026, 11);
      expect(p.contem(DateTime(2026, 11, 30, 23, 50)), isTrue);
      expect(p.contem(DateTime(2026, 12, 1)), isFalse);
      expect(p.contem(DateTime(2026, 11, 1)), isTrue);
      expect(p.contem(DateTime(2026, 10, 31, 23, 59)), isFalse);
    });

    test('personalizado inválido é recusado', () {
      expect(
        () =>
            Periodo.personalizado(DateTime(2026, 5, 10), DateTime(2026, 5, 9)),
        throwsArgumentError,
      );
      final p = Periodo.personalizado(
        DateTime(2026, 5, 10),
        DateTime(2026, 5, 10),
      );
      expect(p.contem(DateTime(2026, 5, 10, 23, 59)), isTrue);
      expect(p.ultimoDia, DateTime(2026, 5, 10));
    });

    test('mês em andamento compara os mesmos dias do mês anterior', () {
      final ref = Periodo.mensal(
        2026,
        12,
      ).anteriorEquivalente(DateTime(2026, 12, 22, 9));
      expect(ref!.inicio, DateTime(2026, 11, 1));
      expect(ref.fimExclusivo, DateTime(2026, 11, 23));
    });

    test('mês curto limita ao último dia do mês anterior', () {
      final ref = Periodo.mensal(
        2027,
        3,
      ).anteriorEquivalente(DateTime(2027, 3, 31));
      expect(ref!.fimExclusivo, DateTime(2027, 3, 1));
      final jan = Periodo.mensal(
        2027,
        1,
      ).anteriorEquivalente(DateTime(2027, 1, 15));
      expect(jan!.inicio, DateTime(2026, 12, 1));
      expect(jan.fimExclusivo, DateTime(2026, 12, 16));
    });

    test('mês concluído compara o mês anterior completo', () {
      final ref = Periodo.mensal(
        2026,
        11,
      ).anteriorEquivalente(DateTime(2026, 12, 22));
      expect(ref!.inicio, DateTime(2026, 10, 1));
      expect(ref.fimExclusivo, DateTime(2026, 11, 1));
    });

    test('ano em andamento: 29/fev vira 28/fev e ano concluído é completo', () {
      final ref = Periodo.anual(2028)
          .anteriorEquivalente(DateTime(2028, 2, 29));
      expect(ref!.inicio, DateTime(2027));
      expect(ref.fimExclusivo, DateTime(2027, 3, 1));
      final cheio = Periodo.anual(2025)
          .anteriorEquivalente(DateTime(2026, 12, 22));
      expect(cheio!.fimExclusivo, DateTime(2025));
      final atual = Periodo.anual(2026)
          .anteriorEquivalente(DateTime(2026, 12, 22));
      expect(atual!.fimExclusivo, DateTime(2025, 12, 23));
    });

    test(
      'personalizado usa a mesma quantidade de dias imediatamente antes',
      () {
        final p = Periodo.personalizado(
          DateTime(2026, 3, 1),
          DateTime(2026, 3, 10),
        );
        final ref = p.anteriorEquivalente(DateTime(2026, 12, 1));
        expect(ref!.inicio, DateTime(2026, 2, 19));
        expect(ref.fimExclusivo, DateTime(2026, 3, 1));
      },
    );

    test('tudo não tem comparativo', () {
      expect(Periodo.tudo().anteriorEquivalente(DateTime(2026, 1, 1)), isNull);
    });
  });

  group('calcularDistancia', () {
    final ini = DateTime(2026, 11);
    final fim = DateTime(2026, 12);

    test('usa a última leitura anterior como base', () {
      final d = calcularDistancia(
        [
          leitura(DateTime(2026, 11, 20), 5600),
          leitura(DateTime(2026, 11, 1), 5300),
          leitura(DateTime(2026, 10, 15), 5000),
        ],
        ini,
        fim,
      );
      expect(d.km, 600);
      expect(d.estimada, isFalse);
      expect(d.confiavel, isTrue);
    });

    test('leitura do primeiro instante do mês seguinte não entra', () {
      final d = calcularDistancia(
        [
          leitura(DateTime(2026, 12, 1), 9000),
          leitura(DateTime(2026, 11, 30), 5600),
          leitura(DateTime(2026, 10, 1), 5000),
        ],
        ini,
        fim,
      );
      expect(d.km, 600);
    });

    test(
      'sem base usa a primeira do período; leitura única é indisponível',
      () {
        expect(
          calcularDistancia(
            [
              leitura(DateTime(2026, 11, 20), 120),
              leitura(DateTime(2026, 11, 2), 100),
            ],
            ini,
            fim,
          ).km,
          20,
        );
        expect(
          calcularDistancia(
            [leitura(DateTime(2026, 11, 2), 100)],
            ini,
            fim,
          ).disponivel,
          isFalse,
        );
        expect(calcularDistancia(const [], ini, fim).disponivel, isFalse);
      },
    );

    test('só base anterior e nada no período é indisponível', () {
      expect(
        calcularDistancia(
          [leitura(DateTime(2026, 10, 2), 100)],
          ini,
          fim,
        ).disponivel,
        isFalse,
      );
    });

    test('correção para baixo não é deslocamento nem desconta', () {
      final d = calcularDistancia(
        [
          leitura(DateTime(2026, 11, 10), 1150),
          leitura(DateTime(2026, 11, 8), 1100, correcao: 'erro de digitação'),
          leitura(DateTime(2026, 11, 5), 1200),
          leitura(DateTime(2026, 10, 1), 1000),
        ],
        ini,
        fim,
      );
      expect(d.km, 250);
      expect(d.ajustes, 1);
      expect(d.estimada, isTrue);
      expect(d.confiavel, isFalse);
    });

    test('correção importada para cima não vira salto de distância', () {
      final d = calcularDistancia(
        [
          leitura(DateTime(2026, 11, 10), 6100),
          leitura(DateTime(2026, 11, 5), 6000, correcao: 'importado'),
          leitura(DateTime(2026, 10, 1), 1000),
        ],
        ini,
        fim,
      );
      expect(d.km, 100);
      expect(d.ajustes, 1);
    });

    test('regressão sem motivo também é ajuste', () {
      final d = calcularDistancia(
        [
          leitura(DateTime(2026, 11, 3), 900),
          leitura(DateTime(2026, 11, 2), 1000),
          leitura(DateTime(2026, 11, 1), 950),
        ],
        ini,
        fim,
      );
      expect(d.km, 50);
      expect(d.ajustes, 1);
    });

    test(
      'correção com o mesmo km e leituras repetidas somam zero sem ajuste',
      () {
        final d = calcularDistancia(
          [
            leitura(DateTime(2026, 11, 3), 1000, correcao: 'confirmado'),
            leitura(DateTime(2026, 11, 2), 1000),
            leitura(DateTime(2026, 11, 1), 1000),
          ],
          ini,
          fim,
        );
        expect(d.km, 0);
        expect(d.ajustes, 0);
        expect(d.confiavel, isFalse);
      },
    );

    test('empate de data respeita a ordem de criação (lista do mais novo ao mais antigo)', () {
      final t = DateTime(2026, 11, 5);
      final d = calcularDistancia(
        [
          leitura(t, 1200),
          leitura(t, 1100),
          leitura(DateTime(2026, 10, 1), 1000),
        ],
        ini,
        fim,
      );
      expect(d.km, 200);
      expect(d.ajustes, 0);
    });

    test('paridade com o resumo mensal do Início', () {
      final ls = [
        leitura(DateTime(2026, 11, 28), 5600),
        leitura(DateTime(2026, 11, 3), 5300),
        leitura(DateTime(2026, 10, 15), 5000),
      ];
      final mensal = resumosMensais(
        const [],
        ls,
      ).firstWhere((r) => r.mes == 11);
      expect(mensal.distanciaKm, calcularDistancia(ls, ini, fim).km);
    });
  });

  group('gastos', () {
    test('soma exata em centavos e total registrado', () {
      final g = calcularGastos(
        [
          abast(DateTime(2026, 11, 2), 100, 10, centavos: 10010),
          abast(DateTime(2026, 11, 9), 200, 5, centavos: 5005, cheio: false),
          abast(DateTime(2026, 10, 9), 90, 5, centavos: 999),
        ],
        [manut(DateTime(2026, 11, 5), 20000), manut(DateTime(2026, 12, 1), 5)],
        Periodo.mensal(2026, 11),
      );
      expect(g.abastecimentosCentavos, 15015);
      expect(g.manutencoesCentavos, 20000);
      expect(g.totalCentavos, 35015);
      expect(g.registros, 3);
    });

    test('percentuais fecham 100', () {
      expect(
        percentuaisQueFecham([1, 1, 1]).fold<int>(0, (a, b) => a + b),
        100,
      );
      expect(percentuaisQueFecham([100, 0]), [100, 0]);
      expect(percentuaisQueFecham([0, 0]), [0, 0]);
      expect(
        percentuaisQueFecham([333, 333, 334]).fold<int>(0, (a, b) => a + b),
        100,
      );
    });

    test('série mensal cobre seis meses até o escolhido', () {
      final s = serieMensal(
        [abast(DateTime(2026, 11, 2), 1, 1, centavos: 700)],
        [manut(DateTime(2026, 9, 2), 300)],
        Periodo.mensal(2026, 11),
      );
      expect(s.length, 6);
      expect(s.first.mes, 6);
      expect(s.last.abastecimentosCentavos, 700);
      expect(s[3].manutencoesCentavos, 300);
    });
  });

  group('custo por km', () {
    final g = Gastos(
      abastecimentosCentavos: 50000,
      manutencoesCentavos: 20000,
      porCombustivel: const {},
      porCategoria: const {},
      registros: 2,
    );

    test('calcula em milésimos', () {
      final c = CustoPorKm.de(g, const DistanciaPeriodo(km: 1000));
      expect(c.estado, EstadoCusto.disponivel);
      expect(c.totalMilesimos, 700);
      expect(c.combustivelMilesimos, 500);
    });

    test('abaixo de 100 km é amostra pequena', () {
      expect(
        CustoPorKm.de(g, const DistanciaPeriodo(km: 99)).estado,
        EstadoCusto.amostraPequena,
      );
      expect(
        CustoPorKm.de(g, const DistanciaPeriodo(km: 100)).estado,
        EstadoCusto.disponivel,
      );
    });

    test('indisponível sem distância confiável', () {
      for (final d in const [
        DistanciaPeriodo.indisponivel,
        DistanciaPeriodo(km: 0),
        DistanciaPeriodo(km: 500, ajustes: 1),
      ]) {
        final c = CustoPorKm.de(g, d);
        expect(c.estado, EstadoCusto.indisponivel);
        expect(c.totalMilesimos, isNull);
        expect(c.motivo, isNotEmpty);
      }
    });
  });

  group('consumo e atípicos', () {
    // Seis tanques cheios a cada 120 km com 10 L = 12 km/L, mais um atípico.
    List<Abastecimento> base() => [
      for (var i = 0; i < 6; i++)
        abast(DateTime(2026, 6 + i, 5), 1000 + 120 * i, 10),
    ];

    test('consumo do período é igual ao do Início', () {
      final a = base();
      final p = Periodo.mensal(2026, 8);
      final r = montarRelatorio(
        DadosRelatorio(abastecimentos: a),
        p,
        DateTime(2026, 12, 22),
      );
      final inicio = resumosMensais(a, const []).firstWhere((x) => x.mes == 8);
      expect(
        r.atual.consumo!.kmPorLitroDecimos,
        inicio.consumo!.kmPorLitroDecimos,
      );
    });

    test('média ponderada e não média de médias', () {
      final a = [
        abast(DateTime(2026, 5, 1), 0, 10),
        abast(DateTime(2026, 5, 10), 100, 10),
        abast(DateTime(2026, 5, 20), 400, 20),
      ];
      final r = montarRelatorio(
        DadosRelatorio(abastecimentos: a),
        Periodo.mensal(2026, 5),
        DateTime(2026, 12, 22),
      );
      // 400 km / 30 L = 13,3 (e não a média de 10 e 15).
      expect(r.atual.consumo!.kmPorLitroDecimos, 133);
    });

    test('GNV e "esqueci o anterior" não entram', () {
      final a = [
        abast(DateTime(2026, 5, 1), 0, 10),
        abast(
          DateTime(2026, 5, 10),
          100,
          10,
          comb: Combustivel.gnv,
          cheio: false,
        ),
        abast(DateTime(2026, 5, 20), 300, 10),
        abast(DateTime(2026, 5, 25), 450, 10, esqueceu: true),
      ];
      final r = montarRelatorio(
        DadosRelatorio(abastecimentos: a),
        Periodo.mensal(2026, 5),
        DateTime(2026, 12, 22),
      );
      expect(r.atual.consumo, isNull);
      expect(r.atual.motivoConsumoIndisponivel, contains('GNV'));
    });

    test('sem tanque cheio no período há motivo específico', () {
      final r = montarRelatorio(
        const DadosRelatorio(),
        Periodo.mensal(2026, 5),
        DateTime(2026, 12, 22),
      );
      expect(r.atual.motivoConsumoIndisponivel, contains('Nenhum'));
    });

    test(
      'sinaliza atípico fora de 50%–200% da mediana, só com 5+ intervalos',
      () {
        final a = [
          ...base(),
          abast(
            DateTime(2026, 12, 5),
            1600 + 400,
            10,
          ), // 400 km / 10 L = 40 km/L
        ];
        final hist = intervalosDeConsumo(a);
        final an = AnaliseAtipicos.de(hist);
        expect(an.medianaKmPorLitro, 12);
        expect(an.quantidade, 1);
        expect(an.atipico(hist.last), isTrue);
        // Alternativa ponderada sem o atípico.
        final alt = an.semAtipicos(hist)!;
        expect(alt.kmPorLitroDecimos, 120);
        // O registro importado permanece intacto na lista de origem.
        expect(a.length, 7);
        // Poucos dados.
        expect(AnaliseAtipicos.de(hist.take(4).toList()).quantidade, 0);
      },
    );

    test('limites exatos 50% e 200% não são sinalizados', () {
      final a = [
        for (var i = 0; i < 5; i++)
          abast(DateTime(2026, 1 + i, 5), 1000 + 120 * i, 10),
        abast(DateTime(2026, 6, 5), 1480 + 240, 10), // 24 km/L = 200%
        abast(DateTime(2026, 7, 5), 1720 + 60, 10), // 6 km/L = 50%
      ];
      final hist = intervalosDeConsumo(a);
      expect(AnaliseAtipicos.de(hist).quantidade, 0);
    });

    test(
      'padrão preserva média do Início; ignorar atípicos usa a alternativa',
      () {
        final a = [...base(), abast(DateTime(2026, 12, 5), 2000, 10)];
        final p = Periodo.tudo();
        final padrao = montarRelatorio(
          DadosRelatorio(abastecimentos: a),
          p,
          DateTime(2026, 12, 22),
        );
        final alt = montarRelatorio(
          DadosRelatorio(abastecimentos: a),
          p,
          DateTime(2026, 12, 22),
          ignorarAtipicos: true,
        );
        expect(padrao.consumoExibido, same(padrao.atual.consumo));
        expect(alt.consumoExibido!.kmPorLitroDecimos, 120);
        expect(padrao.consumoExibido!.kmPorLitroDecimos, isNot(120));
        expect(padrao.consumoPontos.where((x) => x.atipico).length, 1);
      },
    );
  });

  group('comparativo', () {
    test('variação percentual e referência zero', () {
      expect(const Variacao(600, 500).percentual, 20);
      expect(const Variacao(400, 500).percentual, -20);
      expect(const Variacao(600, 0).percentual, isNull);
      expect(const Variacao(600, null).percentual, isNull);
      expect(const Variacao(null, 500).percentual, isNull);
    });

    test('relatório em andamento traz referência equivalente', () {
      final a = [
        abast(DateTime(2026, 11, 10), 1, 1, centavos: 500),
        abast(
          DateTime(2026, 11, 28),
          2,
          1,
          centavos: 900,
        ), // fora dos dias 1–22
        abast(DateTime(2026, 12, 3), 3, 1, centavos: 600),
      ];
      final r = montarRelatorio(
        DadosRelatorio(abastecimentos: a),
        Periodo.mensal(2026, 12),
        DateTime(2026, 12, 22),
      );
      expect(r.referencia!.gastos.totalCentavos, 500);
      expect(r.atual.gastos.totalCentavos, 600);
    });
  });

  group('regressões da revisão independente', () {
    test('série mensal do personalizado só soma gastos do intervalo', () {
      final a = [
        abast(DateTime(2026, 1, 5), 1, 1, centavos: 1000), // antes
        abast(DateTime(2026, 1, 15), 2, 1, centavos: 2000),
        abast(DateTime(2026, 2, 25), 3, 1, centavos: 4000), // depois
      ];
      final m = [
        manut(DateTime(2026, 1, 31), 300),
        manut(DateTime(2026, 2, 12), 500), // depois
      ];
      final p = Periodo.personalizado(
        DateTime(2026, 1, 10),
        DateTime(2026, 2, 1),
      );
      final r = montarRelatorio(
        DadosRelatorio(abastecimentos: a, manutencoes: m),
        p,
        DateTime(2026, 12, 22),
      );
      expect(r.atual.gastos.totalCentavos, 2300);
      expect(
        r.serie.fold<int>(0, (s, g) => s + g.totalCentavos),
        r.atual.gastos.totalCentavos,
      );
      expect([for (final g in r.serie) g.totalCentavos], [2300]);
    });

    List<Abastecimento> seisTanques() => [
      for (var i = 0; i < 6; i++)
        abast(DateTime(2026, 6 + i, 5), 1000 + 120 * i, 10),
    ];

    test(
      'todos os intervalos atípicos: ignorar atípicos não recai na padrão',
      () {
        final a = [...seisTanques(), abast(DateTime(2026, 12, 5), 2000, 10)];
        final r = montarRelatorio(
          DadosRelatorio(abastecimentos: a),
          Periodo.mensal(2026, 12),
          DateTime(2026, 12, 22),
          ignorarAtipicos: true,
        );
        expect(r.atual.intervalos, hasLength(1));
        expect(r.atual.temAtipicos, isTrue);
        expect(r.atual.consumo, isNotNull);
        expect(r.atual.consumoSemAtipicos, isNull);
        expect(r.consumoExibido, isNull);
      },
    );

    test('sem atípicos no período, ignorar não altera a média', () {
      final r = montarRelatorio(
        DadosRelatorio(abastecimentos: seisTanques()),
        Periodo.mensal(2026, 8),
        DateTime(2026, 12, 22),
        ignorarAtipicos: true,
      );
      expect(r.atual.temAtipicos, isFalse);
      expect(r.consumoExibido, same(r.atual.consumo));
    });

    test('distância pré-ordenada é igual à da função pública', () {
      final ls = [
        leitura(DateTime(2026, 3, 20), 1400),
        leitura(DateTime(2026, 3, 1), 1000),
        leitura(DateTime(2026, 2, 10), 900),
        leitura(DateTime(2026, 3, 10), 800, correcao: 'erro'),
      ];
      final ordenadas = ordenarLeiturasCronologicamente(ls);
      for (var m = 1; m <= 4; m++) {
        final a = calcularDistancia(
          ls,
          DateTime(2026, m),
          DateTime(2026, m + 1),
        );
        final b = calcularDistanciaOrdenada(
          ordenadas,
          DateTime(2026, m),
          DateTime(2026, m + 1),
        );
        expect(b.km, a.km);
        expect(b.ajustes, a.ajustes);
      }
    });

    test('resumo mensal não reordena nem altera a lista de entrada', () {
      final ls = [
        leitura(DateTime(2026, 3, 20), 1400),
        leitura(DateTime(2026, 3, 1), 1000),
      ];
      final ids = [for (final l in ls) l.id];
      final r = resumosMensais(const [], ls);
      expect(r.single.distanciaKm, 400);
      expect([for (final l in ls) l.id], ids);
    });
  });
}
