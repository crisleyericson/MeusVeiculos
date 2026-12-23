import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/apresentacao/formulario_financeiro_page.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/dominio/categorias.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo.dart';

import 'repositorio_fake.dart';

const carro = Veiculo(id: 'v1', ativo: true, principal: true, apelido: 'Fit');

/// Navegação por teclado do seletor pesquisável de categorias.
void main() {
  // O Enter do Android chega como "concluir" do teclado (IME); o Enter de
  // teclado físico é verificado no emulador (evidência no OpenSpec).
  void teste(String n, Future<void> Function(WidgetTester) c) =>
      testWidgets(n, c);

  late RepositorioFake repo;

  setUp(() => repo = RepositorioFake());

  Future<void> abrir(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: FormularioFinanceiroPage(
          repositorio: repo,
          tipo: TipoLancamento.despesa,
          veiculos: const [carro],
          agora: () => DateTime(2026, 12, 22, 9, 5),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final campo = find.byKey(const Key('campo_categoria'));

  String texto(WidgetTester tester) => tester
      .widget<TextField>(
        find.descendant(of: campo, matching: find.byType(TextField)),
      )
      .controller!
      .text;

  Future<void> tecla(WidgetTester tester, LogicalKeyboardKey k) async {
    await tester.sendKeyEvent(k);
    await tester.pumpAndSettle();
  }

  /// "Concluir" do teclado: confirma a opção realçada.
  Future<void> confirmar(WidgetTester tester) async {
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
  }

  Future<void> focar(WidgetTester tester) async {
    await tester.tap(campo);
    await tester.pumpAndSettle();
  }

  Future<void> digitar(WidgetTester tester, String t) async {
    await tester.enterText(campo, t);
    await tester.pumpAndSettle();
  }

  final dialogo = find.text('Nova categoria de despesa');

  teste('digitar, seta e Enter escolhem a categoria sem abrir Nova', (
    tester,
  ) async {
    await abrir(tester);
    await focar(tester);
    await digitar(tester, 'pedagio');
    await tecla(tester, LogicalKeyboardKey.arrowDown);
    await confirmar(tester);
    expect(dialogo, findsNothing);
    expect(texto(tester), 'Pedágios');
  });

  teste('regressão: nova busca após uma escolha nunca cai em Nova', (
    tester,
  ) async {
    await abrir(tester);
    await focar(tester);
    await digitar(tester, 'pedagio');
    await tecla(tester, LogicalKeyboardKey.arrowDown);
    await confirmar(tester);
    await focar(tester);
    await digitar(tester, 'Seguro');
    for (var i = 0; i < 3; i++) {
      await tecla(tester, LogicalKeyboardKey.arrowDown);
    }
    await confirmar(tester);
    expect(dialogo, findsNothing);
    expect(texto(tester), isNot(contains('Nova')));
  });

  teste('setas sem filtro percorrem só categorias existentes', (tester) async {
    await abrir(tester);
    await focar(tester);
    for (var i = 0; i < 40; i++) {
      await tecla(tester, LogicalKeyboardKey.arrowDown);
    }
    await confirmar(tester);
    expect(dialogo, findsNothing);
    expect(texto(tester), isNot(contains('Nova')));
    expect(texto(tester), isNotEmpty);
  });

  teste('seta para cima a partir do topo não cai em Nova categoria', (
    tester,
  ) async {
    await abrir(tester);
    await focar(tester);
    await tecla(tester, LogicalKeyboardKey.arrowUp);
    await confirmar(tester);
    expect(dialogo, findsNothing);
    expect(texto(tester), isNot(contains('Nova')));
  });

  teste('texto sem correspondência não oferece nem abre Nova', (tester) async {
    await abrir(tester);
    await focar(tester);
    await digitar(tester, 'zzzxyz');
    await tecla(tester, LogicalKeyboardKey.arrowDown);
    await confirmar(tester);
    expect(dialogo, findsNothing);
  });

  teste('Escape fecha a lista e perder o foco restaura o texto', (
    tester,
  ) async {
    await abrir(tester);
    await focar(tester);
    await digitar(tester, 'Seguro');
    await tecla(tester, LogicalKeyboardKey.arrowDown);
    await confirmar(tester);
    expect(texto(tester), 'Seguro');
    await focar(tester);
    await digitar(tester, 'xyz');
    await tecla(tester, LogicalKeyboardKey.escape);
    expect(dialogo, findsNothing);
    await tecla(tester, LogicalKeyboardKey.tab);
    expect(texto(tester), 'Seguro');
  });

  teste('sem escolha, texto digitado é descartado ao sair do campo', (
    tester,
  ) async {
    await abrir(tester);
    await focar(tester);
    await digitar(tester, 'xyz');
    await tecla(tester, LogicalKeyboardKey.escape);
    await tecla(tester, LogicalKeyboardKey.tab);
    expect(texto(tester), isEmpty);
  });

  teste('Tab tira o foco do campo sem abrir Nova categoria', (tester) async {
    await abrir(tester);
    await focar(tester);
    final editavel = find.descendant(
      of: campo,
      matching: find.byType(EditableText),
    );
    expect(tester.widget<EditableText>(editavel).focusNode.hasFocus, isTrue);
    await tecla(tester, LogicalKeyboardKey.escape);
    await tecla(tester, LogicalKeyboardKey.tab);
    expect(tester.widget<EditableText>(editavel).focusNode.hasFocus, isFalse);
    expect(dialogo, findsNothing);
    expect(texto(tester), isEmpty);
  });

  teste('Nova categoria só abre pelo botão, e cancelar mantém a escolha', (
    tester,
  ) async {
    await abrir(tester);
    await focar(tester);
    await digitar(tester, 'Seguro');
    await tecla(tester, LogicalKeyboardKey.arrowDown);
    await confirmar(tester);
    expect(dialogo, findsNothing);
    expect(texto(tester), 'Seguro');
    await tecla(tester, LogicalKeyboardKey.escape);
    await tester.tap(find.byKey(const Key('nova_categoria')));
    await tester.pumpAndSettle();
    expect(dialogo, findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(texto(tester), 'Seguro');
  });

  teste('nome digitado uma vez é criado e exibido uma vez (sem duplicar)', (
    tester,
  ) async {
    await abrir(tester);
    await tester.tap(find.byKey(const Key('nova_categoria')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('campo_nome_categoria')),
      'Pneus de inverno',
    );
    await tester.tap(find.byKey(const Key('confirmar_categoria')));
    await tester.pumpAndSettle();
    expect(repo.categorias.single.nome, 'Pneus de inverno');
    expect(texto(tester), 'Pneus de inverno');
  });
}
