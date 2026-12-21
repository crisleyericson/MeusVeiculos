import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:integration_test/integration_test.dart';
import 'package:meus_veiculos/funcionalidades/identidade/apresentacao/tela_boas_vindas.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/apresentacao/garagem_page.dart';
import 'package:meus_veiculos/main.dart' as app;
import 'package:meus_veiculos/main.dart'
    show FechamentoBancoObservavel, MeusVeiculosApp;
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart';
import 'package:meus_veiculos/nucleo/identidade/cliente_https_development.dart';

import 'support/network_policy.dart';

/// Usa o mesmo isolate de background do Drift que a producao
/// (`NativeDatabase.createBackgroundConnection`), apontando para um arquivo
/// temporario isolado — nunca o caminho real do app.
class _BancoTemporario extends BancoLocal {
  _BancoTemporario(File arquivo)
      : super.comExecutor(NativeDatabase.createBackgroundConnection(arquivo));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('sem sessão mantém a garagem fechada e não usa a rede', (tester) async {
    final diretorio = await Directory.systemTemp.createTemp('garagem_integracao_');
    final arquivo = File('${diretorio.path}${Platform.pathSeparator}teste.sqlite');
    final banco = _BancoTemporario(arquivo);
    var iniciou = false;
    FechamentoBancoObservavel? estadoApp;

    addTearDown(() async {
      try {
        if (iniciou) {
          await tester.pumpWidget(const SizedBox());
          await estadoApp?.fechamentoBanco;
        } else {
          await banco.close();
        }
      } finally {
        // A limpeza do diretorio temporario ocorre mesmo que o fechamento
        // do banco acima tenha lancado erro.
        if (await diretorio.exists()) await diretorio.delete(recursive: true);
      }
    });
    NetworkPolicy.installFailOnNetworkAttempt();
    addTearDown(NetworkPolicy.uninstall);

    app.main(criarBanco: () {
      iniciou = true;
      return banco;
    });
    for (var i = 0; i < 150; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (find.byType(TelaBoasVindas).evaluate().isNotEmpty) break;
    }
    if (find.byType(MeusVeiculosApp).evaluate().isNotEmpty) {
      estadoApp = tester.state(find.byType(MeusVeiculosApp))
          as FechamentoBancoObservavel;
    }
    expect(find.byType(TelaBoasVindas), findsOneWidget);
    expect(find.byType(GaragemPage), findsNothing);
    expect(NetworkPolicy.attempts, isEmpty);
  });

  // Exige a API local e `adb reverse tcp:7443 tcp:7443`.
  testWidgets('HTTPS Development: somente a CA local é aceita', (tester) async {
    final saude = Uri.parse('https://localhost:7443/health');
    final confiavel = ClienteHttpsDevelopment();
    final padrao = http.Client();
    addTearDown(() {
      confiavel.close();
      padrao.close();
    });

    await tester.runAsync(() async {
      expect((await confiavel.get(saude)).statusCode, 200);
      await expectLater(padrao.get(saude), throwsA(isA<HandshakeException>()));
    });
  });
}
