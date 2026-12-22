import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/dominio/categorias.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/dominio/lancamentos.dart';
import 'package:meus_veiculos/funcionalidades/relatorios/apresentacao/cartoes_financeiros.dart';
import 'package:meus_veiculos/funcionalidades/relatorios/dominio/indicadores_financeiros.dart';
import 'package:meus_veiculos/funcionalidades/relatorios/dominio/periodo.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/manutencoes.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/registros.dart';

DateTime dia(int d, [int m = 12]) => DateTime(2026, m, d, 12);

Abastecimento abast(int c, DateTime d) => Abastecimento(
  id: 'a$c${d.day}${d.month}',
  veiculoId: 'v1',
  dataHora: d,
  km: 0,
  combustivel: Combustivel.etanol,
  quantidadeMilesimos: 1,
  precoMilesimos: 1,
  totalCentavos: c,
  tanqueCheio: true,
);

Manutencao manut(int c, DateTime d) => Manutencao(
  id: 'm$c${d.day}${d.month}',
  veiculoId: 'v1',
  dataHora: d,
  km: 0,
  tipo: TipoManutencao.preventiva,
  categoria: CategoriaManutencao.oleo,
  totalCentavos: c,
);

Despesa desp(int c, DateTime d, [CategoriaFinanceira? cat]) => Despesa(
  id: 'd$c${d.day}${d.month}',
  veiculoId: 'v1',
  dataHora: d,
  categoria: cat ?? CategoriaDespesa.seguro,
  valorCentavos: c,
);

Receita rec(int c, DateTime d, [CategoriaFinanceira? cat]) => Receita(
  id: 'r$c${d.day}${d.month}',
  veiculoId: 'v1',
  dataHora: d,
  categoria: cat ?? CategoriaReceita.entregas,
  valorCentavos: c,
);

Leitura leitura(int km, DateTime d, {String? correcao}) => Leitura(
  id: 'l$km',
  dataHora: d,
  km: km,
  origem: OrigemLeitura.avulsa,
  motivoCorrecao: correcao,
);

RelatorioFinanceiro relatorio(DadosFinanceiros dados) =>
    montarRelatorioFinanceiro(dados, Periodo.mensal(2026, 12), dia(22));

Future<void> mostrar(WidgetTester tester, RelatorioFinanceiro r) async {
  tester.view.physicalSize = const Size(800, 6000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(child: PainelFinanceiro(relatorio: r)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

String texto(WidgetTester t, String chave) =>
    t.widget<Text>(find.byKey(Key(chave))).data!;

final completo = DadosFinanceiros(
  abastecimentos: [abast(52000, dia(2)), abast(40000, dia(5, 11))],
  manutencoes: [manut(31000, dia(4))],
  despesas: [
    desp(18990, dia(5)),
    desp(6400, dia(6), CategoriaDespesa.estacionamento),
    desp(8250, dia(7), CategoriaDespesa.pedagios),
    desp(4360, dia(8), CategoriaDespesa.lavagem),
  ],
  receitas: [
    rec(148000, dia(9), CategoriaReceita.passageiros),
    rec(62000, dia(10)),
    rec(15000, dia(11), CategoriaReceita.reembolsos),
    rec(190000, dia(9, 11)),
  ],
  leituras: [leitura(10000, dia(30, 11)), leitura(11350, dia(31))],
);

void main() {
  _distribuicaoAmpliada();
  _cartoesEmpilhaveis();
  testWidgets(
    'com receitas: totais, saldo e custos por km com rótulos distintos',
    (tester) async {
      await mostrar(tester, relatorio(completo));
      expect(find.text('Despesas totais registradas'), findsOneWidget);
      expect(texto(tester, 'fin_despesas_totais'), 'R\$ 1.210,00');
      expect(texto(tester, 'fin_combustivel'), 'R\$ 520,00');
      expect(texto(tester, 'fin_manutencao'), 'R\$ 310,00');
      expect(texto(tester, 'fin_avulsas'), 'R\$ 380,00');
      expect(texto(tester, 'fin_receitas'), 'R\$ 2.250,00');
      expect(texto(tester, 'fin_saldo'), '+ R\$ 1.040,00');
      expect(find.text('Saldo positivo'), findsOneWidget);
      expect(texto(tester, 'fin_bruto_valor'), 'R\$ 0,896/km');
      expect(texto(tester, 'fin_liquido_valor'), '+ R\$ 0,770/km');
      expect(find.text('Custo bruto por km (só despesas)'), findsOneWidget);
      expect(
        find.text('Resultado líquido por km (receitas − despesas)'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Só combustível: R\$ 0,385/km'),
        findsOneWidget,
      );
      // Nota que substitui "Não inclui despesas avulsas".
      expect(find.textContaining('Não inclui depreciação'), findsOneWidget);
      expect(find.textContaining('Não inclui despesas avulsas'), findsNothing);
      expect(find.textContaining('Total registrado no app'), findsNothing);
      expect(find.textContaining('custo total'), findsNothing);
    },
  );

  testWidgets('reembolso aparece separado das receitas operacionais', (
    tester,
  ) async {
    await mostrar(tester, relatorio(completo));
    expect(
      find.textContaining('Operacionais R\$ 2.100,00 · reembolsos R\$ 150,00'),
      findsOneWidget,
    );
    expect(find.text('Reembolso'), findsOneWidget);
    expect(find.text('Reembolso (reembolso)'), findsNothing);
  });

  testWidgets(
    'comparativo de saldo com referência negativa não mostra percentual',
    (tester) async {
      final dados = DadosFinanceiros(
        despesas: [desp(30000, dia(10, 11)), desp(10000, dia(10))],
        receitas: [rec(10000, dia(10, 11)), rec(50000, dia(10))],
      );
      await mostrar(tester, relatorio(dados));
      expect(
        find.textContaining('Sem referência (anterior: − R\$ 200,00)'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'sem receitas no período: sem saldo nem líquido, com orientação',
    (tester) async {
      final dados = DadosFinanceiros(
        despesas: [desp(30000, dia(5))],
        leituras: [leitura(10000, dia(30, 11)), leitura(11000, dia(31))],
      );
      await mostrar(tester, relatorio(dados));
      expect(find.byKey(const Key('fin_saldo')), findsNothing);
      expect(find.byKey(const Key('fin_receitas')), findsNothing);
      expect(find.byKey(const Key('fin_custo_liquido')), findsNothing);
      expect(find.byKey(const Key('fin_sem_receitas')), findsOneWidget);
      expect(texto(tester, 'fin_bruto_valor'), 'R\$ 0,300/km');
    },
  );

  testWidgets('distância estimada: indisponível com motivo, nunca zero', (
    tester,
  ) async {
    final dados = DadosFinanceiros(
      despesas: [desp(30000, dia(5))],
      receitas: [rec(80000, dia(6))],
      leituras: [
        leitura(10000, dia(30, 11)),
        leitura(9000, dia(10), correcao: 'Painel trocado'),
        leitura(9500, dia(31)),
      ],
    );
    await mostrar(tester, relatorio(dados));
    expect(find.byKey(const Key('fin_bruto_valor')), findsNothing);
    expect(find.byKey(const Key('fin_liquido_valor')), findsNothing);
    expect(find.text('Indisponível'), findsNWidgets(2));
    expect(find.textContaining('distância é estimada'), findsNWidgets(2));
    expect(find.textContaining('R\$ 0,000'), findsNothing);
    // Receitas e saldo continuam disponíveis.
    expect(texto(tester, 'fin_saldo'), '+ R\$ 500,00');
  });

  testWidgets('amostra pequena é sinalizada', (tester) async {
    final dados = DadosFinanceiros(
      despesas: [desp(8000, dia(5))],
      leituras: [leitura(10000, dia(30, 11)), leitura(10080, dia(31))],
    );
    await mostrar(tester, relatorio(dados));
    expect(find.byKey(const Key('fin_amostra_pequena')), findsOneWidget);
  });

  testWidgets('saldo negativo: sinal, rótulo e cor de erro', (tester) async {
    final dados = DadosFinanceiros(
      despesas: [desp(60000, dia(5))],
      receitas: [rec(10000, dia(6))],
    );
    await mostrar(tester, relatorio(dados));
    expect(texto(tester, 'fin_saldo'), '− R\$ 500,00');
    expect(find.text('Saldo negativo'), findsOneWidget);
  });

  testWidgets('distribuições com percentuais e valores por extenso', (
    tester,
  ) async {
    await mostrar(tester, relatorio(completo));
    expect(find.text('R\$ 520,00 · 43%'), findsOneWidget);
    expect(find.text('R\$ 310,00 · 26%'), findsOneWidget);
    expect(find.text('R\$ 380,00 · 31%'), findsOneWidget);
    expect(find.text('R\$ 1.480,00 · 66%'), findsOneWidget);
  });

  testWidgets('gráfico: resumo semântico e tabela alternativa', (tester) async {
    final handle = tester.ensureSemantics();
    await mostrar(tester, relatorio(completo));
    expect(find.byKey(const Key('fin_grafico')), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        RegExp(
          r'dez/26: despesas de R\$ 1\.210,00 e receitas de R\$ 2\.250,00',
        ),
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('fin_grafico_tabela')));
    await tester.pumpAndSettle();
    expect(find.text('1.210,00'), findsWidgets);
    handle.dispose();
  });

  testWidgets('período vazio: nenhum gráfico nem distribuição, sem erro', (
    tester,
  ) async {
    await mostrar(tester, relatorio(const DadosFinanceiros()));
    expect(texto(tester, 'fin_despesas_totais'), 'R\$ 0,00');
    expect(find.byKey(const Key('fin_distribuicao_despesas')), findsNothing);
    expect(find.byKey(const Key('fin_distribuicao_receitas')), findsNothing);
    expect(find.text('Indisponível'), findsOneWidget);
  });

  test('formatarReaisMilesimos', () {
    expect(formatarReaisMilesimos(896), 'R\$ 0,896');
    expect(formatarReaisMilesimos(-500), '− R\$ 0,500');
    expect(formatarReaisMilesimos(1234), 'R\$ 1,234');
  });
}

void _distribuicaoAmpliada() {
  testWidgets(
    'regressão: fonte 200% em 360 dp não quebra valores nem palavras da distribuição',
    (tester) async {
      tester.view.physicalSize = const Size(360, 6000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              child: PainelFinanceiro(relatorio: relatorio(completo)),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final valores = find.byKey(const Key('valor_distribuicao'));
      expect(valores, findsWidgets);
      // Linha de 24 px de fonte ≈ 30 px: o valor ("R$ 1.420,00 · 90%") pode
      // quebrar no espaço antes do percentual (2 linhas), nunca no meio do
      // número (o que antes gerava 3 ou 4 linhas).
      for (final e in valores.evaluate()) {
        expect(tester.getSize(find.byWidget(e.widget)).height, lessThan(70));
      }
      expect(find.text('Reembolso'), findsOneWidget);
      expect(tester.getSize(find.text('Reembolso')).height, lessThan(40));
    },
  );
}

void _cartoesEmpilhaveis() {
  Future<void> abrirCom(WidgetTester tester, Size tela, double fonte) async {
    tester.view.physicalSize = tela;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(fonte)),
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            child: PainelFinanceiro(relatorio: relatorio(completo)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Combustível e Manutenção ficam lado a lado em tela normal', (
    tester,
  ) async {
    await abrirCom(tester, const Size(800, 6000), 1);
    expect(find.byKey(const Key('cartoes_empilhados')), findsNothing);
  });

  testWidgets('fonte 200% empilha os cartões sem quebrar os títulos', (
    tester,
  ) async {
    await abrirCom(tester, const Size(360, 6000), 2);
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('cartoes_empilhados')), findsOneWidget);
    expect(tester.getSize(find.text('Combustível').first).height, lessThan(50));
    expect(tester.getSize(find.text('Manutenção').first).height, lessThan(50));
  });
}
