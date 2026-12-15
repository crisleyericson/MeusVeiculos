import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/apresentacao/garagem_page.dart';
import 'package:meus_veiculos/main.dart' as app;
import 'package:meus_veiculos/main.dart'
    show FechamentoBancoObservavel, MeusVeiculosApp;
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart';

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

  testWidgets('abre a GaragemPage diretamente, sem login e sem tentativa de rede', (tester) async {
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
      if (find.byKey(chaveGaragemCarregando).evaluate().isEmpty &&
          find.byType(GaragemPage).evaluate().isNotEmpty) {
        break;
      }
    }
    if (find.byType(MeusVeiculosApp).evaluate().isNotEmpty) {
      estadoApp = tester.state(find.byType(MeusVeiculosApp))
          as FechamentoBancoObservavel;
    }
    expect(find.byType(GaragemPage), findsOneWidget);
    expect(find.byKey(chaveGaragemCarregando), findsNothing);
    expect(find.byKey(chaveGaragemErro), findsNothing);
    expect(find.textContaining('Entrar'), findsNothing);
    expect(find.textContaining('Login'), findsNothing);
    expect(find.byType(TextField), findsNothing);
    expect(NetworkPolicy.attempts, isEmpty);
    expect(await arquivo.exists(), isTrue);
  });
}
