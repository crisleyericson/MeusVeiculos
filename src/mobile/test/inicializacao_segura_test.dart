import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/apresentacao/garagem_page.dart';
import 'package:meus_veiculos/main.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart';
import 'package:meus_veiculos/nucleo/identidade/servico_sessao.dart';

class SessaoTeste extends ServicoSessao {
  SessaoTeste({this.falhar = false});
  final bool falhar;

  @override
  Future<void> inicializar() async {
    if (falhar) throw StateError('falha simulada');
  }
}

void main() {
  for (final falhar in [false, true]) {
    testWidgets('inicialização segura com falha=$falhar', (tester) async {
      await tester.pumpWidget(
        MeusVeiculosApp(
          criarBanco: () => BancoLocal.comExecutor(NativeDatabase.memory()),
          criarSessao: () => SessaoTeste(falhar: falhar),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(GaragemPage), findsNothing);
      expect(find.text('Entrar'), findsOneWidget);
      expect(find.textContaining('temporariamente indispon?vel'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
