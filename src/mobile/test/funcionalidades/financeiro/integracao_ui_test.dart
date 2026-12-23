import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/dados/financeiro_locais.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/dominio/categorias.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/dominio/lancamentos.dart';
import 'package:meus_veiculos/funcionalidades/inicio/apresentacao/inicio_page.dart';
import 'package:meus_veiculos/funcionalidades/inicio/apresentacao/inicio_shell.dart';
import 'package:meus_veiculos/funcionalidades/relatorios/apresentacao/relatorios_page.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/apresentacao/detalhes_veiculo_page.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/apresentacao/estado_garagem.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/manutencoes_locais.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/registros_locais.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/manutencoes.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/registros.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart'
    hide Veiculo;

import '../veiculos/registros_test.dart' show bancoVazio, flex;
import 'formulario_financeiro_test.dart' show escolher, tocar;

/// Etapa C: as telas financeiras contra o `FinanceiroLocais` real (banco em
/// memória, dados fictícios; nenhum repositório de mentira).
void main() {
  late BancoLocal banco;
  late VeiculoRepositorioLocal veiculos;
  late RegistrosLocais registros;
  late FinanceiroLocais fin;
  late String carro;

  setUp(() async {
    banco = bancoVazio();
    veiculos = VeiculoRepositorioLocal(banco);
    registros = RegistrosLocais(veiculos);
    fin = FinanceiroLocais(registros);
    carro = await veiculos.cadastrar(flex());
    // Leitura inicial antes de qualquer lançamento dos testes.
    await registros.ajustarDataLeituraInicial(carro, DateTime(2026, 1, 1));
  });
  tearDown(() => banco.close());

  Future<void> abrirInicio(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 3200);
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
  }

  Future<void> central(WidgetTester tester, String acao) async {
    await tester.tap(find.byKey(chaveBotaoCentral));
    await tester.pumpAndSettle();
    await tester.tap(find.text(acao));
    await tester.pumpAndSettle();
  }

  DadosDespesa despesa({
    int? km,
    DateTime? quando,
    int valor = 18990,
    CategoriaFinanceira categoria = CategoriaDespesa.seguro,
  }) => DadosDespesa(
    dataHora: quando ?? DateTime.now().subtract(const Duration(hours: 2)),
    categoria: categoria,
    valorCentavos: valor,
    km: km,
  );

  group('Início: cadastro, linha do tempo e exclusão reversível', () {
    testWidgets('despesa sem odômetro: grava de verdade, sem km nem leitura', (
      tester,
    ) async {
      await abrirInicio(tester);
      await central(tester, 'Registrar despesa');
      await escolher(tester, 'campo_categoria', 'Seguro');
      await tester.enterText(find.byKey(const Key('campo_valor')), '18990');
      await tester.pump();
      await tocar(tester, find.byKey(const Key('salvar_lancamento')));

      final salvas = await fin.listarDespesas(carro);
      expect(salvas.single.valorCentavos, 18990);
      expect(salvas.single.km, isNull);
      expect(
        (await registros.listarLeituras(carro))
            .where((l) => l.origem == OrigemLeitura.despesa),
        isEmpty,
      );
      // Linha do tempo: valor com sinal explícito, sem km (nem zero).
      expect(find.text('Seguro'), findsOneWidget);
      expect(find.text('−R\$ 189,90'), findsOneWidget);
      expect(find.text('0 km'), findsNothing);
    });

    testWidgets('despesa com odômetro: leitura vinculada e uma só linha', (
      tester,
    ) async {
      await abrirInicio(tester);
      await central(tester, 'Registrar despesa');
      await escolher(tester, 'campo_categoria', 'Pedágios');
      await tester.enterText(find.byKey(const Key('campo_valor')), '8250');
      await tester.enterText(find.byKey(const Key('campo_km')), '10300');
      await tester.pump();
      await tocar(tester, find.byKey(const Key('salvar_lancamento')));

      expect((await fin.listarDespesas(carro)).single.km, 10300);
      expect(await registros.odometroAtual(carro), 10300);
      expect(find.text('Pedágios'), findsOneWidget);
      expect(find.textContaining('10.300 km'), findsWidgets);
      // A leitura da despesa não aparece como lançamento próprio.
      expect(find.text('Despesa'), findsNothing);
    });

    testWidgets('receita: sinal positivo e nunca odômetro', (tester) async {
      await abrirInicio(tester);
      await central(tester, 'Registrar receita');
      expect(find.byKey(const Key('campo_km')), findsNothing);
      await escolher(tester, 'campo_categoria', 'Entregas');
      await tester.enterText(find.byKey(const Key('campo_valor')), '62000');
      await tester.pump();
      await tocar(tester, find.byKey(const Key('salvar_lancamento')));

      expect((await fin.listarReceitas(carro)).single.valorCentavos, 62000);
      expect(find.text('+R\$ 620,00'), findsOneWidget);
      expect(find.text('Entregas'), findsWidgets);
    });

    testWidgets('exclui e desfaz despesa com odômetro (leitura sai e volta)', (
      tester,
    ) async {
      await fin.salvarDespesa(carro, despesa(km: 10300));
      await abrirInicio(tester);
      expect(find.text('−R\$ 189,90'), findsOneWidget);

      await tester.tap(find.text('−R\$ 189,90'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Excluir'));
      await tester.pumpAndSettle();
      expect(find.text('Despesa excluída'), findsOneWidget);
      expect(find.text('−R\$ 189,90'), findsNothing);
      expect(await registros.odometroAtual(carro), 10000);

      await tester.tap(find.text('Desfazer'));
      await tester.pumpAndSettle();
      expect(find.text('−R\$ 189,90'), findsOneWidget);
      expect(await registros.odometroAtual(carro), 10300);
    });

    testWidgets('desfazer em conflito de odômetro mostra o motivo', (
      tester,
    ) async {
      final antes = DateTime.now().subtract(const Duration(days: 3));
      final id = await fin.salvarDespesa(
        carro,
        despesa(km: 10500, quando: antes),
      );
      await abrirInicio(tester);
      await tester.tap(find.text('−R\$ 189,90'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Excluir'));
      await tester.pumpAndSettle();
      // Leitura posterior menor torna a restauração incoerente.
      await registros.registrarLeitura(
        carro,
        km: 10100,
        dataHora: DateTime.now().subtract(const Duration(days: 1)),
      );
      await tester.tap(find.text('Desfazer'));
      await tester.pumpAndSettle();
      expect(find.text('−R\$ 189,90'), findsNothing);
      expect(
        (await fin.listarDespesas(carro)).where((d) => d.id == id),
        isEmpty,
      );
      expect(find.byType(SnackBar), findsWidgets);
    });

    testWidgets('edita a despesa e adiciona o odômetro', (tester) async {
      await fin.salvarDespesa(carro, despesa());
      await abrirInicio(tester);
      await tester.tap(find.text('−R\$ 189,90'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Editar'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('campo_valor')), '20000');
      await tester.enterText(find.byKey(const Key('campo_km')), '10400');
      await tester.pump();
      await tocar(tester, find.byKey(const Key('salvar_lancamento')));
      final d = (await fin.listarDespesas(carro)).single;
      expect(d.valorCentavos, 20000);
      expect(d.km, 10400);
      expect(find.text('−R\$ 200,00'), findsOneWidget);
    });

    testWidgets('filtros de despesas e receitas e busca por categoria', (
      tester,
    ) async {
      await fin.salvarDespesa(carro, despesa());
      await fin.salvarReceita(
        carro,
        DadosReceita(
          dataHora: DateTime.now().subtract(const Duration(hours: 1)),
          categoria: CategoriaReceita.entregas,
          valorCentavos: 5000,
        ),
      );
      await abrirInicio(tester);
      Future<void> chip(String rotulo) async {
        final alvo = find.widgetWithText(ChoiceChip, rotulo);
        await tester.drag(
          find.byKey(chaveInicioFiltros),
          const Offset(3000, 0),
        );
        await tester.pumpAndSettle();
        await tester.dragUntilVisible(
          alvo,
          find.byKey(chaveInicioFiltros),
          const Offset(-120, 0),
        );
        await tester.ensureVisible(alvo);
        await tester.pumpAndSettle();
        await tester.tap(alvo);
        await tester.pumpAndSettle();
      }

      await chip('Receitas');
      expect(find.text('+R\$ 50,00'), findsOneWidget);
      expect(find.text('−R\$ 189,90'), findsNothing);
      await chip('Despesas');
      expect(find.text('−R\$ 189,90'), findsOneWidget);
      await chip('Tudo');
      await tester.tap(find.byKey(chaveInicioBuscar));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(chaveInicioCampoBusca), 'entregas');
      await tester.pumpAndSettle();
      expect(find.text('+R\$ 50,00'), findsOneWidget);
      expect(find.text('−R\$ 189,90'), findsNothing);
    });
  });

  group('Histórico financeiro e categorias', () {
    testWidgets(
      'extrato do Início lista lançamentos reais e exclui com desfazer',
      (tester) async {
        await fin.salvarDespesa(carro, despesa());
        await abrirInicio(tester);
        await tester.tap(find.byKey(chaveInicioHistoricoFinanceiro));
        await tester.pumpAndSettle();
        expect(find.text('Histórico financeiro'), findsWidgets);
        expect(find.textContaining('189,90'), findsWidgets);
        await tester.tap(
          find.byKey(
            Key(
              'extrato_despesa_${(await fin.listarDespesas(carro)).single.id}',
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Excluir'));
        await tester.pumpAndSettle();
        expect((await fin.listarDespesas(carro)), isEmpty);
        await tester.tap(find.text('Desfazer'));
        await tester.pumpAndSettle();
        expect((await fin.listarDespesas(carro)), hasLength(1));
        expect(find.textContaining('189,90'), findsWidgets);
      },
    );

    testWidgets('gerenciar categorias cria categoria personalizada real', (
      tester,
    ) async {
      await abrirInicio(tester);
      await tester.tap(find.byKey(chaveInicioHistoricoFinanceiro));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('extrato_gerenciar_categorias')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('nova_categoria')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('campo_nome_categoria')),
        'rastreador',
      );
      await tester.tap(find.byKey(const Key('confirmar_categoria')));
      await tester.pumpAndSettle();
      expect((await fin.listarCategorias()).single.nome, 'Rastreador');
      expect(find.text('Rastreador'), findsWidgets);
    });

    testWidgets('detalhes do veículo dão acesso ao histórico financeiro', (
      tester,
    ) async {
      await fin.salvarReceita(
        carro,
        DadosReceita(
          dataHora: DateTime.now().subtract(const Duration(hours: 1)),
          categoria: CategoriaReceita.aluguel,
          valorCentavos: 7000,
        ),
      );
      tester.view.physicalSize = const Size(800, 3200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final v = (await veiculos.listarAtivos()).single;
      await tester.pumpWidget(
        MaterialApp(
          home: DetalhesVeiculoPage(
            veiculo: v,
            repositorio: veiculos,
            registros: registros,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('cartao_financeiro')));
      await tester.pumpAndSettle();
      expect(find.textContaining('70,00'), findsWidgets);
    });
  });

  group('Relatórios com despesas e receitas reais', () {
    final agora = DateTime(2026, 12, 22, 12);

    Future<void> relatorio(WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 6000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final controlador = ControladorGaragem(veiculos);
      addTearDown(controlador.dispose);
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox()); // estado novo a cada abertura
      await tester.pumpWidget(
        MaterialApp(
          home: RelatoriosPage(
            controlador: controlador,
            registros: registros,
            relogio: () => agora,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    String texto(String chave) =>
        tester0.widget<Text>(find.byKey(Key(chave))).data!;

    testWidgets(
      'soma as três fontes uma única vez; excluídos e outros meses ficam de fora',
      (tester) async {
        tester0 = tester;
        // Combustível e manutenção em dezembro/2026.
        await registros.salvarAbastecimento(
          carro,
          DadosAbastecimento(
            dataHora: DateTime(2026, 12, 5, 10),
            km: 10400,
            combustivel: Combustivel.etanol,
            quantidadeMilesimos: 40000,
            precoMilesimos: 5899,
            totalCentavos: 23596,
            tanqueCheio: true,
          ),
        );
        await ManutencoesLocais(registros).salvar(
          carro,
          DadosManutencao(
            dataHora: DateTime(2026, 12, 6, 10),
            km: 10450,
            tipo: TipoManutencao.preventiva,
            categoria: CategoriaManutencao.oleo,
            totalCentavos: 30000,
          ),
        );
        await fin.salvarDespesa(
          carro,
          despesa(quando: DateTime(2026, 12, 10, 10), valor: 10000),
        );
        final excluida = await fin.salvarDespesa(
          carro,
          despesa(quando: DateTime(2026, 12, 11, 10), valor: 99900),
        );
        await fin.excluirDespesa(excluida);
        await fin.salvarDespesa(
          carro,
          despesa(quando: DateTime(2026, 11, 10, 10), valor: 55500),
        );
        await fin.salvarReceita(
          carro,
          DadosReceita(
            dataHora: DateTime(2026, 12, 12, 10),
            categoria: CategoriaReceita.entregas,
            valorCentavos: 80000,
          ),
        );
        await relatorio(tester);

        // 23.596 + 30.000 + 10.000 = 63.596 (a despesa excluída e a de
        // novembro não entram; nada é contado duas vezes).
        expect(texto('fin_despesas_totais'), 'R\$ 635,96');
        expect(texto('fin_avulsas'), 'R\$ 100,00');
        expect(texto('fin_receitas'), 'R\$ 800,00');
        expect(texto('fin_saldo'), contains('164,04'));
      },
    );

    testWidgets('despesa com e sem odômetro: distância só vem das leituras', (
      tester,
    ) async {
      tester0 = tester;
      await registros.registrarLeitura(
        carro,
        km: 10200,
        dataHora: DateTime(2026, 12, 2, 9),
      );
      await fin.salvarDespesa(
        carro,
        despesa(quando: DateTime(2026, 12, 8, 10), valor: 5000),
      );
      await relatorio(tester);
      expect(find.text('Distância'), findsOneWidget);
      final sem = find.textContaining('200 km');
      expect(sem, findsWidgets);

      // Uma despesa com odômetro entra como leitura e estende a distância.
      await fin.salvarDespesa(
        carro,
        despesa(quando: DateTime(2026, 12, 9, 10), valor: 5000, km: 10500),
      );
      await relatorio(tester);
      expect(find.textContaining('500 km'), findsWidgets);
    });
  });
}

late WidgetTester tester0;
