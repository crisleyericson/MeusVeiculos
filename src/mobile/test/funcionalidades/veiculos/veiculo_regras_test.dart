import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo.dart';

void main() {
  test('veículo legado expõe apelido ausente', () {
    const veiculo = Veiculo(id: '1', ativo: true, principal: false);
    expect(veiculo.apelido, isNull);
  });
}
