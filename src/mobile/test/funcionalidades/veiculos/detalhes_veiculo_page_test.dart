import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/apresentacao/detalhes_veiculo_page.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo.dart';

void main() {
  testWidgets('formata placa antiga como na garagem', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: DetalhesVeiculoPage(
        veiculo: Veiculo(
          id: 'id',
          ativo: true,
          principal: false,
          placaNormalizada: 'ABC1234',
        ),
      ),
    ));

    expect(find.text('ABC-1234'), findsOneWidget);
  });
}
