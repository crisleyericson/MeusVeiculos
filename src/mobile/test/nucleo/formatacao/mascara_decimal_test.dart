import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/nucleo/formatacao/capitalizacao.dart';
import 'package:meus_veiculos/nucleo/formatacao/mascara_decimal.dart';

TextEditingValue _v(String t) => TextEditingValue(
  text: t,
  selection: TextSelection.collapsed(offset: t.length),
);

String _aplicar(MascaraDecimal m, String antes, String depois) =>
    m.formatEditUpdate(_v(antes), _v(depois)).text;

void main() {
  const duas = MascaraDecimal(2);
  const tres = MascaraDecimal(3);

  test('digitação progressiva da direita para a esquerda', () {
    var t = '';
    final passos = <String>[];
    for (final d in '10000'.split('')) {
      t = _aplicar(duas, t, '$t$d');
      passos.add(t);
    }
    expect(passos, ['0,01', '0,10', '1,00', '10,00', '100,00']);
    expect(_aplicar(duas, '', '200'), '2,00');
    expect(_aplicar(duas, '', '123456789'), '1.234.567,89');
  });

  test('três casas preservam litros e preço', () {
    expect(_aplicar(tres, '', '11995'), '11,995');
    expect(_aplicar(tres, '', '1'), '0,001');
    expect(_aplicar(tres, '9,99', '9,990'), '9,990');
  });

  test('apagar remove o último dígito e zero esvazia o campo', () {
    expect(_aplicar(duas, '100,00', '100,0'), '10,00');
    expect(_aplicar(duas, '0,01', '0,0'), '');
    expect(_aplicar(duas, '', ''), '');
  });

  test('selecionar e substituir recalcula', () {
    expect(_aplicar(duas, '100,00', '5'), '0,05');
  });

  test('colar', () {
    expect(_aplicar(duas, '', '119,83'), '119,83');
    expect(_aplicar(duas, '', '119.83'), '119,83');
    expect(_aplicar(tres, '', '1,5'), '1,500');
    expect(_aplicar(tres, '', '9,990'), '9,990');
    expect(_aplicar(duas, '', 'abc'), '');
    expect(_aplicar(duas, '1,00', '1,00abc'), '1,00');
  });

  test('zero visível mostra 0,00 ao digitar e esvazia ao apagar', () {
    const m = MascaraDecimal(2, zeroVisivel: true);
    expect(_aplicar(m, '', '0'), '0,00');
    // Selecionar tudo e digitar 0 não é apagar.
    final r = m.formatEditUpdate(
      const TextEditingValue(
        text: '160,00',
        selection: TextSelection(baseOffset: 0, extentOffset: 6),
      ),
      _v('0'),
    );
    expect(r.text, '0,00');
    expect(_aplicar(m, '0,00', '0,0'), '');
    expect(_aplicar(m, '0,01', '0,0'), '');
    expect(_aplicar(m, '0,00', '0,001'), '0,01');
  });

  test('recusa dígitos além do limite sem truncar o valor', () {
    expect(_aplicar(duas, '', '123456789012'), '');
    expect(
      _aplicar(duas, '999.999.999,99', '999.999.999,991'),
      '999.999.999,99',
    );
    expect(_aplicar(duas, '9.999.999,99', '9.999.999,991'), '99.999.999,91');
    expect(
      _aplicar(tres, '999.999.999,999', '999.999.999,9991'),
      '999.999.999,999',
    );
  });

  test('cursor sempre no fim', () {
    final r = duas.formatEditUpdate(_v(''), _v('123'));
    expect(r.selection.baseOffset, r.text.length);
  });

  group('capitalização', () {
    test('primeira letra, acentos e preservação', () {
      expect(capitalizarInicio('troca de óleo'), 'Troca de óleo');
      expect(capitalizarInicio('ótica do zé'), 'Ótica do zé');
      expect(capitalizarInicio('iPhone GPS'), 'IPhone GPS');
      expect(capitalizarInicio('ABS dianteiro'), 'ABS dianteiro');
      expect(capitalizarInicio('  oficina'), '  Oficina');
      expect(capitalizarInicio(''), '');
      expect(capitalizarInicio('   '), '   ');
      expect(capitalizarInicio('ßeta'), 'ßeta');
      expect(capitalizarInicio('😀 ok'), '😀 ok');
      expect(capitalizarInicio('1ª revisão'), '1ª revisão');
    });

    test('formatador mantém o cursor e não mexe no resto', () {
      final r = const CapitalizarInicio().formatEditUpdate(
        _v(''),
        const TextEditingValue(
          text: 'posto Shell',
          selection: TextSelection.collapsed(offset: 5),
        ),
      );
      expect(r.text, 'Posto Shell');
      expect(r.selection.baseOffset, 5);
    });
  });
}
