import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/apresentacao/formatadores_veiculo.dart';

void main() {
  test('formata odômetro em padrão brasileiro sem alterar o valor', () {
    expect(formatarOdometro(0), '0 km');
    expect(formatarOdometro(27600), '27.600 km');
    expect(formatarOdometro(null), 'Não informado');
  });
}
