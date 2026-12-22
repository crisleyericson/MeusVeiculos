import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/apresentacao/componentes_veiculo.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/apresentacao/detalhes_veiculo_page.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/apresentacao/seletor_marcas.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/registros_locais.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/registros.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo_repositorio.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart'
    hide Veiculo;

import 'registros_test.dart' show bancoVazio, flex;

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

  Future<void> abrirDetalhes(WidgetTester tester) async {
    final veiculo = (await veiculos.listarAtivos()).single;
    await tester.pumpWidget(
      MaterialApp(
        home: DetalhesVeiculoPage(
          veiculo: veiculo,
          repositorio: veiculos,
          registros: registros,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('abastece com total calculado, exclui e desfaz', (tester) async {
    await veiculos.cadastrar(flex());
    await abrirDetalhes(tester);

    await tocar(tester, find.text('Abastecer'));
    await tester.enterText(find.byKey(const Key('campo_km')), '10400');
    await tocar(tester, find.widgetWithText(ChoiceChip, 'Etanol'));
    await tester.enterText(find.byKey(const Key('campo_quantidade')), '40000');
    await tester.enterText(find.byKey(const Key('campo_preco')), '5899');
    await tester.pump();
    expect(find.text('235,96'), findsOneWidget);
    expect(find.text('calculado'), findsOneWidget);
    await tocar(tester, find.text('Salvar abastecimento'));

    expect(find.text('10.400 km'), findsOneWidget);
    expect(find.text('R\$ 235,96'), findsOneWidget);

    await tocar(tester, find.text('Ver histórico ›'));
    await tocar(tester, find.text('Etanol'));
    await tocar(tester, find.text('Excluir'));
    expect(find.text('Nenhum abastecimento registrado.'), findsOneWidget);
    await tocar(tester, find.text('Desfazer'));
    expect(find.text('Etanol'), findsOneWidget);
  });

  testWidgets('sair do abastecimento preenchido pede confirmação', (
    tester,
  ) async {
    await veiculos.cadastrar(flex());
    await abrirDetalhes(tester);
    await tocar(tester, find.text('Abastecer'));
    await tester.enterText(find.byKey(const Key('campo_km')), '10400');
    await tester.pump();

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Descartar alterações?'), findsOneWidget);
    await tocar(tester, find.text('Continuar editando'));
    expect(find.text('10.400'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Descartar'));
    expect(find.text('Novo abastecimento'), findsNothing);
  });

  testWidgets('odômetro menor pede correção com motivo', (tester) async {
    await veiculos.cadastrar(flex());
    await abrirDetalhes(tester);

    await tocar(tester, find.text('Atualizar odômetro'));
    await tester.enterText(find.byKey(const Key('campo_leitura')), '9000');
    await tocar(tester, find.text('Salvar leitura'));
    expect(find.text('Odômetro em conflito'), findsOneWidget);
    expect(find.textContaining('10.000 km em'), findsWidgets);
    expect(find.textContaining('Odômetro inicial'), findsWidgets);
    await tocar(tester, find.text('Registrar como correção'));
    expect(find.textContaining('Leitura anterior: 10.000 km'), findsOneWidget);
    expect(
      await registros.listarLeituras((await veiculos.listarAtivos()).single.id),
      hasLength(1),
    );

    expect(find.byKey(const Key('campo_motivo')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('campo_motivo')), 'engano');
    await tocar(tester, find.text('Salvar leitura'));
    expect(find.text('Correção · motivo: Engano'), findsOneWidget);
  });

  testWidgets('veículo anterior pede tipo e combustíveis antes de abastecer', (
    tester,
  ) async {
    await veiculos.cadastrar(
      CadastroVeiculo(
        apelido: 'Antigo',
        marca: 'Fiat',
        modelo: 'Uno',
        ano: 2013,
        odometroInicialKm: 100,
      ),
    );
    await abrirDetalhes(tester);

    await tocar(tester, find.text('Abastecer'));
    expect(find.text('Editar veículo'), findsOneWidget);
    await tocar(tester, find.widgetWithText(FilterChip, 'Etanol'));
    await tocar(tester, find.widgetWithText(FilledButton, 'Salvar veículo'));
    expect(find.text('Escolha o tipo.'), findsOneWidget);
    await tocar(tester, find.widgetWithText(ChoiceChip, 'Carro'));
    await tocar(tester, find.widgetWithText(FilledButton, 'Salvar veículo'));

    expect(find.text('Novo abastecimento'), findsOneWidget);
    final v = (await veiculos.listarAtivos()).single;
    expect(v.tipo, TipoVeiculo.carro);
    expect(v.combustiveis, {Combustivel.etanol});
  });

  testWidgets('seletor filtra por tipo, busca e aceita outra marca', (
    tester,
  ) async {
    String? escolhida;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => escolhida = await Navigator.push<String>(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    const SeletorMarcasPage(tipo: TipoVeiculo.motocicleta),
              ),
            ),
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await tocar(tester, find.text('abrir'));
    final busca = find.widgetWithText(TextField, 'Buscar marca');
    await tester.enterText(busca, 'fiat');
    await tester.pumpAndSettle();
    expect(find.byType(LogoMarca), findsNothing);
    await tester.enterText(busca, 'yama');
    await tester.pumpAndSettle();
    expect(find.text('Yamaha'), findsOneWidget);

    await tocar(tester, find.text('Outra marca'));
    await tester.enterText(
      find.widgetWithText(TextField, 'Nome da marca'),
      'Mobylette',
    );
    await tocar(tester, find.text('Usar'));
    expect(escolhida, 'Mobylette');
  });

  testWidgets('marca fora do catálogo mostra a inicial', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LogoMarca('Mobylette')));
    expect(find.text('M'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });
}
