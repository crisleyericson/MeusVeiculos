import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/inicio/dominio/historico.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/apresentacao/detalhes_veiculo_page.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/manutencoes_locais.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/registros_locais.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/manutencoes.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart'
    hide Veiculo;

import 'registros_test.dart' show bancoVazio, flex, lancamento;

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

void main() {
  late BancoLocal banco;
  late VeiculoRepositorioLocal veiculos;
  late RegistrosLocais registros;
  late ManutencoesLocais manutencoes;

  setUp(() {
    banco = bancoVazio();
    veiculos = VeiculoRepositorioLocal(banco);
    registros = RegistrosLocais(veiculos);
    manutencoes = ManutencoesLocais(registros);
  });
  tearDown(() => banco.close());

  Future<String> abrirLista(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final id = await veiculos.cadastrar(flex());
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
    await tocar(tester, find.byKey(const Key('cartao_manutencoes')));
    return id;
  }

  Future<void> escolherCategoria(WidgetTester tester, String nome) async {
    await tocar(tester, find.byKey(const Key('campo_categoria')));
    await tocar(tester, find.text(nome).last);
  }

  testWidgets('registra, edita, exclui e desfaz', (tester) async {
    final id = await abrirLista(tester);
    expect(find.text('Nenhuma manutenção registrada.'), findsOneWidget);

    await tocar(tester, find.byKey(const Key('nova_manutencao')));
    await tester.enterText(find.byKey(const Key('campo_km')), '10500');
    await escolherCategoria(tester, 'Óleo e lubrificantes');
    await tester.enterText(
      find.byKey(const Key('campo_descricao')),
      'troca de óleo',
    );
    await tester.enterText(find.byKey(const Key('campo_pecas')), '12000');
    await tester.enterText(find.byKey(const Key('campo_mao_de_obra')), '8000');
    await tester.enterText(
      find.byKey(const Key('campo_oficina')),
      'oficina do zé',
    );
    await tester.pump();
    expect(texto(tester, 'campo_pecas'), '120,00');
    expect(texto(tester, 'campo_total'), '200,00');
    expect(texto(tester, 'campo_descricao'), 'Troca de óleo');
    expect(texto(tester, 'campo_oficina'), 'Oficina do zé');
    expect(find.byKey(const Key('aviso_divergencia')), findsNothing);
    await tocar(tester, find.byKey(const Key('salvar_manutencao')));

    expect(find.text('Troca de óleo'), findsOneWidget);
    expect(find.text('R\$ 200,00'), findsOneWidget);
    expect((await manutencoes.listar(id)).single.km, 10500);

    await tocar(tester, find.text('Troca de óleo'));
    await tocar(tester, find.text('Editar'));
    expect(texto(tester, 'campo_total'), '200,00');
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tocar(tester, find.text('Troca de óleo'));
    await tocar(tester, find.text('Excluir'));
    expect(find.text('Nenhuma manutenção registrada.'), findsOneWidget);
    await tocar(tester, find.text('Desfazer'));
    expect(find.text('Troca de óleo'), findsOneWidget);
  });

  testWidgets('total aceita zero, avisa divergência e exige campos', (
    tester,
  ) async {
    await abrirLista(tester);
    await tocar(tester, find.byKey(const Key('nova_manutencao')));

    await tocar(tester, find.byKey(const Key('salvar_manutencao')));
    expect(find.text('Informe o odômetro.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('campo_km')), '10100');
    await tocar(tester, find.byKey(const Key('salvar_manutencao')));
    expect(find.text('Escolha a categoria.'), findsOneWidget);

    await escolherCategoria(tester, 'Revisão');
    await tocar(tester, find.byKey(const Key('salvar_manutencao')));
    expect(find.textContaining('Informe o total'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('campo_pecas')), '10000');
    await tester.enterText(find.byKey(const Key('campo_mao_de_obra')), '5000');
    await tester.enterText(find.byKey(const Key('campo_total')), '16000');
    await tester.pump();
    expect(find.byKey(const Key('aviso_divergencia')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('campo_total')), '');
    await tester.enterText(find.byKey(const Key('campo_total')), '0');
    await tester.pump();
    expect(texto(tester, 'campo_total'), '0,00');
    await tocar(tester, find.byKey(const Key('salvar_manutencao')));
    expect(find.text('R\$ 0,00'), findsOneWidget);
  });

  testWidgets('odômetro menor abre o conflito e preserva o formulário', (
    tester,
  ) async {
    final id = await abrirLista(tester);
    await registros.registrarLeitura(id, km: 10300, dataHora: DateTime.now());
    await tocar(tester, find.byKey(const Key('nova_manutencao')));
    await tester.enterText(find.byKey(const Key('campo_km')), '10100');
    await escolherCategoria(tester, 'Freios');
    await tester.enterText(find.byKey(const Key('campo_total')), '5000');
    await tocar(tester, find.byKey(const Key('salvar_manutencao')));
    expect(find.text('Odômetro em conflito'), findsOneWidget);
    await tocar(tester, find.text('Registrar como correção'));
    expect(texto(tester, 'campo_total'), '50,00');
    await tester.enterText(find.byKey(const Key('campo_motivo')), 'engano');
    await tocar(tester, find.byKey(const Key('salvar_manutencao')));
    final m = (await manutencoes.listar(id)).single;
    expect(m.km, 10100);
    expect(m.motivoCorrecao, 'Engano');
  });

  test('timeline: categoria, filtro, busca e leitura não duplicada', () async {
    final id = await veiculos.cadastrar(flex());
    await manutencoes.salvar(
      id,
      DadosManutencao(
        dataHora: DateTime.now(),
        km: 10500,
        tipo: TipoManutencao.corretiva,
        categoria: CategoriaManutencao.freios,
        totalCentavos: 9000,
        oficina: 'Oficina do João',
      ),
    );
    await registros.salvarAbastecimento(
      id,
      lancamento(
        km: 10600,
        dataHora: DateTime.now().add(const Duration(seconds: 5)),
      ),
    );
    final eventos = montarHistorico(
      await registros.listarAbastecimentos(id),
      await registros.listarLeituras(id),
      await manutencoes.listar(id),
    );
    expect(eventos.whereType<EventoManutencao>(), hasLength(1));
    expect(eventos.whereType<EventoAbastecimento>(), hasLength(1));
    // inicial + manutenção + abastecimento: as leituras vinculadas não repetem.
    expect(eventos, hasLength(3));
    final filtrados = filtrarHistorico(
      eventos,
      categoria: CategoriaHistorico.manutencao,
    );
    expect(filtrados.single, isA<EventoManutencao>());
    expect(filtrarHistorico(eventos, busca: 'oficina do joão'), hasLength(1));
    expect(filtrarHistorico(eventos, busca: 'corretiva'), hasLength(1));
    expect(filtrarHistorico(eventos, busca: 'freios'), hasLength(1));
  });
  TextEditingController controlador(WidgetTester tester, String chave) => tester
      .widget<TextField>(
        find.descendant(
          of: find.byKey(Key(chave)),
          matching: find.byType(TextField),
        ),
      )
      .controller!;

  testWidgets('total calculado: o primeiro dígito substitui, não concatena', (
    tester,
  ) async {
    await abrirLista(tester);
    await tocar(tester, find.byKey(const Key('nova_manutencao')));
    await tester.enterText(find.byKey(const Key('campo_pecas')), '12000');
    await tester.enterText(find.byKey(const Key('campo_mao_de_obra')), '8000');
    await tester.pump();
    expect(texto(tester, 'campo_total'), '200,00');

    await tocar(tester, find.byKey(const Key('campo_total')));
    final total = controlador(tester, 'campo_total');
    expect(total.selection.start, 0);
    expect(total.selection.end, '200,00'.length);

    // Dígito digitado sobre a seleção: a máscara trabalha só com o novo valor.
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: '5',
        selection: TextSelection.collapsed(offset: 1),
      ),
    );
    await tester.pump();
    expect(texto(tester, 'campo_total'), '0,05');
    // Peças e mão de obra seguem como estavam; só o total foi digitado.
    expect(texto(tester, 'campo_pecas'), '120,00');
    expect(texto(tester, 'campo_mao_de_obra'), '80,00');
    expect(find.byKey(const Key('aviso_divergencia')), findsOneWidget);
  });

  testWidgets(
    'total digitado pela pessoa não é selecionado ao voltar ao campo',
    (tester) async {
      await abrirLista(tester);
      await tocar(tester, find.byKey(const Key('nova_manutencao')));
      await tester.enterText(find.byKey(const Key('campo_total')), '16000');
      await tester.pump();
      expect(texto(tester, 'campo_total'), '160,00');

      await tocar(tester, find.byKey(const Key('campo_pecas')));
      await tocar(tester, find.byKey(const Key('campo_total')));
      final selecao = controlador(tester, 'campo_total').selection;
      expect(selecao.isCollapsed, isTrue);
      expect(texto(tester, 'campo_total'), '160,00');
    },
  );

  testWidgets('total vazio não seleciona nada e a soma continua automática', (
    tester,
  ) async {
    await abrirLista(tester);
    await tocar(tester, find.byKey(const Key('nova_manutencao')));
    await tocar(tester, find.byKey(const Key('campo_total')));
    expect(controlador(tester, 'campo_total').selection.isCollapsed, isTrue);
    await tester.enterText(find.byKey(const Key('campo_pecas')), '10000');
    await tester.pump();
    expect(texto(tester, 'campo_total'), '100,00');
  });
}
