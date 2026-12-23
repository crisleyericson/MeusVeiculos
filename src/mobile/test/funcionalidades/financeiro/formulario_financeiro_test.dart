import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/apresentacao/formulario_financeiro_page.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/dominio/categorias.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/dominio/lancamentos.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/registros.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo.dart';

import 'repositorio_fake.dart';

final agora = DateTime(2026, 12, 22, 9, 5);
const carro = Veiculo(id: 'v1', ativo: true, principal: true, apelido: 'Fit');
const moto = Veiculo(id: 'v2', ativo: true, principal: false, apelido: 'Moto');

Future<void> tocar(WidgetTester tester, Finder alvo) async {
  await tester.ensureVisible(alvo);
  await tester.pumpAndSettle();
  await tester.tap(alvo);
  await tester.pumpAndSettle();
}

String texto(WidgetTester tester, String chave) => tester
    .widget<TextField>(
      find.descendant(
        of: find.byKey(Key(chave)),
        matching: find.byType(TextField),
      ),
    )
    .controller!
    .text;

Future<void> escolher(WidgetTester tester, String chave, String rotulo) async {
  await tocar(tester, find.byKey(Key(chave)));
  await tocar(tester, find.text(rotulo).last);
}

void main() {
  late RepositorioFake repo;

  setUp(() => repo = RepositorioFake());

  Future<void> abrir(
    WidgetTester tester, {
    TipoLancamento tipo = TipoLancamento.despesa,
    List<Veiculo> veiculos = const [carro],
    String? idAtivo,
    Despesa? despesa,
    Receita? receita,
  }) async {
    tester.view.physicalSize = const Size(800, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: FormularioFinanceiroPage(
          repositorio: repo,
          tipo: tipo,
          veiculos: veiculos,
          idVeiculoAtivo: idAtivo,
          despesa: despesa,
          receita: receita,
          agora: () => agora,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'despesa mínima: veículo e data automáticos, sem odômetro inventado',
    (tester) async {
      await abrir(tester);
      expect(find.text('Registrar despesa'), findsOneWidget);
      expect(find.text('Fit'), findsOneWidget);
      expect(find.text('22/12/2026'), findsOneWidget);
      expect(find.text('09:05'), findsOneWidget);
      expect(texto(tester, 'campo_km'), isEmpty);

      await escolher(tester, 'campo_categoria', 'Seguro');
      await tester.enterText(find.byKey(const Key('campo_valor')), '18990');
      await tester.pump();
      expect(texto(tester, 'campo_valor'), '189,90');
      await tocar(tester, find.byKey(const Key('salvar_lancamento')));

      expect(repo.despesas.single.valorCentavos, 18990);
      expect(repo.despesas.single.veiculoId, 'v1');
      expect(repo.despesas.single.dataHora, agora);
      expect(repo.despesas.single.km, isNull);
      expect(repo.despesas.single.descricao, isNull);
      expect(repo.despesas.single.titulo, 'Seguro');
    },
  );

  testWidgets('seleciona o veículo ativo informado entre vários', (
    tester,
  ) async {
    await abrir(tester, veiculos: [carro, moto], idAtivo: 'v2');
    await escolher(tester, 'campo_categoria', 'IPVA');
    await tester.enterText(find.byKey(const Key('campo_valor')), '10000');
    await tocar(tester, find.byKey(const Key('salvar_lancamento')));
    expect(repo.despesas.single.veiculoId, 'v2');
  });

  testWidgets('capitaliza a descrição e aceita extras opcionais', (
    tester,
  ) async {
    await abrir(tester);
    await escolher(tester, 'campo_categoria', 'Pedágios');
    await tester.enterText(find.byKey(const Key('campo_valor')), '8250');
    await tester.enterText(
      find.byKey(const Key('campo_descricao')),
      'pedágio da serra',
    );
    await tester.enterText(
      find.byKey(const Key('campo_lugar')),
      'concessionária exemplo',
    );
    await escolher(tester, 'campo_forma', 'PIX');
    await tocar(tester, find.byKey(const Key('salvar_lancamento')));
    final d = repo.despesas.single;
    expect(d.descricao, 'Pedágio da serra');
    expect(d.estabelecimento, 'Concessionária exemplo');
    expect(d.forma, FormaPagamento.pix);
  });

  testWidgets('exige valor, categoria e, em "Outros", a descrição', (
    tester,
  ) async {
    await abrir(tester);
    await tocar(tester, find.byKey(const Key('salvar_lancamento')));
    expect(find.text('Escolha a categoria.'), findsOneWidget);

    await escolher(tester, 'campo_categoria', 'Outros');
    await tocar(tester, find.byKey(const Key('salvar_lancamento')));
    expect(find.text('Informe o valor.'), findsOneWidget);
    expect(find.text('Descrição *'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('campo_valor')), '500');
    await tocar(tester, find.byKey(const Key('salvar_lancamento')));
    expect(find.textContaining('obrigatória na categoria'), findsOneWidget);
    expect(repo.despesas, isEmpty);

    await tester.enterText(
      find.byKey(const Key('campo_descricao')),
      'chaveiro',
    );
    await tocar(tester, find.byKey(const Key('salvar_lancamento')));
    expect(repo.despesas.single.descricao, 'Chaveiro');
  });

  testWidgets('valor zero é recusado e nada é gravado', (tester) async {
    await abrir(tester);
    await escolher(tester, 'campo_categoria', 'Seguro');
    await tester.enterText(find.byKey(const Key('campo_valor')), '0');
    await tocar(tester, find.byKey(const Key('salvar_lancamento')));
    expect(repo.despesas, isEmpty);
    expect(find.byKey(const Key('erro_formulario')), findsOneWidget);
  });

  testWidgets('categoria nova criada no formulário fica selecionada', (
    tester,
  ) async {
    await abrir(tester);
    await tocar(tester, find.byKey(const Key('nova_categoria')));
    await tester.enterText(
      find.byKey(const Key('campo_nome_categoria')),
      'rastreador',
    );
    await tocar(tester, find.byKey(const Key('confirmar_categoria')));
    expect(repo.categorias.single.nome, 'Rastreador');
    expect(repo.categorias.single.tipo, TipoLancamento.despesa);

    await tester.enterText(find.byKey(const Key('campo_valor')), '3000');
    await tocar(tester, find.byKey(const Key('salvar_lancamento')));
    expect(repo.despesas.single.categoria.rotulo, 'Rastreador');
    expect(repo.despesas.single.titulo, 'Rastreador');
  });

  testWidgets('nome de categoria duplicado é recusado no diálogo', (
    tester,
  ) async {
    await abrir(tester);
    await tocar(tester, find.byKey(const Key('nova_categoria')));
    await tester.enterText(
      find.byKey(const Key('campo_nome_categoria')),
      '  SEGURO ',
    );
    await tocar(tester, find.byKey(const Key('confirmar_categoria')));
    expect(find.byKey(const Key('erro_nome_categoria')), findsOneWidget);
    expect(repo.categorias, isEmpty);
  });

  testWidgets('categoria arquivada não é oferecida em novo lançamento', (
    tester,
  ) async {
    repo.categorias.addAll(const [
      CategoriaPersonalizada(
        id: 'a',
        tipo: TipoLancamento.despesa,
        nome: 'Vaga mensal',
        ativa: false,
      ),
      CategoriaPersonalizada(
        id: 'b',
        tipo: TipoLancamento.despesa,
        nome: 'Rastreador',
      ),
    ]);
    await abrir(tester);
    await tocar(tester, find.byKey(const Key('campo_categoria')));
    expect(find.text('Rastreador'), findsWidgets);
    expect(find.textContaining('Vaga mensal'), findsNothing);
  });

  testWidgets('edição mantém categoria arquivada do próprio lançamento', (
    tester,
  ) async {
    const arq = CategoriaPersonalizada(
      id: 'a',
      tipo: TipoLancamento.despesa,
      nome: 'Vaga mensal',
      ativa: false,
    );
    repo.categorias.add(arq);
    final existente = Despesa(
      id: 'd9',
      veiculoId: 'v1',
      dataHora: DateTime(2026, 11, 3, 10),
      categoria: arq,
      valorCentavos: 15000,
    );
    repo.despesas.add(existente);
    await abrir(tester, despesa: existente);
    expect(find.text('Editar despesa'), findsOneWidget);
    expect(texto(tester, 'campo_valor'), '150,00');
    expect(find.text('Vaga mensal (arquivada)'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('campo_valor')), '16000');
    await tocar(tester, find.byKey(const Key('salvar_lancamento')));
    expect(repo.despesas.single.valorCentavos, 16000);
    expect(repo.despesas.single.id, 'd9');
    expect(repo.despesas.single.dataHora, existente.dataHora);
  });

  testWidgets('odômetro opcional: informado vira km; conflito recusa e '
      'mantém o formulário', (tester) async {
    repo.leituras.add(
      Leitura(
        id: 'l1',
        dataHora: DateTime(2026, 12, 20),
        km: 27664,
        origem: OrigemLeitura.avulsa,
      ),
    );
    await abrir(tester);
    expect(find.text('Última leitura: 27.664 km'), findsOneWidget);
    await escolher(tester, 'campo_categoria', 'Pedágios');
    await tester.enterText(find.byKey(const Key('campo_valor')), '8250');
    await tester.enterText(find.byKey(const Key('campo_km')), '27500');
    await tocar(tester, find.byKey(const Key('salvar_lancamento')));

    expect(find.text('Odômetro em conflito'), findsOneWidget);
    expect(repo.despesas, isEmpty);
    await tocar(tester, find.text('Revisar'));
    expect(texto(tester, 'campo_valor'), '82,50');
    expect(texto(tester, 'campo_km'), '27.500');

    await tester.enterText(find.byKey(const Key('campo_km')), '27900');
    await tocar(tester, find.byKey(const Key('salvar_lancamento')));
    expect(repo.despesas.single.km, 27900);
  });

  testWidgets('conflito resolvido como correção exige e grava o motivo', (
    tester,
  ) async {
    repo.leituras.add(
      Leitura(
        id: 'l1',
        dataHora: DateTime(2026, 12, 20),
        km: 27664,
        origem: OrigemLeitura.avulsa,
      ),
    );
    await abrir(tester);
    await escolher(tester, 'campo_categoria', 'Seguro');
    await tester.enterText(find.byKey(const Key('campo_valor')), '1000');
    await tester.enterText(find.byKey(const Key('campo_km')), '100');
    await tocar(tester, find.byKey(const Key('salvar_lancamento')));
    await tocar(tester, find.byKey(const Key('registrar_correcao')));
    await tocar(tester, find.byKey(const Key('salvar_lancamento')));
    expect(find.text('Informe o motivo da correção.'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('campo_motivo')),
      'painel novo',
    );
    await tocar(tester, find.byKey(const Key('salvar_lancamento')));
    expect(repo.despesas.single.motivoCorrecao, 'Painel novo');
  });

  testWidgets('receita não tem odômetro, mostra origem e dispensa a dica', (
    tester,
  ) async {
    await abrir(tester, tipo: TipoLancamento.receita);
    expect(find.text('Registrar receita'), findsOneWidget);
    expect(find.byKey(const Key('campo_km')), findsNothing);
    expect(find.byKey(const Key('dica_manutencao')), findsNothing);
    expect(find.text('Origem, quem pagou (opcional)'), findsOneWidget);

    await escolher(tester, 'campo_categoria', 'Reembolso');
    await tester.enterText(find.byKey(const Key('campo_valor')), '15000');
    await tester.enterText(find.byKey(const Key('campo_lugar')), 'plataforma');
    await tocar(tester, find.byKey(const Key('salvar_lancamento')));
    final r = repo.receitas.single;
    expect(r.reembolso, isTrue);
    expect(r.origem, 'Plataforma');
    expect(r.titulo, 'Reembolso');
  });

  testWidgets('despesa mostra a orientação sobre manutenção e as categorias '
      'iniciais, sem manutenção nem combustível', (tester) async {
    await abrir(tester);
    expect(find.byKey(const Key('dica_manutencao')), findsOneWidget);
    await tocar(tester, find.byKey(const Key('campo_categoria')));
    for (final c in CategoriaDespesa.values) {
      expect(find.text(c.rotulo), findsWidgets);
    }
    expect(find.text('Manutenção'), findsNothing);
    expect(find.text('Combustível'), findsNothing);
  });

  testWidgets('o menor valor aceito é R\$ 0,01', (tester) async {
    await abrir(tester);
    await escolher(tester, 'campo_categoria', 'Seguro');
    await tester.enterText(find.byKey(const Key('campo_valor')), '1');
    await tocar(tester, find.byKey(const Key('salvar_lancamento')));
    expect(repo.despesas.single.valorCentavos, 1);
  });

  testWidgets('categoria é pesquisável sem diferença de caixa nem acento', (
    tester,
  ) async {
    await abrir(tester);
    await tester.enterText(find.byKey(const Key('campo_categoria')), 'pedagio');
    await tester.pumpAndSettle();
    expect(find.text('Pedágios'), findsWidgets);
    expect(find.text('IPVA'), findsNothing);
    // O atalho fica fora da lista filtrada e sempre visível.
    expect(find.byKey(const Key('nova_categoria')), findsOneWidget);
    await tester.tap(find.text('Pedágios').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('campo_valor')), '800');
    await tocar(tester, find.byKey(const Key('salvar_lancamento')));
    expect(repo.despesas.single.categoria, CategoriaDespesa.pedagios);
  });

  testWidgets('cancelar "Nova categoria" mantém a escolha anterior', (
    tester,
  ) async {
    await abrir(tester);
    await escolher(tester, 'campo_categoria', 'Seguro');
    await tocar(tester, find.byKey(const Key('nova_categoria')));
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(texto(tester, 'campo_categoria'), 'Seguro');
    await tester.enterText(find.byKey(const Key('campo_valor')), '800');
    await tocar(tester, find.byKey(const Key('salvar_lancamento')));
    expect(repo.despesas.single.categoria, CategoriaDespesa.seguro);
  });

  testWidgets('data e hora futuras são recusadas no formulário (F11)', (
    tester,
  ) async {
    final futuro = Despesa(
      id: 'd1',
      veiculoId: 'v1',
      dataHora: agora.add(const Duration(hours: 3)),
      categoria: CategoriaDespesa.seguro,
      valorCentavos: 800,
    );
    repo.despesas.add(futuro);
    await abrir(tester, despesa: futuro);
    await tocar(tester, find.byKey(const Key('salvar_lancamento')));
    expect(find.text('A data e a hora não podem ser futuras.'), findsOneWidget);
    expect(repo.despesas.single.dataHora, futuro.dataHora);
  });

  testWidgets('"Outras receitas" exige descrição no formulário (F13)', (
    tester,
  ) async {
    await abrir(tester, tipo: TipoLancamento.receita);
    await escolher(tester, 'campo_categoria', 'Outras receitas');
    expect(find.text('Descrição *'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('campo_valor')), '5000');
    await tocar(tester, find.byKey(const Key('salvar_lancamento')));
    expect(find.byKey(const Key('erro_formulario')), findsOneWidget);
    expect(repo.receitas, isEmpty);
    await tester.enterText(find.byKey(const Key('campo_descricao')), 'Venda');
    await tocar(tester, find.byKey(const Key('salvar_lancamento')));
    expect(repo.receitas.single.descricao, 'Venda');
  });

  testWidgets('tela pequena com fonte 200%: sem estouro, campos alcançáveis', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: FormularioFinanceiroPage(
          repositorio: repo,
          tipo: TipoLancamento.despesa,
          veiculos: const [carro],
          agora: () => agora,
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final k in [
      'campo_categoria',
      'campo_valor',
      'campo_km',
      'campo_forma',
      'salvar_lancamento',
    ]) {
      await tester.ensureVisible(find.byKey(Key(k)));
    }
    expect(tester.takeException(), isNull);
  });
}
