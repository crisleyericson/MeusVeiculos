import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/backup/apresentacao/backup_page.dart';
import 'package:meus_veiculos/funcionalidades/backup/dados/backup_local.dart';
import 'package:meus_veiculos/funcionalidades/backup/dados/seletor_arquivos.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/apresentacao/garagem_page.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart';
import 'package:meus_veiculos/main.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart';
import 'package:meus_veiculos/nucleo/identidade/configuracao_ambiente.dart';
import 'package:meus_veiculos/nucleo/identidade/servico_sessao.dart';

import 'backup_local_test.dart' show cadastro;

class _Sessao extends ServicoSessao {
  _Sessao(ConfiguracaoAmbiente ambiente, {this.atual = EstadoSessao.anonimo})
    : super(ambiente: ambiente);
  final EstadoSessao atual;

  @override
  EstadoSessao get estado => atual;

  @override
  Future<void> inicializar() async {}
}

class _Seletor implements SeletorArquivos {
  Uint8List? salvo;
  bool cancelar = false;

  @override
  Future<bool> salvar(String nome, Uint8List bytes) async {
    if (cancelar) return false;
    salvo = bytes;
    return true;
  }

  @override
  Future<Uint8List?> abrir() async => cancelar ? null : salvo;
}

Future<void> abrirApp(WidgetTester tester, ServicoSessao sessao) async {
  final banco = BancoLocal.comExecutor(NativeDatabase.memory());
  await VeiculoRepositorioLocal(banco).cadastrar(cadastro('Sem dono'));
  await VeiculoRepositorioLocal(
    banco,
    issuer: 'https://id.invalid',
    subject: 'a',
  ).cadastrar(cadastro('Da conta'));
  await tester.pumpWidget(
    MeusVeiculosApp(criarBanco: () => banco, criarSessao: () => sessao),
  );
  await tester.pumpAndSettle();
  // A tela inicial é o histórico; a garagem é a segunda aba.
  await tester.tap(find.text('Garagem'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('sem autenticação configurada: garagem direta e sem login', (
    tester,
  ) async {
    await abrirApp(tester, _Sessao(ConfiguracaoAmbiente.producao));
    expect(find.byType(GaragemPage), findsOneWidget);
    expect(find.text('Sem dono'), findsOneWidget);
    expect(find.text('Da conta'), findsNothing);
    expect(find.byTooltip('Conta'), findsNothing);
    expect(find.byTooltip('Backup'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('login é secundário e permite voltar à garagem', (tester) async {
    await abrirApp(tester, _Sessao(ConfiguracaoAmbiente.desenvolvimento));
    await tester.tap(find.byTooltip('Conta'));
    await tester.pumpAndSettle();
    expect(find.text('Entrar'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Sem dono'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('sessão expirada mantém a garagem local e oculta a conta', (
    tester,
  ) async {
    await abrirApp(
      tester,
      _Sessao(
        ConfiguracaoAmbiente.desenvolvimento,
        atual: EstadoSessao.expirado,
      ),
    );
    expect(find.text('Sem dono'), findsOneWidget);
    expect(find.text('Da conta'), findsNothing);
    expect(find.textContaining('Sessão expirada'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('salva, cancela e restaura pela tela de backup', (tester) async {
    final origem = BancoLocal.comExecutor(NativeDatabase.memory());
    final destino = BancoLocal.comExecutor(NativeDatabase.memory());
    addTearDown(origem.close);
    addTearDown(destino.close);
    await VeiculoRepositorioLocal(origem).cadastrar(cadastro('Guardado'));
    final seletor = _Seletor()..cancelar = true;

    Future<void> abrir(BancoLocal banco) => tester.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        home: BackupPage(
          backup: BackupLocal(VeiculoRepositorioLocal(banco)),
          seletor: seletor,
        ),
      ),
    );

    await abrir(origem);
    await tester.tap(find.text('Salvar backup'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Backup salvo'), findsNothing);

    seletor.cancelar = false;
    await tester.tap(find.text('Salvar backup'));
    await tester.pumpAndSettle();
    expect(find.text('Backup salvo com 1 veículo.'), findsOneWidget);

    await abrir(destino);
    await tester.tap(find.text('Restaurar de um arquivo'));
    await tester.pumpAndSettle();
    expect(find.text('Novos neste aparelho: 1'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(await VeiculoRepositorioLocal(destino).listarAtivos(), isEmpty);

    await tester.tap(find.text('Restaurar de um arquivo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restaurar'));
    await tester.pumpAndSettle();
    expect(find.text('Restauração concluída. Adicionados: 1.'), findsOneWidget);

    seletor.salvo = Uint8List.fromList([1, 2, 3]);
    await tester.tap(find.text('Restaurar de um arquivo'));
    await tester.pumpAndSettle();
    expect(find.text('Este arquivo não é um backup válido.'), findsOneWidget);
  });
}
