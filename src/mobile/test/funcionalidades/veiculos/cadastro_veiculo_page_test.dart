import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/apresentacao/cadastro_veiculo_page.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo_repositorio.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart'
    hide Veiculo;

Future<void> _tocar(WidgetTester tester, Finder alvo) async {
  await tester.ensureVisible(alvo);
  await tester.pumpAndSettle();
  await tester.tap(alvo);
  await tester.pumpAndSettle();
}

Finder _campo(String nome) => find.byKey(Key('campo_$nome'));

Future<void> _preencherFormulario(
  WidgetTester tester, {
  required String apelido,
  required String marca,
  required String modelo,
  required String ano,
  required String placa,
  required String odometro,
}) async {
  await _tocar(tester, find.widgetWithText(ChoiceChip, 'Carro'));
  await tester.enterText(_campo('apelido'), apelido);
  await _tocar(tester, _campo('marca'));
  await tester.scrollUntilVisible(
    find.text('Outra marca'),
    300,
    scrollable: find.byType(Scrollable).last,
  );
  await _tocar(tester, find.text('Outra marca'));
  await tester.enterText(
    find.widgetWithText(TextField, 'Nome da marca'),
    marca,
  );
  await _tocar(tester, find.text('Usar'));
  await tester.enterText(_campo('modelo'), modelo);
  await tester.enterText(_campo('ano'), ano);
  await tester.enterText(_campo('placa'), placa);
  await tester.enterText(_campo('odometro'), odometro);
  await _tocar(tester, find.widgetWithText(FilterChip, 'Etanol'));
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

    final apelido = _campo('apelido');
    await tester.enterText(apelido, 'Alterado');
    await tester.pump();
    expect(tester.widget<FilledButton>(botao).onPressed, isNotNull);

    await tester.enterText(apelido, 'Original');
    await tester.pump();
    expect(tester.widget<FilledButton>(botao).onPressed, isNull);

    await tester.enterText(_campo('placa'), 'abc-1234');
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
      await _tocar(tester, find.widgetWithText(FilledButton, 'Salvar veículo'));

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
      expect(find.text('ABC-1234'), findsOneWidget);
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
      final salvar = find.widgetWithText(FilledButton, 'Salvar veículo');
      await tester.ensureVisible(salvar);
      await tester.pumpAndSettle();
      await banco.close();

      await tester.tap(salvar);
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
