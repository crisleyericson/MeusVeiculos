import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/dominio/categorias.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/dominio/lancamentos.dart';
import 'package:meus_veiculos/funcionalidades/relatorios/dominio/distancia.dart';
import 'package:meus_veiculos/funcionalidades/relatorios/dominio/indicadores.dart';
import 'package:meus_veiculos/funcionalidades/relatorios/dominio/indicadores_financeiros.dart';
import 'package:meus_veiculos/funcionalidades/relatorios/dominio/periodo.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/manutencoes.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/registros.dart';

int _n = 0;
String _id() => 'i${_n++}';

Abastecimento abast(int centavos, DateTime d) => Abastecimento(
  id: _id(),
  veiculoId: 'v1',
  dataHora: d,
  km: 0,
  combustivel: Combustivel.gasolinaComum,
  quantidadeMilesimos: 1000,
  precoMilesimos: 1000,
  totalCentavos: centavos,
  tanqueCheio: true,
);

Manutencao manut(int centavos, DateTime d) => Manutencao(
  id: _id(),
  veiculoId: 'v1',
  dataHora: d,
  km: 0,
  tipo: TipoManutencao.preventiva,
  categoria: CategoriaManutencao.oleo,
  totalCentavos: centavos,
);

Despesa desp(
  int centavos,
  DateTime d, [
  CategoriaFinanceira c = CategoriaDespesa.seguro,
]) => Despesa(
  id: _id(),
  veiculoId: 'v1',
  dataHora: d,
  categoria: c,
  valorCentavos: centavos,
);

Receita rec(
  int centavos,
  DateTime d, [
  CategoriaFinanceira c = CategoriaReceita.entregas,
]) => Receita(
  id: _id(),
  veiculoId: 'v1',
  dataHora: d,
  categoria: c,
  valorCentavos: centavos,
);

Leitura leitura(int km, DateTime d, {String? correcao}) => Leitura(
  id: _id(),
  dataHora: d,
  km: km,
  origem: OrigemLeitura.avulsa,
  motivoCorrecao: correcao,
);

final dez = Periodo.mensal(2026, 12);
DateTime dia(int d, [int m = 12, int a = 2026]) => DateTime(a, m, d, 12);

void main() {
  group('totais', () {
    test(
      'soma exata em centavos: despesas totais = comb + manut + avulsas',
      () {
        final r = calcularResumoFinanceiro(
          DadosFinanceiros(
            abastecimentos: [abast(10010, dia(2)), abast(5005, dia(3))],
            manutencoes: [manut(20000, dia(4))],
            despesas: [desp(18990, dia(5))],
          ),
          dez,
        );
        expect(r.combustivelCentavos, 15015);
        expect(r.manutencaoCentavos, 20000);
        expect(r.avulsasCentavos, 18990);
        expect(r.despesasTotaisCentavos, 54005);
        expect(r.receitasCentavos, 0);
        expect(r.saldoCentavos, -54005);
        expect(r.temReceitas, isFalse);
      },
    );

    test('saldo = receitas − despesas totais', () {
      final r = calcularResumoFinanceiro(
        DadosFinanceiros(
          abastecimentos: [abast(52000, dia(2))],
          manutencoes: [manut(31000, dia(4))],
          despesas: [desp(38000, dia(5))],
          receitas: [rec(225000, dia(6))],
        ),
        dez,
      );
      expect(r.despesasTotaisCentavos, 121000);
      expect(r.saldoCentavos, 104000);
      expect(r.temReceitas, isTrue);
    });

    test('só o período entra; limites do mês', () {
      final r = calcularResumoFinanceiro(
        DadosFinanceiros(
          despesas: [
            desp(100, DateTime(2026, 11, 30, 23, 59)),
            desp(200, DateTime(2026, 12, 1)),
            desp(400, DateTime(2026, 12, 31, 23, 59)),
            desp(800, DateTime(2027, 1, 1)),
          ],
        ),
        dez,
      );
      expect(r.avulsasCentavos, 600);
    });

    test('manutenção nunca é contada como despesa: mover entre fontes só '
        'redistribui, o total é o mesmo (propriedade)', () {
      final rnd = Random(42);
      for (var rodada = 0; rodada < 200; rodada++) {
        final valores = [for (var i = 0; i < 8; i++) 1 + rnd.nextInt(100000)];
        final total = valores.fold<int>(0, (a, b) => a + b);
        // Divide os mesmos valores aleatoriamente entre as três fontes.
        final a = <Abastecimento>[];
        final m = <Manutencao>[];
        final d = <Despesa>[];
        for (final v in valores) {
          switch (rnd.nextInt(3)) {
            case 0:
              a.add(abast(v, dia(2)));
            case 1:
              m.add(manut(v, dia(3)));
            default:
              d.add(desp(v, dia(4)));
          }
        }
        final r = calcularResumoFinanceiro(
          DadosFinanceiros(abastecimentos: a, manutencoes: m, despesas: d),
          dez,
        );
        expect(r.despesasTotaisCentavos, total);
        expect(
          r.combustivelCentavos + r.manutencaoCentavos + r.avulsasCentavos,
          total,
        );
      }
    });

    test(
      'troca de óleo registrada como manutenção não aparece nas avulsas',
      () {
        final r = calcularResumoFinanceiro(
          DadosFinanceiros(manutencoes: [manut(20000, dia(2))]),
          dez,
        );
        expect(r.avulsasCentavos, 0);
        expect(r.despesasTotaisCentavos, 20000);
      },
    );
  });

  group('distribuição', () {
    test('despesas: três grupos fecham 100%', () {
      final r = calcularResumoFinanceiro(
        DadosFinanceiros(
          abastecimentos: [abast(52000, dia(2))],
          manutencoes: [manut(31000, dia(4))],
          despesas: [desp(38000, dia(5))],
        ),
        dez,
      );
      // Do maior ao menor valor.
      expect(r.distribuicaoDespesas.map((p) => p.percentual), [43, 31, 26]);
      expect(r.distribuicaoDespesas.map((p) => p.chave), [
        'combustivel',
        'avulsas',
        'manutencao',
      ]);
    });

    test('sem manutenção o grupo não aparece e o resto soma 100', () {
      final r = calcularResumoFinanceiro(
        DadosFinanceiros(
          abastecimentos: [abast(1000, dia(2))],
          despesas: [desp(3000, dia(5))],
        ),
        dez,
      );
      expect(r.distribuicaoDespesas.map((p) => p.chave), [
        'avulsas',
        'combustivel',
      ]);
      expect(
        r.distribuicaoDespesas.fold<int>(0, (s, p) => s + p.percentual),
        100,
      );
    });

    test(
      'avulsas por categoria, com personalizada arquivada pelo nome atual',
      () {
        const arq = CategoriaPersonalizada(
          id: 'p1',
          tipo: TipoLancamento.despesa,
          nome: 'Rastreamento',
          ativa: false,
        );
        final r = calcularResumoFinanceiro(
          DadosFinanceiros(
            despesas: [
              desp(18990, dia(1)),
              desp(6400, dia(2), CategoriaDespesa.estacionamento),
              desp(8250, dia(3), CategoriaDespesa.pedagios),
              desp(4360, dia(4), CategoriaDespesa.lavagem),
              desp(1000, dia(5), arq),
              desp(1000, dia(6), arq),
            ],
          ),
          dez,
        );
        final por = {
          for (final p in r.distribuicaoAvulsas) p.rotulo: p.centavos,
        };
        expect(por['Rastreamento'], 2000);
        expect(por['Seguro'], 18990);
        expect(
          r.distribuicaoAvulsas.fold<int>(0, (s, p) => s + p.percentual),
          100,
        );
      },
    );

    test('receitas: 66%, 27% e 7% e reembolso sinalizado', () {
      final r = calcularResumoFinanceiro(
        DadosFinanceiros(
          receitas: [
            rec(148000, dia(1), CategoriaReceita.passageiros),
            rec(62000, dia(2)),
            rec(15000, dia(3), CategoriaReceita.reembolsos),
          ],
        ),
        dez,
      );
      expect(r.distribuicaoReceitas.map((p) => p.percentual), [66, 27, 7]);
      expect(r.distribuicaoReceitas.map((p) => p.reembolso), [
        false,
        false,
        true,
      ]);
      expect(r.receitasCentavos, 225000);
    });

    test('reembolso é separado das receitas operacionais', () {
      final r = calcularResumoFinanceiro(
        DadosFinanceiros(
          receitas: [
            rec(80000, dia(1), CategoriaReceita.servicos),
            rec(20000, dia(2), CategoriaReceita.reembolsos),
          ],
        ),
        dez,
      );
      expect(r.receitasOperacionaisCentavos, 80000);
      expect(r.reembolsosCentavos, 20000);
      expect(r.receitasCentavos, 100000);
      expect(r.distribuicaoTipoReceita.map((p) => (p.chave, p.percentual)), [
        ('operacionais', 80),
        ('reembolsos', 20),
      ]);
    });

    test('sem lançamentos as distribuições são vazias, não zeradas', () {
      final r = calcularResumoFinanceiro(const DadosFinanceiros(), dez);
      expect(r.distribuicaoDespesas, isEmpty);
      expect(r.distribuicaoReceitas, isEmpty);
      expect(r.distribuicaoAvulsas, isEmpty);
    });
  });

  group('custo por km', () {
    DadosFinanceiros cenario({List<Leitura>? leituras}) => DadosFinanceiros(
      abastecimentos: [abast(52000, dia(2))],
      manutencoes: [manut(31000, dia(4))],
      despesas: [desp(38000, dia(5))],
      receitas: [rec(225000, dia(6))],
      leituras:
          leituras ?? [leitura(10000, dia(30, 11)), leitura(11350, dia(31))],
    );

    test('bruto R\$ 0,896, líquido R\$ 0,770 e combustível R\$ 0,385', () {
      final i = calcularIndicadoresFinanceiros(cenario(), dez);
      expect(i.distancia.km, 1350);
      expect(i.custo.estado, EstadoCusto.disponivel);
      expect(i.custo.brutoMilesimos, 896);
      expect(i.custo.liquidoMilesimos, 770);
      expect(i.custo.combustivelMilesimos, 385);
    });

    test(
      'saldo negativo gera líquido negativo, arredondado simetricamente',
      () {
        final dados = DadosFinanceiros(
          despesas: [desp(60000, dia(5))],
          receitas: [rec(10000, dia(6))],
          leituras: [leitura(10000, dia(30, 11)), leitura(11000, dia(31))],
        );
        final i = calcularIndicadoresFinanceiros(dados, dez);
        expect(i.resumo.saldoCentavos, -50000);
        expect(i.custo.liquidoMilesimos, -500);
        expect(i.custo.brutoMilesimos, 600);
      },
    );

    test('arredondamento meio afastando do zero', () {
      expect(milesimosPorKm(1, 3), 3);
      expect(milesimosPorKm(-1, 3), -3);
      expect(milesimosPorKm(5, 20), 3); // 2,5 → 3
      expect(milesimosPorKm(-5, 20), -3);
      expect(milesimosPorKm(0, 7), 0);
    });

    test('amostra pequena (80 km) mantém os valores com o estado', () {
      final i = calcularIndicadoresFinanceiros(
        cenario(
          leituras: [leitura(10000, dia(30, 11)), leitura(10080, dia(31))],
        ),
        dez,
      );
      expect(i.custo.estado, EstadoCusto.amostraPequena);
      expect(i.custo.brutoMilesimos, isNotNull);
      expect(i.custo.exibivel, isTrue);
    });

    test('distância estimada por correção: indisponível, nunca zero', () {
      final i = calcularIndicadoresFinanceiros(
        cenario(
          leituras: [
            leitura(10000, dia(30, 11)),
            leitura(9000, dia(10), correcao: 'Painel trocado'),
            leitura(9500, dia(31)),
          ],
        ),
        dez,
      );
      expect(i.distancia.estimada, isTrue);
      expect(i.custo.estado, EstadoCusto.indisponivel);
      expect(i.custo.brutoMilesimos, isNull);
      expect(i.custo.liquidoMilesimos, isNull);
      expect(i.custo.motivo, contains('estimada'));
      // Receitas e saldo continuam disponíveis.
      expect(i.resumo.saldoCentavos, 104000);
    });

    test('sem leituras ou sem deslocamento: indisponível com motivo', () {
      final sem = calcularIndicadoresFinanceiros(
        cenario(leituras: const []),
        dez,
      );
      expect(sem.custo.estado, EstadoCusto.indisponivel);
      expect(sem.custo.motivo, contains('leituras'));
      final zero = calcularIndicadoresFinanceiros(
        cenario(
          leituras: [leitura(10000, dia(30, 11)), leitura(10000, dia(31))],
        ),
        dez,
      );
      expect(zero.custo.estado, EstadoCusto.indisponivel);
      expect(zero.custo.brutoMilesimos, isNull);
    });

    test('mesma regra do custo existente (consistência com CustoPorKm)', () {
      final dados = cenario();
      final i = calcularIndicadoresFinanceiros(dados, dez);
      final gastos = calcularGastos(
        dados.abastecimentos,
        dados.manutencoes,
        dez,
      );
      final antigo = CustoPorKm.de(gastos, i.distancia);
      expect(antigo.estado, i.custo.estado);
      expect(antigo.combustivelMilesimos, i.custo.combustivelMilesimos);
    });

    test('distância é a mesma função de antes, sem influência de despesas', () {
      final dados = cenario();
      final esperado = calcularDistancia(
        dados.leituras,
        dez.inicio,
        dez.fimExclusivo,
      );
      final i = calcularIndicadoresFinanceiros(dados, dez);
      expect(i.distancia.km, esperado.km);
      expect(i.distancia.ajustes, esperado.ajustes);
    });

    test('sem receitas no período o líquido não é exibido', () {
      final dados = DadosFinanceiros(
        despesas: [desp(30000, dia(5))],
        leituras: [leitura(10000, dia(30, 11)), leitura(11000, dia(31))],
      );
      final i = calcularIndicadoresFinanceiros(dados, dez);
      expect(i.resumo.temReceitas, isFalse);
      expect(i.custo.brutoMilesimos, 300);
      expect(i.custo.liquidoMilesimos, isNull);
    });

    test('todos os veículos: distância indisponível', () {
      final i = calcularIndicadoresFinanceiros(
        cenario(),
        dez,
        veiculoUnico: false,
      );
      expect(i.custo.estado, EstadoCusto.indisponivel);
      expect(i.resumo.despesasTotaisCentavos, 121000);
    });
  });

  group('comparativo', () {
    test('saldo: sem percentual com referência zero ou negativa (F10)', () {
      expect(
        const Variacao(100, 0, referenciaPositiva: true).percentual,
        isNull,
      );
      expect(
        const Variacao(100, -200, referenciaPositiva: true).percentual,
        isNull,
      );
      expect(
        const Variacao(100, -200, referenciaPositiva: true).temReferencia,
        isFalse,
      );
      expect(
        const Variacao(104000, 96000, referenciaPositiva: true).percentual,
        8,
      );
    });

    test('Variacao sem a opção mantém o comportamento anterior', () {
      expect(const Variacao(120, 100).percentual, 20);
      expect(const Variacao(5, 0).percentual, isNull);
      expect(const Variacao(50, -100).percentual, isNotNull);
    });

    test('período equivalente: 1–22 de dezembro contra 1–22 de novembro', () {
      final dados = DadosFinanceiros(
        despesas: [
          desp(94000, dia(10, 11)),
          desp(99999, dia(25, 11)), // fora do equivalente
          desp(121000, dia(10)),
        ],
        receitas: [rec(190000, dia(10, 11)), rec(225000, dia(10))],
      );
      final r = montarRelatorioFinanceiro(dados, dez, dia(22));
      expect(r.referencia!.resumo.despesasTotaisCentavos, 94000);
      expect(r.despesasTotais.percentual, 29);
      expect(r.receitas.percentual, 18);
      expect(r.saldo.referencia, 96000);
      expect(r.saldo.percentual, 8);
    });

    test('todo o histórico não tem comparativo', () {
      final r = montarRelatorioFinanceiro(
        const DadosFinanceiros(),
        Periodo.tudo(),
        dia(22),
      );
      expect(r.referencia, isNull);
      expect(r.despesasTotais.temReferencia, isFalse);
    });

    test('saldo anterior negativo: valor anterior sem percentual', () {
      final dados = DadosFinanceiros(
        despesas: [desp(30000, dia(10, 11)), desp(10000, dia(10))],
        receitas: [rec(10000, dia(10, 11)), rec(50000, dia(10))],
      );
      final r = montarRelatorioFinanceiro(dados, dez, dia(22));
      expect(r.saldo.referencia, -20000);
      expect(r.saldo.percentual, isNull);
    });
  });

  group('evolução mensal', () {
    test('mensal: 6 meses até o escolhido, com meses vazios em zero', () {
      final dados = DadosFinanceiros(
        despesas: [desp(1000, dia(3, 8)), desp(2000, dia(3))],
        receitas: [rec(5000, dia(3))],
        abastecimentos: [abast(700, dia(3, 10))],
        manutencoes: [manut(300, dia(3, 10))],
      );
      final r = montarRelatorioFinanceiro(dados, dez, dia(22));
      expect(r.serie.length, 6);
      expect((r.serie.first.ano, r.serie.first.mes), (2026, 7));
      expect((r.serie.last.ano, r.serie.last.mes), (2026, 12));
      final out = r.serie.firstWhere((m) => m.mes == 10);
      expect(out.combustivelCentavos, 700);
      expect(out.manutencaoCentavos, 300);
      expect(out.despesasCentavos, 1000);
      expect(r.serie.firstWhere((m) => m.mes == 9).despesasCentavos, 0);
      expect(r.serie.last.saldoCentavos, 3000);
    });

    test('personalizado: a soma da série é o total do período', () {
      final p = Periodo.personalizado(
        DateTime(2026, 9, 15),
        DateTime(2026, 12, 10),
      );
      final dados = DadosFinanceiros(
        despesas: [
          desp(100, DateTime(2026, 9, 14)), // fora
          desp(200, DateTime(2026, 9, 15)),
          desp(400, DateTime(2026, 11, 2)),
          desp(800, DateTime(2026, 12, 10)),
          desp(1600, DateTime(2026, 12, 11)), // fora
        ],
        receitas: [rec(5000, DateTime(2026, 10, 1))],
      );
      final r = montarRelatorioFinanceiro(dados, p, dia(22));
      final resumo = r.atual.resumo;
      expect(
        r.serie.fold<int>(0, (s, m) => s + m.avulsasCentavos),
        resumo.avulsasCentavos,
      );
      expect(
        r.serie.fold<int>(0, (s, m) => s + m.receitasCentavos),
        resumo.receitasCentavos,
      );
      expect(r.serie.length, 4); // set a dez
    });

    test('sem registros em personalizado: série vazia', () {
      final p = Periodo.personalizado(
        DateTime(2026, 1, 1),
        DateTime(2026, 2, 1),
      );
      expect(
        montarRelatorioFinanceiro(const DadosFinanceiros(), p, dia(22)).serie,
        isEmpty,
      );
    });

    test('serieMensal existente continua igual (regressão)', () {
      final s = serieMensal(
        [abast(700, dia(3, 10))],
        [manut(300, dia(3, 10))],
        dez,
      );
      expect(s.length, 6);
      final out = s.firstWhere((m) => m.mes == 10);
      expect((out.abastecimentosCentavos, out.manutencoesCentavos), (700, 300));
    });
  });

  group('arredondamento só com inteiros (revisão da etapa A2)', () {
    test('percentualInteiro: meio afasta do zero, simétrico', () {
      expect(percentualInteiro(1, 8), 13); // 12,5
      expect(percentualInteiro(-1, 8), -13);
      expect(percentualInteiro(1, 3), 33);
      expect(percentualInteiro(2, 3), 67);
      expect(percentualInteiro(-2, 3), -67);
      expect(percentualInteiro(0, 5), 0);
      expect(percentualInteiro(150, 100), 150);
    });

    test(
      'percentualInteiro coincide com a divisão exata em valores grandes',
      () {
        final r = Random(7);
        for (var i = 0; i < 500; i++) {
          final n = r.nextInt(2000000000) - 1000000000;
          final d = r.nextInt(999999999) + 1;
          // Referência com inteiros: floor((200|n| + d) / 2d), mesma definição.
          final ref = (n.abs() * 200 + d) ~/ (2 * d);
          expect(percentualInteiro(n, d), n < 0 ? -ref : ref);
          expect((percentualInteiro(n, d) - n * 100 / d).abs() <= 0.5, isTrue);
        }
      },
    );

    test('percentuaisQueFecham é determinístico no empate de restos', () {
      expect(percentuaisQueFecham([1, 1, 1]), [34, 33, 33]);
      expect(percentuaisQueFecham([1, 1, 1, 1, 1, 1]), [
        17,
        17,
        17,
        17,
        16,
        16,
      ]);
    });

    test('variação do saldo: sem percentual sobre referência negativa', () {
      const negativa = Variacao(-5000, -10000, referenciaPositiva: true);
      expect(negativa.percentual, isNull);
      const positiva = Variacao(-5000, 10000, referenciaPositiva: true);
      expect(positiva.percentual, -150);
    });
  });
}
