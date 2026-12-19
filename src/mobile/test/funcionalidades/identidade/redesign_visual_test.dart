import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/identidade/apresentacao/tela_boas_vindas.dart';
import 'package:meus_veiculos/funcionalidades/identidade/apresentacao/tela_recuperar_senha.dart';
import 'package:meus_veiculos/nucleo/identidade/conta_servico.dart';
import 'package:meus_veiculos/nucleo/visual/tema.dart';

void main() {
  testWidgets('boas-vindas corresponde ao golden', (tester) async {
    final fonte = FontLoader('Manrope')
      ..addFont(rootBundle.load('assets/fonts/Manrope.ttf'));
    await fonte.load();
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(theme: Visual.tema, home: const TelaBoasVindas()),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(TelaBoasVindas),
      matchesGoldenFile('goldens/boas_vindas.png'),
    );
  });

  testWidgets('recuperação permanece acessível com texto ampliado', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final servico = ContaServico();
    addTearDown(servico.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: Visual.tema,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(1.5)),
          child: child!,
        ),
        home: TelaRecuperarSenha(servico: servico),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Já tenho um código'));
    expect(find.text('Já tenho um código'), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(
      tester.getSemantics(find.text('Já tenho um código')),
      matchesSemantics(
        label: 'Já tenho um código',
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
        hasTapAction: true,
        hasFocusAction: true,
      ),
    );
  });
}
