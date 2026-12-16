import 'dart:async';

import 'package:drift/native.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart'
    hide Veiculo;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/apresentacao/estado_garagem.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/apresentacao/garagem_page.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo_repositorio.dart';
import 'package:meus_veiculos/main.dart';

class RepositorioTeste implements VeiculoRepositorio {
  RepositorioTeste(this.respostas);
  final List<Future<List<Veiculo>> Function()> respostas;
  int leituras = 0;
  @override
  Future<void> atualizar(String id, CadastroVeiculo cadastro) async {}

  @override
  Future<void> definirPrincipal(String id) async {}

  @override
  Future<List<Veiculo>> listarAtivos() => respostas[leituras++]();

  @override
  Future<String> cadastrar(CadastroVeiculo cadastro) async => 'novo';
}

void main() {
  testWidgets('apresenta carregamento e garagem vazia em português', (
    tester,
  ) async {
    final espera = Completer<List<Veiculo>>();
    final controlador = ControladorGaragem(
      RepositorioTeste([() => espera.future]),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: GaragemPage(
          controlador: controlador,
          repositorio: RepositorioTeste([() async => []]),
        ),
      ),
    );
    expect(find.text('Minha garagem'), findsOneWidget);
    expect(find.byKey(chaveGaragemCarregando), findsOneWidget);
    espera.complete([]);
    await tester.pump();
    expect(find.byKey(chaveGaragemVazia), findsOneWidget);
    expect(find.textContaining('Sua garagem está vazia'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    controlador.dispose();
  });

  testWidgets('apresenta dados em português', (tester) async {
    final controlador = ControladorGaragem(
      RepositorioTeste([
        () async => [const Veiculo(id: 'opaco', ativo: true, principal: true)],
      ]),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: GaragemPage(
          controlador: controlador,
          repositorio: RepositorioTeste([() async => []]),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Veículo com cadastro incompleto'), findsOneWidget);
    expect(find.textContaining('Não informado'), findsOneWidget);
    expect(find.text('opaco'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    controlador.dispose();
  });

  testWidgets('oferece cadastrar outro veículo quando há dados', (
    tester,
  ) async {
    final controlador = ControladorGaragem(
      RepositorioTeste([
        () async => [const Veiculo(id: 'opaco', ativo: true, principal: true)],
      ]),
    );
    final repositorio = RepositorioTeste([() async => []]);
    await tester.pumpWidget(
      MaterialApp(
        home: GaragemPage(controlador: controlador, repositorio: repositorio),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Cadastrar outro veículo'));
    await tester.pumpAndSettle();

    expect(find.text('Cadastrar veículo'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    controlador.dispose();
  });

  testWidgets('mostra erro seguro e tentar novamente refaz leitura', (
    tester,
  ) async {
    final repositorio = RepositorioTeste([
      () async => throw Exception('SELECT segredo C:/dados'),
      () async => [],
    ]);
    final controlador = ControladorGaragem(repositorio);
    await tester.pumpWidget(
      MaterialApp(
        home: GaragemPage(
          controlador: controlador,
          repositorio: RepositorioTeste([() async => []]),
        ),
      ),
    );
    await tester.pump();
    expect(find.text(mensagemErroLeituraGaragem), findsOneWidget);
    expect(find.textContaining('SELECT'), findsNothing);
    await tester.tap(find.text('Tentar novamente'));
    await tester.pump();
    expect(repositorio.leituras, 2);
    expect(find.byKey(chaveGaragemVazia), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    controlador.dispose();
  });

  testWidgets('aplicativo usa locale pt-BR', (tester) async {
    await tester.pumpWidget(
      MeusVeiculosApp(
        criarBanco: () => BancoLocal.comExecutor(NativeDatabase.memory()),
      ),
    );
    await tester.pump();
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.locale, const Locale('pt', 'BR'));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'definir principal nos detalhes recarrega a lista da garagem',
    (tester) async {
      const veiculo = Veiculo(
        id: 'v1',
        ativo: true,
        principal: false,
        apelido: 'Carro',
      );
      const veiculoPrincipal = Veiculo(
        id: 'v1',
        ativo: true,
        principal: true,
        apelido: 'Carro',
      );
      final controladorRepo = RepositorioTeste([
        () async => [veiculo],
        () async => [veiculoPrincipal],
      ]);
      final controlador = ControladorGaragem(controladorRepo);
      final paginaRepo = RepositorioTeste([
        () async => [veiculo],
      ]);
      await tester.pumpWidget(
        MaterialApp(
          home: GaragemPage(
            controlador: controlador,
            repositorio: paginaRepo,
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Carro'), findsOneWidget);
      expect(find.text('Principal'), findsNothing);

      await tester.tap(find.text('Carro'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Definir como principal'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Definir como principal'));
      await tester.pumpAndSettle();

      expect(
        controladorRepo.leituras,
        2,
        reason:
            'controlador.carregar() deve recarregar apos definir principal',
      );
      expect(find.text('Principal'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      controlador.dispose();
    },
  );
}
