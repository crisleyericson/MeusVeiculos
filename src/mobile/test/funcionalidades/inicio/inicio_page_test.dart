import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/inicio/apresentacao/inicio_page.dart';
import 'package:meus_veiculos/funcionalidades/inicio/apresentacao/inicio_shell.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/apresentacao/estado_garagem.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/apresentacao/formatadores_veiculo.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/registros_locais.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/registros.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart'
    hide Veiculo;

import '../veiculos/registros_test.dart' show bancoVazio, flex;

DadosAbastecimento abast(
  int km, {
  bool cheio = true,
  int milesimos = 40000,
  int total = 23596,
}) => DadosAbastecimento(
  dataHora: DateTime.now(),
  km: km,
  combustivel: Combustivel.etanol,
  quantidadeMilesimos: milesimos,
  precoMilesimos: 5899,
  totalCentavos: total,
  tanqueCheio: cheio,
);

void main() {
  late BancoLocal banco;
  late VeiculoRepositorioLocal veiculos;
  late RegistrosLocais registros;
  late String carro;

  setUp(() async {
    banco = bancoVazio();
    veiculos = VeiculoRepositorioLocal(banco);
    registros = RegistrosLocais(veiculos);
    carro = await veiculos.cadastrar(flex());
  });
  tearDown(() => banco.close());

  Future<void> abrir(WidgetTester tester, [RegistrosLocais? usar]) async {
    final controlador = ControladorGaragem(veiculos);
    addTearDown(controlador.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: InicioShell(
          controlador: controlador,
          repositorio: veiculos,
          registros: usar ?? registros,
          aoAbrirBackup: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('mostra veículo, mês e lançamento; só indicadores com dados', (
    tester,
  ) async {
    await registros.salvarAbastecimento(carro, abast(10400));
    await abrir(tester);

    expect(find.text('Civic'), findsNothing);
    expect(find.text('Carro'), findsOneWidget); // apelido
    expect(find.text('Honda Carro · 10.400 km'), findsOneWidget);
    expect(
      find.text(formatarMes(DateTime.now()).toUpperCase()),
      findsOneWidget,
    );
    expect(find.text('Etanol'), findsOneWidget);
    expect(find.text('R\$ 235,96'), findsWidgets); // gasto e lançamento
    // Um único tanque cheio só estabelece a referência: sem consumo.
    expect(find.text('Consumo médio'), findsNothing);
    expect(find.text('Autonomia estimada'), findsNothing);
    // Sem funcionalidades ainda inexistentes.
    expect(find.text('Lembretes'), findsNothing);
    expect(find.text('Relatórios'), findsNothing);
  });

  testWidgets('dois tanques cheios mostram consumo, autonomia e distância', (
    tester,
  ) async {
    await registros.salvarAbastecimento(carro, abast(10400));
    await registros.salvarAbastecimento(carro, abast(10900));
    await abrir(tester);

    // 500 km ÷ 40 L = 12,5 km/L; × 50 L de tanque = 625 km.
    expect(find.text('12,5 km/L'), findsOneWidget);
    expect(find.text('625 km'), findsOneWidget);
    expect(find.text('500 km'), findsWidgets);
    expect(find.text('Entre tanques cheios'), findsOneWidget);
  });

  testWidgets('filtra por categoria e busca por texto', (tester) async {
    await registros.salvarAbastecimento(carro, abast(10400));
    await registros.registrarLeitura(
      carro,
      km: 10500,
      dataHora: DateTime.now(),
    );
    await abrir(tester);
    expect(find.text('Etanol'), findsOneWidget);
    expect(find.text('Leitura avulsa'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Odômetro'));
    await tester.pumpAndSettle();
    expect(find.text('Etanol'), findsNothing);
    expect(find.text('Leitura avulsa'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Tudo'));
    await tester.tap(find.byKey(chaveInicioBuscar));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(chaveInicioCampoBusca), 'etanol');
    await tester.pumpAndSettle();
    expect(find.text('Leitura avulsa'), findsNothing);
    expect(find.text('Etanol'), findsOneWidget);
    await tester.enterText(find.byKey(chaveInicioCampoBusca), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('Nada encontrado com este filtro.'), findsOneWidget);
  });

  testWidgets('o odômetro inicial aparece como primeiro lançamento', (
    tester,
  ) async {
    await abrir(tester);
    expect(
      find.text(
        'Nenhum lançamento ainda. Toque em + para abastecer ou atualizar o odômetro.',
      ),
      findsNothing,
    );
    // O odômetro inicial já é um lançamento de odômetro.
    expect(find.text('Odômetro inicial'), findsOneWidget);
  });

  testWidgets('seletor troca de veículo e garagem segue na outra aba', (
    tester,
  ) async {
    final outro = await veiculos.cadastrar(flex('Reserva', 'ABC1D23'));
    await registros.salvarAbastecimento(outro, abast(10400));
    await abrir(tester);

    await tester.tap(find.byKey(chaveInicioSeletor));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reserva'));
    await tester.pumpAndSettle();
    expect(find.text('Etanol'), findsOneWidget);

    await tester.tap(find.text('Garagem'));
    await tester.pumpAndSettle();
    expect(find.text('Minha garagem'), findsOneWidget);
  });

  testWidgets('botão central oferece abastecer e atualizar o odômetro', (
    tester,
  ) async {
    await abrir(tester);
    await tester.tap(find.byKey(chaveBotaoCentral));
    await tester.pumpAndSettle();
    expect(find.text('Abastecer'), findsOneWidget);
    expect(find.text('Registrar despesa'), findsOneWidget);
    expect(find.text('Registrar receita'), findsOneWidget);
    expect(find.text('Atualizar odômetro'), findsOneWidget);
  });

  testWidgets('sem veículo pede o primeiro cadastro', (tester) async {
    await veiculos.inativar(carro);
    await abrir(tester);
    expect(find.byKey(chaveInicioSemVeiculo), findsOneWidget);
    expect(find.text('Cadastre seu primeiro veículo'), findsOneWidget);
  });

  testWidgets('ao voltar de Postos o histórico mostra o nome novo', (
    tester,
  ) async {
    final posto = await registros.salvarPosto(nome: 'Shell');
    await registros.salvarAbastecimento(
      carro,
      DadosAbastecimento(
        dataHora: DateTime.now(),
        km: 10400,
        combustivel: Combustivel.etanol,
        quantidadeMilesimos: 40000,
        precoMilesimos: 5899,
        totalCentavos: 23596,
        tanqueCheio: true,
        postoId: posto,
      ),
    );
    await abrir(tester);
    expect(find.textContaining('Shell'), findsOneWidget);

    await tester.tap(find.text('Postos'));
    await tester.pumpAndSettle();
    await registros.salvarPosto(id: posto, nome: 'Shell Centro');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.textContaining('Shell Centro'), findsOneWidget);
  });

  testWidgets('falha no Desfazer avisa em vez de quebrar', (tester) async {
    await registros.salvarAbastecimento(carro, abast(10400));
    await abrir(tester, _RegistrosSemDesfazer(veiculos));
    await tester.tap(find.text('Etanol'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Excluir'));
    await tester.pumpAndSettle();
    expect(find.text('Abastecimento excluído'), findsOneWidget);
    await tester.tap(find.text('Desfazer'));
    await tester.pumpAndSettle();
    expect(find.text('Não foi possível desfazer.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _RegistrosSemDesfazer extends RegistrosLocais {
  _RegistrosSemDesfazer(super.veiculos);

  @override
  Future<void> desfazerExclusao(String id) => throw StateError('falha');
}
