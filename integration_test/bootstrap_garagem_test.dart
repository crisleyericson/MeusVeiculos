import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/apresentacao/garagem_page.dart';
import 'package:meus_veiculos/main.dart' as app;

import 'support/network_policy.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'abre a GaragemPage diretamente, sem login e sem tentativa de rede',
    (tester) async {
      NetworkPolicy.installFailOnNetworkAttempt();
      addTearDown(NetworkPolicy.uninstall);

      app.main();

      // Banco real: aguarda sair do carregamento (ate 15 s).
      for (var i = 0; i < 150; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        if (find.byKey(chaveGaragemCarregando).evaluate().isEmpty &&
            find.byType(GaragemPage).evaluate().isNotEmpty) {
          break;
        }
      }

      expect(find.byType(GaragemPage), findsOneWidget);
      expect(find.byKey(chaveGaragemCarregando), findsNothing);
      expect(find.byKey(chaveGaragemErro), findsNothing);
      expect(find.textContaining('Entrar'), findsNothing);
      expect(find.textContaining('Login'), findsNothing);
      expect(find.byType(TextField), findsNothing);
      expect(NetworkPolicy.attempts, isEmpty);
    },
  );
}
