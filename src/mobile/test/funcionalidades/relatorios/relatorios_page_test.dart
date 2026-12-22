import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/inicio/apresentacao/inicio_page.dart';
import 'package:meus_veiculos/funcionalidades/inicio/apresentacao/inicio_shell.dart';
import 'package:meus_veiculos/funcionalidades/relatorios/apresentacao/relatorios_page.dart';
import 'package:meus_veiculos/funcionalidades/relatorios/dados/carregador_relatorio.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/apresentacao/estado_garagem.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/registros_locais.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart'
    hide Veiculo;

import '../veiculos/registros_test.dart' show bancoVazio, flex;
import 'semente_relatorios.dart';

final _agora = DateTime(2026, 12, 22, 12);

void main() {
  late BancoLocal banco;
  late VeiculoRepositorioLocal veiculos;
  late RegistrosLocais registros;
  late String carro;

  setUp(() async {
    banco = bancoVazio();
    veiculos = VeiculoRepositorioLocal(banco);
    registros = RegistrosLocais(veiculos);
    carro = await veiculos.cadastrar(flex('Honda Fit', 'ABC1D23'));
  });
  tearDown(() => banco.close());

  Future<void> abrir(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controlador = ControladorGaragem(veiculos);
    addTearDown(controlador.dispose);
    await tester.pumpAndSettle();
    await tester.pumpWidget(
      MaterialApp(
        home: RelatoriosPage(
          controlador: controlador,
          registros: registros,
          relogio: () => _agora,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('abre com veículo principal e mês atual, rótulo seguro', (
    tester,
  ) async {
    await popularVeiculoFicticio(registros, carro);
    await abrir(tester);
    expect(find.text('Honda Fit'), findsOneWidget);
    expect(find.text('Dezembro 2026'), findsOneWidget);
    expect(find.text('Total registrado no app'), findsOneWidget);
    expect(find.textContaining('Não inclui despesas avulsas'), findsOneWidget);
    expect(
      find.textContaining('custo total', findRichText: true),
      findsNothing,
    );
    expect(find.textContaining('Custo do veículo'), findsNothing);
    expect(find.byKey(chaveRelatoriosTotal), findsOneWidget);
  });

  testWidgets('período sem registros mostra estado vazio e leva a "Tudo"', (
    tester,
  ) async {
    await popularVeiculoFicticio(registros, carro);
    await abrir(tester);
    for (var i = 0; i < 12; i++) {
      await tester.tap(find.byKey(chaveRelatoriosAnterior));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.text('Dezembro 2025'), findsOneWidget);
    expect(find.byKey(chaveRelatoriosVazio), findsOneWidget);
    await tester.tap(find.text('Ver todo o histórico'));
    await tester.pumpAndSettle();
    expect(find.byKey(chaveRelatoriosVazio), findsNothing);
    expect(find.byKey(chaveRelatoriosTotal), findsOneWidget);
  });

  testWidgets('próximo período fica desabilitado no mês atual', (tester) async {
    await popularVeiculoFicticio(registros, carro);
    await abrir(tester);
    final proximo = tester.widget<IconButton>(
      find.byKey(chaveRelatoriosProximo),
    );
    expect(proximo.onPressed, isNull);
  });

  testWidgets('referência zero não gera percentual', (tester) async {
    await popularVeiculoFicticio(registros, carro);
    await abrir(tester);
    await tester.tap(find.byKey(const Key('relatorios_periodo_anual')));
    await tester.pumpAndSettle();
    // 2025 não tem registros: sem referência, e sem "%".
    expect(find.textContaining('Sem referência'), findsWidgets);
    expect(find.textContaining('▲ +'), findsNothing);
  });

  testWidgets('atípico é sinalizado e a média alternativa é rotulada', (
    tester,
  ) async {
    await popularVeiculoFicticio(registros, carro);
    await abrir(tester);
    await tester.tap(find.byKey(const Key('relatorios_periodo_tudo')));
    await tester.pumpAndSettle();
    expect(find.text('Consumo médio'), findsOneWidget);
    expect(find.textContaining('pode ser um consumo atípico'), findsOneWidget);
    expect(find.textContaining('nenhum registro foi alterado'), findsOneWidget);
    await tester.tap(find.byKey(chaveRelatoriosIgnorarAtipicos));
    await tester.pumpAndSettle();
    expect(find.text('Consumo médio (sem atípicos)'), findsOneWidget);
    expect(find.textContaining('difere da média do Início'), findsOneWidget);
    expect(find.text('12,0 km/L'), findsOneWidget);
  });

  testWidgets('sem consumo válido mostra indisponível com motivo', (
    tester,
  ) async {
    await abrir(tester);
    expect(find.text('Indisponível'), findsWidgets);
    expect(
      find.textContaining('Nenhum abastecimento de tanque cheio'),
      findsOneWidget,
    );
  });

  testWidgets('Todos os veículos soma gastos e bloqueia consumo', (
    tester,
  ) async {
    await popularVeiculoFicticio(registros, carro);
    final outro = await veiculos.cadastrar(flex('Moto', 'XYZ9K88'));
    await registros.ajustarDataLeituraInicial(outro, DateTime(2026, 1, 1));
    await abrir(tester);
    await tester.tap(find.byKey(chaveRelatoriosVeiculo));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Todos os veículos'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('não são somados entre veículos'),
      findsOneWidget,
    );
    expect(find.text('Evolução do consumo'), findsNothing);
  });

  testWidgets('atalho no Início abre Relatórios', (tester) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controlador = ControladorGaragem(veiculos);
    addTearDown(controlador.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: InicioShell(
          controlador: controlador,
          repositorio: veiculos,
          registros: registros,
          aoAbrirBackup: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(chaveInicioRelatorios));
    await tester.pumpAndSettle();
    expect(find.byKey(chaveRelatoriosPage), findsOneWidget);
  });

  Future<void> abrirCom(WidgetTester tester, Size tamanho, double fonte) async {
    tester.view.physicalSize = tamanho;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controlador = ControladorGaragem(veiculos);
    addTearDown(controlador.dispose);
    await tester.pumpAndSettle();
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(fonte)),
          child: child!,
        ),
        home: RelatoriosPage(
          controlador: controlador,
          registros: registros,
          relogio: () => _agora,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('relatorios_periodo_tudo')));
    await tester.pumpAndSettle();
  }

  testWidgets('fonte ampliada (2x) não estoura o layout', (tester) async {
    await popularVeiculoFicticio(registros, carro);
    await abrirCom(tester, const Size(400, 6000), 2.0);
    expect(tester.takeException(), isNull);
    expect(find.text('Total registrado no app'), findsOneWidget);
  });

  testWidgets('paisagem não estoura o layout', (tester) async {
    await popularVeiculoFicticio(registros, carro);
    await abrirCom(tester, const Size(900, 5000), 1.0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('gráficos têm rótulo de acessibilidade e "Ver valores"', (
    tester,
  ) async {
    await popularVeiculoFicticio(registros, carro);
    final semantica = tester.ensureSemantics();
    await abrirCom(tester, const Size(800, 6000), 1.0);
    expect(
      find.bySemanticsLabel(
        RegExp(r'Evolução do consumo \(km/L\)\. 13 intervalos'),
      ),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(RegExp(r'Gastos por mês\. ')), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp(r'Evolução do odômetro\. ')),
      findsOneWidget,
    );
    expect(find.text('Ver valores'), findsWidgets);
    await tester.tap(find.text('Ver valores').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('/2026'), findsWidgets);
    semantica.dispose();
  });

  testWidgets('"Personalizado" abre o seletor a partir de "Tudo"', (
    tester,
  ) async {
    await popularVeiculoFicticio(registros, carro);
    await abrir(tester);
    await tester.tap(find.byKey(const Key('relatorios_periodo_tudo')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('relatorios_periodo_personalizado')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Período do relatório'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.byKey(chaveRelatoriosPage), findsOneWidget);
  });

  testWidgets('"Ver valores" do odômetro traz o motivo da correção', (
    tester,
  ) async {
    await popularVeiculoFicticio(registros, carro);
    await registros.registrarLeitura(
      carro,
      km: 15000,
      dataHora: DateTime(2026, 12, 20, 9),
      motivoCorrecao: 'painel trocado',
    );
    await abrirCom(tester, const Size(800, 6000), 1.0);
    final expansores = find.text('Ver valores');
    for (var i = 0; i < expansores.evaluate().length; i++) {
      await tester.ensureVisible(expansores.at(i));
      await tester.tap(expansores.at(i));
      await tester.pumpAndSettle();
    }
    expect(find.textContaining('correção: painel trocado'), findsOneWidget);
  });

  test('carregador é somente leitura: nada é gravado', () async {
    await popularVeiculoFicticio(registros, carro);
    Future<List<int>> contagens() async => [
      (await banco.select(banco.abastecimentos).get()).length,
      (await banco.select(banco.manutencoes).get()).length,
      (await banco.select(banco.leiturasOdometro).get()).length,
    ];
    final antes = await contagens();
    final atualizacoes = [
      for (final a in await banco.select(banco.abastecimentos).get())
        a.atualizadoEm,
    ];
    final c = CarregadorRelatorio(registros);
    await c.veiculo(carro);
    await c.todos([carro]);
    expect(await contagens(), antes);
    expect([
      for (final a in await banco.select(banco.abastecimentos).get())
        a.atualizadoEm,
    ], atualizacoes);
    expect(banco.schemaVersion, 6);
  });

  test('excluído sai do relatório e desfazer volta', () async {
    await popularVeiculoFicticio(registros, carro);
    final c = CarregadorRelatorio(registros);
    final antes = (await c.veiculo(carro)).abastecimentos;
    await registros.excluirAbastecimento(antes.first.id);
    expect((await c.veiculo(carro)).abastecimentos.length, antes.length - 1);
    await registros.desfazerExclusao(antes.first.id);
    expect((await c.veiculo(carro)).abastecimentos.length, antes.length);
  });
}
