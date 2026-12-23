import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/apresentacao/categorias_ui.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/apresentacao/formulario_financeiro_page.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/dominio/categorias.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo.dart';
import 'package:meus_veiculos/nucleo/visual/tema.dart';

import 'repositorio_fake.dart';

/// Razão de contraste WCAG entre duas cores opacas.
double contraste(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final claro = la > lb ? la : lb;
  final escuro = la > lb ? lb : la;
  return (claro + 0.05) / (escuro + 0.05);
}

void main() {
  final tema = Visual.tema;
  final dialogo = tema.colorScheme.surfaceContainerHigh;

  test('textos e ações atendem 4,5:1 (WCAG 1.4.3) nas superfícies usadas', () {
    final pares = <String, double>{
      'texto/fundo': contraste(Visual.texto, Visual.fundo),
      'texto/superfície': contraste(Visual.texto, Visual.superficie),
      'secundário/fundo': contraste(Visual.secundario, Visual.fundo),
      'secundário/superfície': contraste(Visual.secundario, Visual.superficie),
      'secundário/elevada': contraste(Visual.secundario, Visual.elevada),
      'ação/fundo': contraste(
        acaoTexto.foregroundColor!.resolve({})!,
        Visual.fundo,
      ),
      'ação/diálogo': contraste(
        acaoTexto.foregroundColor!.resolve({})!,
        dialogo,
      ),
      'erro/diálogo': contraste(erroLegivel, dialogo),
      'texto sobre botão primário': contraste(Visual.texto, Visual.azul),
    };
    pares.forEach((nome, razao) {
      expect(razao, greaterThanOrEqualTo(4.5), reason: '$nome = $razao');
    });
  });

  test(
    'barras e indicadores atendem 3:1 (WCAG 1.4.11) sobre o fundo do cartão',
    () {
      for (final cor in const [
        Color(0xFFFBBF24), // despesas
        Visual.sucesso, // receitas
        Color(0xFFA78BFA), // manutenção
        Color(0xFFF472B6), // avulsas
      ]) {
        expect(contraste(cor, Visual.elevada), greaterThanOrEqualTo(3));
      }
    },
  );

  testWidgets('o atalho "Nova categoria" usa a cor de ação legível', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: tema,
        home: FormularioFinanceiroPage(
          repositorio: RepositorioFake(),
          tipo: TipoLancamento.despesa,
          veiculos: const [
            Veiculo(id: 'v1', ativo: true, principal: true, apelido: 'Fit'),
          ],
          agora: () => DateTime(2026, 12, 22, 9, 5),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final botao = tester.widget<TextButton>(
      find.byKey(const Key('nova_categoria')),
    );
    expect(botao.style?.foregroundColor?.resolve({}), Visual.azulClaro);
  });
}
