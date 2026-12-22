import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/apresentacao/abastecimento_page.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/apresentacao/cadastro_veiculo_page.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/registros_locais.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/registros.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart'
    hide Veiculo;

import 'registros_test.dart' show bancoVazio, flex;

String texto(WidgetTester tester, String chave) => tester
    .widget<TextField>(
      find.descendant(
        of: find.byKey(Key(chave)),
        matching: find.byType(TextField),
      ),
    )
    .controller!
    .text;

Future<void> tocar(WidgetTester tester, Finder alvo) async {
  await tester.ensureVisible(alvo);
  await tester.pumpAndSettle();
  await tester.tap(alvo);
  await tester.pumpAndSettle();
}

void main() {
  late BancoLocal banco;
  late VeiculoRepositorioLocal veiculos;
  late RegistrosLocais registros;

  setUp(() {
    banco = bancoVazio();
    veiculos = VeiculoRepositorioLocal(banco);
    registros = RegistrosLocais(veiculos);
  });
  tearDown(() => banco.close());

  Future<void> abrir(WidgetTester tester, {Abastecimento? editar}) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final veiculo = (await veiculos.listarAtivos()).single;
    await tester.pumpWidget(
      MaterialApp(
        home: AbastecimentoPage(
          repositorio: veiculos,
          registros: registros,
          veiculo: veiculo,
          abastecimento: editar,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('abastecimento com 3 casas é exibido e salvo sem arredondar', (
    tester,
  ) async {
    final carro = await veiculos.cadastrar(flex());
    final id = await registros.salvarAbastecimento(
      carro,
      DadosAbastecimento(
        dataHora: DateTime.now(),
        km: 10400,
        combustivel: Combustivel.etanol,
        quantidadeMilesimos: 11995,
        precoMilesimos: 9990,
        totalCentavos: 11983,
        tanqueCheio: true,
      ),
    );
    await abrir(
      tester,
      editar: (await registros.listarAbastecimentos(carro)).single,
    );
    expect(texto(tester, 'campo_quantidade'), '11,995');
    expect(texto(tester, 'campo_preco'), '9,990');
    expect(texto(tester, 'campo_total'), '119,83');

    await tester.enterText(find.widgetWithText(TextField, 'Observação'), 'ok');
    await tocar(tester, find.text('Salvar abastecimento'));
    final salvo = (await registros.listarAbastecimentos(carro)).single;
    expect(salvo.id, id);
    expect(salvo.quantidadeMilesimos, 11995);
    expect(salvo.precoMilesimos, 9990);
    expect(salvo.totalCentavos, 11983);
    expect(salvo.observacao, 'Ok');
  });

  testWidgets('digitação mascarada calcula o total uma vez, sem laço', (
    tester,
  ) async {
    await veiculos.cadastrar(flex());
    await abrir(tester);
    await tester.enterText(find.byKey(const Key('campo_quantidade')), '11995');
    await tester.enterText(find.byKey(const Key('campo_preco')), '9990');
    await tester.pump();
    expect(texto(tester, 'campo_quantidade'), '11,995');
    expect(texto(tester, 'campo_preco'), '9,990');
    expect(texto(tester, 'campo_total'), '119,83');
    expect(find.text('calculado'), findsOneWidget);

    // Total digitado com o preço: os litros são calculados e o preço fica.
    await tester.enterText(find.byKey(const Key('campo_quantidade')), '');
    await tester.enterText(find.byKey(const Key('campo_total')), '10000');
    await tester.pump();
    expect(texto(tester, 'campo_total'), '100,00');
    expect(texto(tester, 'campo_preco'), '9,990');
    expect(texto(tester, 'campo_quantidade'), '10,010');
  });

  testWidgets('odômetro não recebe máscara monetária', (tester) async {
    await veiculos.cadastrar(flex());
    await abrir(tester);
    await tester.enterText(find.byKey(const Key('campo_km')), '27664');
    await tester.pump();
    expect(texto(tester, 'campo_km'), '27664');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
  });

  testWidgets('cadastro: capitalização e máscara da capacidade do tanque', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(home: CadastroVeiculoPage(repositorio: veiculos)),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('campo_apelido')), 'meu carro');
    await tester.enterText(find.byKey(const Key('campo_modelo')), 'civic EXL');
    await tester.enterText(find.byKey(const Key('campo_tanque')), '50000');
    await tester.enterText(find.byKey(const Key('campo_placa')), 'abc1d23');
    await tester.pump();
    expect(texto(tester, 'campo_apelido'), 'Meu carro');
    expect(texto(tester, 'campo_modelo'), 'Civic EXL');
    expect(texto(tester, 'campo_tanque'), '50,000');
    // A placa mantém a máscara própria, sem capitalização de frase.
    expect(texto(tester, 'campo_placa'), 'ABC-1D23');
  });
}
