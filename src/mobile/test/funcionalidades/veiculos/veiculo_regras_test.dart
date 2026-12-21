import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo_regras.dart';

void main() {
  test('veículo legado expõe apelido ausente', () {
    const veiculo = Veiculo(id: '1', ativo: true, principal: false);
    expect(veiculo.apelido, isNull);
    expect([
      veiculo.marca,
      veiculo.modelo,
      veiculo.ano,
      veiculo.odometroInicialKm,
      veiculo.placaNormalizada,
    ], everyElement(isNull));
  });

  test('valida textos obrigatórios', () {
    expect(VeiculoRegras.textoObrigatorio('  ', 'apelido'), isNotNull);
    expect(VeiculoRegras.textoObrigatorio('  Carro  ', 'apelido'), isNull);
  });

  test('valida ano inteiro nos limites dinâmicos', () {
    final agora = DateTime(2026);
    for (final valor in ['1886', '2027']) {
      expect(VeiculoRegras.ano(valor, agora: agora), isNull);
    }
    for (final valor in ['1885', '2028', '2020.5', '']) {
      expect(VeiculoRegras.ano(valor, agora: agora), isNotNull);
    }
  });

  test('valida odômetro inteiro não negativo', () {
    for (final valor in ['0', '123']) {
      expect(VeiculoRegras.odometro(valor), isNull);
    }
    for (final valor in ['-1', '1.5', '']) {
      expect(VeiculoRegras.odometro(valor), isNotNull);
    }
  });

  test('normaliza e valida placas antiga e Mercosul', () {
    expect(VeiculoRegras.normalizarPlaca(' abc-1234 '), 'ABC1234');
    expect(VeiculoRegras.normalizarPlaca(' abc 1d23 '), 'ABC1D23');
    expect(VeiculoRegras.placa('abc-1234'), isNull);
    expect(VeiculoRegras.placa('ABC1D23'), isNull);
    expect(VeiculoRegras.placa('ABC-12É4'), isNotNull);
    expect(VeiculoRegras.placa(''), isNull);
    expect(VeiculoRegras.formatarPlaca('abc1234'), 'ABC-1234');
    expect(VeiculoRegras.formatarPlaca('abc1d23'), 'ABC-1D23');
  });

  test('ordena sem distinção de caixa e desempata por id', () {
    final lista = [
      const Veiculo(id: '2', ativo: true, principal: false, apelido: 'carro'),
      const Veiculo(id: '1', ativo: true, principal: false, apelido: 'Carro'),
      const Veiculo(id: '0', ativo: true, principal: false),
    ]..sort(VeiculoRegras.comparar);
    expect(lista.map((v) => v.id), ['0', '1', '2']);
  });
}
