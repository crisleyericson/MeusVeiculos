import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/apresentacao/extrato_page.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/dominio/categorias.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/dominio/extrato.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/dominio/lancamentos.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/manutencoes.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/registros.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo.dart';

final agora = DateTime(2026, 12, 22, 10);
const carro = Veiculo(id: 'v1', ativo: true, principal: true, apelido: 'Fit');
const moto = Veiculo(id: 'v2', ativo: true, principal: false, apelido: 'Moto');

List<ItemExtrato> dados() => montarExtrato(
  abastecimentos: [
    Abastecimento(
      id: 'a1',
      veiculoId: 'v1',
      posto: 'Posto Exemplo',
      dataHora: DateTime(2026, 12, 5, 8),
      km: 100,
      combustivel: Combustivel.etanol,
      quantidadeMilesimos: 1000,
      precoMilesimos: 1000,
      totalCentavos: 26000,
      tanqueCheio: true,
    ),
  ],
  manutencoes: [
    Manutencao(
      id: 'm1',
      veiculoId: 'v1',
      dataHora: DateTime(2026, 12, 8, 9),
      km: 120,
      tipo: TipoManutencao.preventiva,
      categoria: CategoriaManutencao.oleo,
      totalCentavos: 31000,
    ),
  ],
  despesas: [
    Despesa(
      id: 'd1',
      veiculoId: 'v1',
      dataHora: DateTime(2026, 12, 10, 14, 30),
      categoria: CategoriaDespesa.seguro,
      valorCentavos: 18990,
      estabelecimento: 'Seguradora Exemplo',
    ),
    Despesa(
      id: 'd2',
      veiculoId: 'v2',
      dataHora: DateTime(2026, 11, 20, 9),
      categoria: CategoriaDespesa.pedagios,
      valorCentavos: 8250,
    ),
  ],
  receitas: [
    Receita(
      id: 'r1',
      veiculoId: 'v1',
      dataHora: DateTime(2026, 12, 15, 19),
      categoria: CategoriaReceita.entregas,
      valorCentavos: 62000,
    ),
    Receita(
      id: 'r2',
      veiculoId: 'v1',
      dataHora: DateTime(2026, 12, 16, 8),
      categoria: CategoriaReceita.reembolsos,
      valorCentavos: 15000,
    ),
  ],
);

Future<void> tocar(WidgetTester tester, Finder alvo) async {
  await tester.ensureVisible(alvo);
  await tester.pumpAndSettle();
  await tester.tap(alvo);
  await tester.pumpAndSettle();
}

String total(WidgetTester t, String chave) =>
    t.widget<Text>(find.byKey(Key(chave))).data!;

void main() {
  Future<void> abrir(
    WidgetTester tester, {
    List<ItemExtrato>? itens,
    Future<void> Function(ItemExtrato)? aoAbrir,
    String? veiculo,
  }) async {
    tester.view.physicalSize = const Size(800, 3600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: ExtratoFinanceiroPage(
          carregar: () async => itens ?? dados(),
          veiculos: const [carro, moto],
          idVeiculoInicial: veiculo,
          aoAbrir: aoAbrir,
          agora: () => agora,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('mês atual: os quatro tipos, com sinal e rótulo do tipo', (
    tester,
  ) async {
    await abrir(tester);
    expect(
      tester.widget<Text>(find.byKey(const Key('rotulo_periodo'))).data,
      'Dezembro 2026',
    );
    expect(find.byKey(const Key('extrato_despesa_d1')), findsOneWidget);
    expect(find.byKey(const Key('extrato_receita_r1')), findsOneWidget);
    expect(find.byKey(const Key('extrato_combustivel_a1')), findsOneWidget);
    expect(find.byKey(const Key('extrato_manutencao_m1')), findsOneWidget);
    // Novembro fica de fora do mês atual.
    expect(find.byKey(const Key('extrato_despesa_d2')), findsNothing);

    expect(find.text('− R\$ 189,90'), findsOneWidget);
    expect(find.text('+ R\$ 620,00'), findsOneWidget);
    expect(find.text('− R\$ 260,00'), findsOneWidget);
    expect(find.text('− R\$ 310,00'), findsOneWidget);
    // Rótulo textual acompanha o sinal.
    expect(find.textContaining('Despesa ·'), findsOneWidget);
    expect(find.textContaining('Receita ·'), findsWidgets);
    expect(find.textContaining('Combustível ·'), findsOneWidget);
    expect(find.textContaining('Manutenção ·'), findsOneWidget);
    expect(find.textContaining('reembolso'), findsOneWidget);
  });

  testWidgets('totais: despesas, receitas e saldo do filtro', (tester) async {
    await abrir(tester);
    expect(total(tester, 'total_despesas'), '− R\$ 759,90');
    expect(total(tester, 'total_receitas'), '+ R\$ 770,00');
    expect(total(tester, 'total_saldo'), '+ R\$ 10,10');
  });

  testWidgets('saldo negativo traz o rótulo textual', (tester) async {
    await abrir(
      tester,
      itens: montarExtrato(
        despesas: [
          Despesa(
            id: 'x',
            veiculoId: 'v1',
            dataHora: DateTime(2026, 12, 2),
            categoria: CategoriaDespesa.ipva,
            valorCentavos: 5000,
          ),
        ],
      ),
    );
    expect(total(tester, 'total_saldo'), '− R\$ 50,00');
    expect(find.text('Saldo (negativo)'), findsOneWidget);
  });

  testWidgets('filtra por tipo e por categoria', (tester) async {
    await abrir(tester);
    await tocar(tester, find.byKey(const Key('tipo_receita')));
    expect(find.byKey(const Key('extrato_receita_r1')), findsOneWidget);
    expect(find.byKey(const Key('extrato_despesa_d1')), findsNothing);
    expect(total(tester, 'total_despesas'), '− R\$ 0,00');

    await tocar(tester, find.byKey(const Key('filtro_categoria')));
    await tocar(tester, find.text('Entregas').last);
    expect(find.byKey(const Key('extrato_receita_r1')), findsOneWidget);
    expect(find.byKey(const Key('extrato_receita_r2')), findsNothing);
  });

  testWidgets('filtra por veículo e navega entre períodos', (tester) async {
    await abrir(tester);
    await tocar(tester, find.byKey(const Key('periodo_anterior')));
    expect(find.byKey(const Key('extrato_despesa_d2')), findsOneWidget);
    expect(find.byKey(const Key('extrato_despesa_d1')), findsNothing);

    await tocar(tester, find.byKey(const Key('filtro_veiculo')));
    await tocar(tester, find.text('Fit').last);
    expect(find.byKey(const Key('extrato_despesa_d2')), findsNothing);
    await tocar(tester, find.byKey(const Key('filtro_veiculo')));
    await tocar(tester, find.text('Moto').last);
    expect(find.byKey(const Key('extrato_despesa_d2')), findsOneWidget);
  });

  testWidgets('"Tudo" mostra todo o histórico', (tester) async {
    await abrir(tester);
    await tocar(tester, find.byKey(const Key('relatorios_periodo_tudo')));
    expect(find.byKey(const Key('extrato_despesa_d2')), findsOneWidget);
    expect(find.byKey(const Key('extrato_despesa_d1')), findsOneWidget);
  });

  testWidgets('busca por estabelecimento e estado de busca sem resultado', (
    tester,
  ) async {
    await abrir(tester);
    await tester.enterText(
      find.byKey(const Key('busca_extrato')),
      'seguradora',
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('extrato_despesa_d1')), findsOneWidget);
    expect(find.byKey(const Key('extrato_receita_r1')), findsNothing);

    await tester.enterText(find.byKey(const Key('busca_extrato')), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('Nada encontrado para estes filtros.'), findsOneWidget);
  });

  testWidgets('estado vazio orienta a registrar', (tester) async {
    await abrir(tester, itens: const []);
    expect(find.textContaining('Registre uma despesa'), findsOneWidget);
  });

  testWidgets('tocar em um item delega a abertura e recarrega', (tester) async {
    final abertos = <String>[];
    await abrir(tester, aoAbrir: (i) async => abertos.add(i.id));
    await tocar(tester, find.byKey(const Key('extrato_despesa_d1')));
    expect(abertos, ['d1']);
  });

  testWidgets('rótulo semântico descreve tipo, valor e categoria', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await abrir(tester);
    expect(
      find.bySemanticsLabel(RegExp('Despesa, saída de R\\\$ 189,90, Seguro')),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(RegExp('Receita, entrada de R\\\$ 620,00')),
      findsOneWidget,
    );
    handle.dispose();
  });
}
