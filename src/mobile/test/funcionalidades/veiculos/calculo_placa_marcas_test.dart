import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/apresentacao/mascara_placa.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/calculo_abastecimento.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/marcas.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/registros.dart';

/// Digita caractere a caractere no fim do campo.
String digitar(String texto) {
  var valor = TextEditingValue.empty;
  for (final c in texto.split('')) {
    final novo = valor.text + c;
    valor = const MascaraPlaca().formatEditUpdate(
      valor,
      TextEditingValue(
        text: novo,
        selection: TextSelection.collapsed(offset: novo.length),
      ),
    );
  }
  return valor.text;
}

String aplicar(String antes, String depois) => const MascaraPlaca()
    .formatEditUpdate(
      TextEditingValue(text: antes),
      TextEditingValue(text: depois),
    )
    .text;

void main() {
  group('cálculo', () {
    test('calcula o total sem ponto flutuante', () {
      final c = CalculoAbastecimento()
        ..informar(CampoValor.quantidade, lerDecimal('40,000', 3))
        ..informar(CampoValor.preco, lerDecimal('5,899', 3));
      expect(c[CampoValor.total], 23596);
      expect(c.calculado, CampoValor.total);
    });

    test('calcula preço e quantidade; os dois últimos prevalecem', () {
      final c = CalculoAbastecimento()
        ..informar(CampoValor.total, 10000)
        ..informar(CampoValor.preco, 4000);
      expect(c[CampoValor.quantidade], 25000);
      c.informar(CampoValor.quantidade, 20000);
      expect(c.calculado, CampoValor.total);
      expect(c[CampoValor.total], 8000);
    });

    test('total da bomba mantém os três e avisa acima de R\$ 0,05', () {
      final c = CalculoAbastecimento()
        ..informar(CampoValor.quantidade, 40000)
        ..informar(CampoValor.preco, 5899)
        ..informar(CampoValor.total, 23601);
      expect(c[CampoValor.quantidade], 40000);
      expect(c[CampoValor.total], 23601);
      expect(c.calculado, isNull);
      expect(c.divergente, isFalse);
      c.informar(CampoValor.total, 23602);
      expect(c.divergente, isTrue);
    });

    test('limpar um campo desfaz o calculado', () {
      final c = CalculoAbastecimento()
        ..informar(CampoValor.quantidade, 40000)
        ..informar(CampoValor.preco, 5899)
        ..informar(CampoValor.preco, null);
      expect(c[CampoValor.total], isNull);
      expect(c[CampoValor.quantidade], 40000);
    });

    test('arredonda metade para cima', () {
      expect(totalDe(1000, 5), 1); // R$ 0,005
      expect(precoDe(10000, 3000), 33333);
      expect(quantidadeDe(200, 3000), 667);
    });

    test('lê e formata no padrão brasileiro', () {
      expect(lerDecimal('1.234,5', 2), 123450);
      expect(lerDecimal('5.899', 3), 5899);
      expect(lerDecimal('5,8999', 3), isNull);
      expect(lerDecimal('-1', 2), isNull);
      expect(lerDecimal('', 2), isNull);
      expect(formatarReais(123456), 'R\$ 1.234,56');
      expect(formatarDecimal(5, 3), '0,005');
    });
  });

  group('máscara de placa', () {
    test('digitação nos dois padrões', () {
      expect(digitar('qwe4r56'), 'QWE-4R56');
      expect(digitar('abc1234'), 'ABC-1234');
    });

    test('caractere fora da posição não entra', () {
      expect(digitar('abcd'), 'ABC');
      expect(digitar('ab1'), 'AB');
      expect(digitar('abc12345'), 'ABC-1234');
    });

    test('colagem com ou sem hífen e espaços', () {
      for (final texto in ['qwe4r56', 'QWE-4R56', ' qwe 4r56 ']) {
        expect(aplicar('', texto), 'QWE-4R56');
      }
    });

    test('apagar no meio não descarta o restante', () {
      expect(aplicar('ABC-1234', 'AB-1234'), 'AB-1234');
      expect(aplicar('AB-1234', 'ABC-1234'), 'ABC-1234');
    });
  });

  group('marcas', () {
    test('encontra por nome e apelido sem acentos', () {
      expect(buscarMarca('honda')?.nome, 'Honda');
      expect(buscarMarca(' VW ')?.nome, 'Volkswagen');
      expect(buscarMarca('GM')?.nome, 'Chevrolet');
      expect(buscarMarca('citroen')?.nome, 'Citroën');
      expect(buscarMarca('Desconhecida'), isNull);
    });

    test('logotipo depende do fabricante e do tipo, sem exigir tipo', () {
      final honda = buscarMarca('Honda')!;
      expect(honda.logoPara(TipoVeiculo.carro), 'honda');
      expect(honda.logoPara(TipoVeiculo.motocicleta), 'honda-moto');
      // Cadastro antigo, sem tipo: mantém o logotipo padrão.
      expect(honda.logoPara(null), 'honda');
      // Sem variante própria, a moto usa o logotipo padrão.
      expect(
        buscarMarca('Yamaha')!.logoPara(TipoVeiculo.motocicleta),
        'yamaha',
      );
      expect(buscarMarca('Suzuki')!.logoPara(TipoVeiculo.carro), 'suzuki');
    });

    test('todo logotipo declarado existe em assets/marcas', () {
      for (final m in marcas) {
        for (final logo in [m.logo, m.logoMoto].nonNulls) {
          expect(
            File('assets/marcas/$logo.png').existsSync(),
            isTrue,
            reason: '${m.nome}: $logo.png',
          );
        }
      }
    });

    test('filtra por tipo', () {
      final motos = filtrarMarcas(TipoVeiculo.motocicleta);
      expect(motos, hasLength(15));
      expect(motos.every((m) => m.moto), isTrue);
      expect(filtrarMarcas(TipoVeiculo.carro), hasLength(29));
      expect(filtrarMarcas(null), hasLength(marcas.length));
      expect(filtrarMarcas(null, 'merced').single.nome, 'Mercedes-Benz');
    });

    test('toda marca com logo tem o arquivo, com origem anotada', () {
      final origem = File('assets/marcas/ORIGEM.md').readAsStringSync();
      for (final marca in marcas) {
        if (marca.logo == null) continue;
        expect(
          File('assets/marcas/${marca.logo}.png').existsSync(),
          isTrue,
          reason: marca.nome,
        );
        expect(origem, contains('`${marca.logo}.png`'));
      }
    });
  });
}
