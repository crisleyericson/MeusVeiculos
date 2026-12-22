import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/apresentacao/categorias_ui.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/dominio/categorias.dart';

import 'repositorio_fake.dart';

Future<void> tocar(WidgetTester tester, Finder alvo) async {
  await tester.ensureVisible(alvo);
  await tester.pumpAndSettle();
  await tester.tap(alvo);
  await tester.pumpAndSettle();
}

void main() {
  late RepositorioFake repo;

  setUp(() {
    repo = RepositorioFake()
      ..categorias.addAll(const [
        CategoriaPersonalizada(
          id: 'c1',
          tipo: TipoLancamento.despesa,
          nome: 'Rastreador',
        ),
        CategoriaPersonalizada(
          id: 'c2',
          tipo: TipoLancamento.despesa,
          nome: 'Vaga mensal',
          ativa: false,
        ),
        CategoriaPersonalizada(
          id: 'c3',
          tipo: TipoLancamento.receita,
          nome: 'Gorjetas',
        ),
      ]);
  });

  Future<void> abrir(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(home: GerenciarCategoriasPage(repositorio: repo)),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('separa despesas de receitas e marca as arquivadas', (
    tester,
  ) async {
    await abrir(tester);
    expect(find.text('Rastreador'), findsOneWidget);
    expect(find.text('Vaga mensal'), findsOneWidget);
    expect(find.text('Arquivada'), findsOneWidget);
    expect(find.text('Gorjetas'), findsNothing);
    expect(find.byKey(const Key('reativar_c2')), findsOneWidget);
    expect(find.byKey(const Key('arquivar_c1')), findsOneWidget);
    expect(find.textContaining('IPVA'), findsOneWidget);

    await tocar(tester, find.text('Receitas'));
    expect(find.text('Gorjetas'), findsOneWidget);
    expect(find.text('Rastreador'), findsNothing);
    expect(find.textContaining('Reembolso'), findsOneWidget);
  });

  testWidgets('arquivar e reativar preservam a categoria', (tester) async {
    await abrir(tester);
    await tocar(tester, find.byKey(const Key('arquivar_c1')));
    expect(repo.categorias.first.arquivada, isTrue);
    expect(find.byKey(const Key('reativar_c1')), findsOneWidget);
    await tocar(tester, find.byKey(const Key('reativar_c1')));
    expect(repo.categorias.first.arquivada, isFalse);
    expect(repo.categorias.length, 3, reason: 'nunca exclui');
  });

  testWidgets('renomear altera o nome e recusa duplicidade', (tester) async {
    await abrir(tester);
    await tocar(tester, find.byKey(const Key('renomear_c1')));
    await tester.enterText(
      find.byKey(const Key('campo_nome_categoria')),
      '  vaga   MENSAL ',
    );
    await tocar(tester, find.byKey(const Key('confirmar_categoria')));
    expect(find.byKey(const Key('erro_nome_categoria')), findsOneWidget);
    expect(repo.categorias.first.nome, 'Rastreador');

    await tester.enterText(
      find.byKey(const Key('campo_nome_categoria')),
      'rastreamento',
    );
    await tocar(tester, find.byKey(const Key('confirmar_categoria')));
    expect(repo.categorias.first.nome, 'Rastreamento');
    expect(find.text('Rastreamento'), findsOneWidget);
  });

  testWidgets('renomear para o mesmo nome com outra caixa é permitido', (
    tester,
  ) async {
    await abrir(tester);
    await tocar(tester, find.byKey(const Key('renomear_c1')));
    await tester.enterText(
      find.byKey(const Key('campo_nome_categoria')),
      'RASTREADOR',
    );
    await tocar(tester, find.byKey(const Key('confirmar_categoria')));
    expect(repo.categorias.first.nome, 'RASTREADOR');
  });

  testWidgets('nova categoria vale só para o tipo da aba', (tester) async {
    await abrir(tester);
    await tocar(tester, find.text('Receitas'));
    await tocar(tester, find.byKey(const Key('nova_categoria')));
    await tester.enterText(
      find.byKey(const Key('campo_nome_categoria')),
      'rastreador',
    );
    // "Rastreador" existe em despesas, mas é livre em receitas.
    await tocar(tester, find.byKey(const Key('confirmar_categoria')));
    final nova = repo.categorias.last;
    expect(nova.tipo, TipoLancamento.receita);
    expect(nova.nome, 'Rastreador');
  });

  testWidgets('estado vazio sem personalizadas', (tester) async {
    repo.categorias.clear();
    await abrir(tester);
    expect(find.byKey(const Key('categorias_vazio')), findsOneWidget);
  });
}
