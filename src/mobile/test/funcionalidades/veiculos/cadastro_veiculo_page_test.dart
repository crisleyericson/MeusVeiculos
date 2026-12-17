import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/apresentacao/cadastro_veiculo_page.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo_repositorio.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart'
    hide Veiculo;

Future<void> _preencherFormulario(
  WidgetTester tester, {
  required String apelido,
  required String marca,
  required String modelo,
  required String ano,
  required String placa,
  required String odometro,
}) async {
  final campos = find.byType(TextFormField);
  await tester.enterText(campos.at(0), apelido);
  await tester.enterText(campos.at(1), marca);
  await tester.enterText(campos.at(2), modelo);
  await tester.enterText(campos.at(3), ano);
  await tester.enterText(campos.at(4), placa);
  await tester.enterText(campos.at(5), odometro);
}

void main() {
  late BancoLocal banco;
  late VeiculoRepositorioLocal repositorio;

  setUp(() {
    banco = BancoLocal.comExecutor(NativeDatabase.memory());
    repositorio = VeiculoRepositorioLocal(banco);
  });

  tearDown(() => banco.close());

  testWidgets('edição habilita salvar após digitação e limpa ao restaurar', (
    tester,
  ) async {
    await repositorio.cadastrar(
      CadastroVeiculo(
        apelido: 'Original',
        marca: 'Marca',
        modelo: 'Modelo',
        ano: 2024,
        odometroInicialKm: 100,
        placaNormalizada: 'ABC1234',
      ),
    );
    final veiculo = (await repositorio.listarAtivos()).single;

    await tester.pumpWidget(
      MaterialApp(
        home: CadastroVeiculoPage(repositorio: repositorio, veiculo: veiculo),
      ),
    );
    final botao = find.widgetWithText(FilledButton, 'Salvar veículo');
    expect(tester.widget<FilledButton>(botao).onPressed, isNull);

    final apelido = find.byType(TextFormField).at(0);
    await tester.enterText(apelido, 'Alterado');
    await tester.pump();
    expect(tester.widget<FilledButton>(botao).onPressed, isNotNull);

    await tester.enterText(apelido, 'Original');
    await tester.pump();
    expect(tester.widget<FilledButton>(botao).onPressed, isNull);

    await tester.enterText(find.byType(TextFormField).at(4), 'abc-1234');
    await tester.pump();
    expect(tester.widget<FilledButton>(botao).onPressed, isNull);
  });

  testWidgets(
    'placa duplicada exibe mensagem especifica e preserva os campos preenchidos',
    (tester) async {
      await repositorio.cadastrar(
        CadastroVeiculo(
          apelido: 'Original',
          marca: 'M',
          modelo: 'X',
          ano: 2024,
          odometroInicialKm: 0,
          placaNormalizada: 'ABC1234',
        ),
      );

      await tester.pumpWidget(
        MaterialApp(home: CadastroVeiculoPage(repositorio: repositorio)),
      );

      await _preencherFormulario(
        tester,
        apelido: 'Carro da duplicidade',
        marca: 'MarcaDup',
        modelo: 'ModeloDup',
        ano: '2013',
        placa: 'abc1234',
        odometro: '200',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Salvar veículo'));
      await tester.pumpAndSettle();

      expect(
        find.text('Já existe um veículo cadastrado com esta placa.'),
        findsOneWidget,
      );
      expect(
        find.text('Não foi possível salvar o veículo. Tente novamente.'),
        findsNothing,
      );
      expect(find.text('Carro da duplicidade'), findsOneWidget);
      expect(find.text('MarcaDup'), findsOneWidget);
      expect(find.text('ModeloDup'), findsOneWidget);
      expect(find.text('2013'), findsOneWidget);
      expect(find.text('abc1234'), findsOneWidget);
      expect(find.text('200'), findsOneWidget);

      expect(await repositorio.listarAtivos(), hasLength(1));
    },
  );

  testWidgets(
    'falha inesperada do repositorio mantem a mensagem generica, nao a de duplicidade',
    (tester) async {
      await repositorio.cadastrar(
        CadastroVeiculo(
          apelido: 'Original',
          marca: 'M',
          modelo: 'X',
          ano: 2024,
          odometroInicialKm: 0,
          placaNormalizada: 'ABC1234',
        ),
      );

      await tester.pumpWidget(
        MaterialApp(home: CadastroVeiculoPage(repositorio: repositorio)),
      );

      await _preencherFormulario(
        tester,
        apelido: 'Carro sem conflito',
        marca: 'MarcaX',
        modelo: 'ModeloX',
        ano: '2020',
        placa: 'XYZ9876',
        odometro: '50',
      );

      // Provoca uma falha real (não relacionada a duplicidade) fechando o
      // banco antes do salvamento, forçando o repositório real a lançar algo
      // diferente de PlacaDuplicada.
      await banco.close();

      await tester.tap(find.widgetWithText(FilledButton, 'Salvar veículo'));
      await tester.pumpAndSettle();

      expect(
        find.text('Não foi possível salvar o veículo. Tente novamente.'),
        findsOneWidget,
      );
      expect(
        find.text('Já existe um veículo cadastrado com esta placa.'),
        findsNothing,
      );
      expect(find.text('Carro sem conflito'), findsOneWidget);
    },
  );
}
