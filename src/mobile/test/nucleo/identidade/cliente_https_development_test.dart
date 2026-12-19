import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:meus_veiculos/nucleo/identidade/cliente_https_development.dart';

void main() {
  test(
    'rejeita origens fora de localhost:7443 antes de carregar certificado',
    () async {
      var carregou = false;
      final client = ClienteHttpsDevelopment(
        carregarCertificado: () async {
          carregou = true;
          return Uint8List(0);
        },
      );
      addTearDown(client.close);
      for (final endereco in [
        'http://localhost:7443/',
        'https://localhost:7444/',
        'https://127.0.0.1:7443/',
        'https://exemplo.invalid:7443/',
        'https://usuario@localhost:7443/',
      ]) {
        await expectLater(
          client.send(http.Request('GET', Uri.parse(endereco))),
          throwsArgumentError,
        );
      }
      expect(carregou, isFalse);
    },
  );

  test('certificado ausente falha sem permitir acesso', () async {
    final client = ClienteHttpsDevelopment(
      carregarCertificado: () async => throw StateError('ausente'),
    );
    addTearDown(client.close);
    await expectLater(
      client.send(http.Request('GET', Uri.parse('https://localhost:7443/'))),
      throwsStateError,
    );
  });
}
