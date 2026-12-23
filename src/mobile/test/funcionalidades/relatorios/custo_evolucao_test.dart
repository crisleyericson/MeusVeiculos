import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/dados/financeiro_locais.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/dominio/categorias.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/dominio/lancamentos.dart'
    show DadosDespesa;
import 'package:meus_veiculos/funcionalidades/relatorios/apresentacao/graficos.dart';
import 'package:meus_veiculos/funcionalidades/relatorios/apresentacao/relatorios_page.dart';
import 'package:meus_veiculos/funcionalidades/relatorios/dominio/indicadores.dart';
import 'package:meus_veiculos/funcionalidades/relatorios/dominio/indicadores_financeiros.dart';
import 'package:meus_veiculos/funcionalidades/relatorios/dominio/periodo.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/apresentacao/estado_garagem.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/registros_locais.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart'
    hide Veiculo;

import '../veiculos/registros_test.dart' show bancoVazio, flex;
import 'indicadores_financeiros_test.dart'
    as dom
    show abast, manut, desp, rec, leitura;

/// Correção da auditoria: custo por km e evolução mensal saem todos de
/// [RelatorioFinanceiro]; despesas avulsas entram em ambos.
void main() {
  final dez = Periodo.mensal(2026, 12);
  final agora = DateTime(2026, 12, 22, 12);
  DateTime d(int dia, [int mes = 12]) => DateTime(2026, mes, dia, 12);
  final km1000 = [dom.leitura(10000, d(30, 11)), dom.leitura(11000, d(31))];

  group('domínio', () {
    test('custo por km inclui despesas avulsas', () {
      final i = calcularIndicadoresFinanceiros(
        DadosFinanceiros(
          abastecimentos: [dom.abast(20000, d(2))],
          manutencoes: [dom.manut(30000, d(3))],
          despesas: [dom.desp(50000, d(4))],
          leituras: km1000,
        ),
        dez,
      );
      expect(i.custo.brutoMilesimos, 1000); // 1.000,00 / 1.000 km
      expect(i.custo.combustivelMilesimos, 200);
    });

    test('período só com despesas avulsas tem custo e série', () {
      final r = montarRelatorioFinanceiro(
        DadosFinanceiros(despesas: [dom.desp(30000, d(5))], leituras: km1000),
        dez,
        agora,
      );
      expect(r.atual.custo.brutoMilesimos, 300);
      final m = r.serie.last;
      expect((m.combustivelCentavos, m.manutencaoCentavos), (0, 0));
      expect(m.avulsasCentavos, 30000);
      expect(m.despesasCentavos, 30000);
    });

    test('evolução mensal separa os três tipos e fecha com o painel', () {
      final dados = DadosFinanceiros(
        abastecimentos: [dom.abast(100, d(2, 10)), dom.abast(700, d(2))],
        manutencoes: [dom.manut(200, d(3, 11)), dom.manut(300, d(3))],
        despesas: [dom.desp(400, d(4, 11)), dom.desp(500, d(4))],
        receitas: [dom.rec(1000, d(6))],
      );
      final r = montarRelatorioFinanceiro(dados, dez, agora);
      final nov = r.serie.firstWhere((m) => m.mes == 11);
      expect(
        (nov.combustivelCentavos, nov.manutencaoCentavos, nov.avulsasCentavos),
        (0, 200, 400),
      );
      final ult = r.serie.last;
      expect(
        (ult.combustivelCentavos, ult.manutencaoCentavos, ult.avulsasCentavos),
        (700, 300, 500),
      );
      // Total mensal do mês escolhido = despesas totais do painel.
      expect(ult.despesasCentavos, r.atual.resumo.despesasTotaisCentavos);
      expect(ult.receitasCentavos, r.atual.resumo.receitasCentavos);
      expect(ult.saldoCentavos, r.atual.resumo.saldoCentavos);
      // Sem dupla contagem: soma da série = soma dos lançamentos.
      expect(r.serie.fold<int>(0, (s, m) => s + m.despesasCentavos), 2200);
    });

    test('receitas reduzem o líquido, não o bruto', () {
      final base = DadosFinanceiros(
        despesas: [dom.desp(60000, d(5))],
        leituras: km1000,
      );
      final com = DadosFinanceiros(
        despesas: base.despesas,
        receitas: [dom.rec(100000, d(6))],
        leituras: km1000,
      );
      final a = calcularIndicadoresFinanceiros(base, dez).custo;
      final b = calcularIndicadoresFinanceiros(com, dez).custo;
      expect(a.brutoMilesimos, 600);
      expect(b.brutoMilesimos, 600);
      expect(a.liquidoMilesimos, isNull);
      expect(b.liquidoMilesimos, 400); // (1.000 − 600) / 1.000 km
    });

    test('período personalizado recorta a série e o custo', () {
      final p = Periodo.personalizado(d(10, 11), d(10));
      final r = montarRelatorioFinanceiro(
        DadosFinanceiros(
          despesas: [
            dom.desp(100, d(9, 11)), // fora
            dom.desp(200, d(10, 11)),
            dom.desp(400, d(10)),
            dom.desp(800, d(11)), // fora
          ],
        ),
        p,
        agora,
      );
      expect(r.serie.length, 2);
      expect(r.serie.fold<int>(0, (s, m) => s + m.avulsasCentavos), 600);
      expect(r.atual.resumo.despesasTotaisCentavos, 600);
    });
  });

  group('tela com repositório real', () {
    late BancoLocal banco;
    late VeiculoRepositorioLocal veiculos;
    late RegistrosLocais registros;
    late FinanceiroLocais fin;
    late String carro;
    late String outro;

    setUp(() async {
      banco = bancoVazio();
      veiculos = VeiculoRepositorioLocal(banco);
      registros = RegistrosLocais(veiculos);
      fin = FinanceiroLocais(registros);
      outro = await veiculos.cadastrar(flex('Fiat Uno', 'DEF4G56'));
      carro = await veiculos.cadastrar(flex('Audi A3', 'ABC1D23'));
      for (final v in [carro, outro]) {
        await registros.ajustarDataLeituraInicial(v, DateTime(2026, 1, 1));
      }
    });
    tearDown(() => banco.close());

    Future<void> abrir(WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 6000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final controlador = ControladorGaragem(veiculos);
      addTearDown(controlador.dispose);
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        MaterialApp(
          home: RelatoriosPage(
            controlador: controlador,
            registros: registros,
            relogio: () => agora,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    DadosDespesa despesa(int valor, DateTime quando, {int? km}) => DadosDespesa(
      dataHora: quando,
      categoria: CategoriaDespesa.seguro,
      valorCentavos: valor,
      km: km,
    );

    List<dynamic> serieDoGrafico(WidgetTester t) =>
        t.widget<GraficoGastos>(find.byType(GraficoGastos)).serie;

    testWidgets('só despesa avulsa: gráfico aparece, sem cartão antigo', (
      tester,
    ) async {
      await fin.salvarDespesa(carro, despesa(30000, d(5)));
      await fin.salvarDespesa(outro, despesa(99900, d(6))); // outro veículo
      await abrir(tester);
      expect(find.text('Custo por km'), findsNothing);
      expect(find.byType(GraficoGastos), findsOneWidget);
      final s = serieDoGrafico(tester).last as TotaisMensais;
      expect((s.combustivelCentavos, s.manutencaoCentavos), (0, 0));
      expect(s.avulsasCentavos, 30000); // filtro por veículo
      expect(find.text('Despesas avulsas'), findsWidgets); // legenda
      expect(
        tester.widget<Text>(find.byKey(const Key('fin_despesas_totais'))).data,
        'R\$ 300,00',
      );
    });

    testWidgets('exclusão reversível reflete no gráfico e no painel', (
      tester,
    ) async {
      final id = await fin.salvarDespesa(carro, despesa(30000, d(5)));
      await fin.salvarDespesa(carro, despesa(10000, d(6)));
      await fin.excluirDespesa(id);
      await abrir(tester);
      expect(
        (serieDoGrafico(tester).last as TotaisMensais).avulsasCentavos,
        10000,
      );
      await fin.desfazerExclusaoDespesa(id);
      await abrir(tester);
      expect(
        (serieDoGrafico(tester).last as TotaisMensais).avulsasCentavos,
        40000,
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('fin_despesas_totais'))).data,
        'R\$ 400,00',
      );
    });
  });
}
