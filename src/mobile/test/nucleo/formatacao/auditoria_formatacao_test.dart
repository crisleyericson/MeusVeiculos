import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/nucleo/formatacao/capitalizacao.dart';
import 'package:meus_veiculos/nucleo/formatacao/mascara_decimal.dart';

TextEditingValue _v(String t, [int? cursor]) => TextEditingValue(
  text: t,
  selection: TextSelection.collapsed(offset: cursor ?? t.length),
);

void main() {
  const duas = MascaraDecimal(2);
  const tres = MascaraDecimal(3);

  test('capitalização: colado, siglas, acentos e manual preservados', () {
    String c(String t) =>
        const CapitalizarInicio().formatEditUpdate(_v(''), _v(t)).text;
    expect(c('troca de óleo'), 'Troca de óleo');
    expect(c('  água do radiador'), '  Água do radiador');
    expect(c('abs e ESP'), 'Abs e ESP');
    expect(c('iPhone'), 'IPhone'); // só a primeira letra; o resto intacto
    expect(c('SUV'), 'SUV');
    expect(c('5w30 sintético'), '5w30 sintético');
    expect(c(''), '');
    expect(c('   '), '   ');
  });

  test('capitalização não desloca o cursor', () {
    final r = const CapitalizarInicio().formatEditUpdate(_v(''), _v('abc', 2));
    expect(r.text, 'Abc');
    expect(r.selection.baseOffset, 2);
  });

  test('máscara: apagar no meio, substituir seleção e zeros', () {
    // apagar um dígito do meio reformata a partir dos dígitos restantes
    expect(
      duas.formatEditUpdate(_v('1.234,56'), _v('1.24,56', 3)).text,
      '124,56',
    );
    // selecionar tudo e digitar um dígito
    final sel = const TextEditingValue(
      text: '1.234,56',
      selection: TextSelection(baseOffset: 0, extentOffset: 8),
    );
    expect(duas.formatEditUpdate(sel, _v('7')).text, '0,07');
    // apagar tudo
    expect(duas.formatEditUpdate(_v('0,01'), _v('')).text, '');
    // três casas preservam milésimos
    expect(tres.formatEditUpdate(_v('11,99'), _v('11,995')).text, '11,995');
  });

  test('máscara: colar formatado e não formatado', () {
    String p(MascaraDecimal m, String t) =>
        m.formatEditUpdate(_v(''), _v(t)).text;
    expect(p(duas, '1.234,56'), '1.234,56');
    expect(p(duas, 'R\$ 119,83'), '119,83');
    expect(p(duas, '11983'), '119,83');
    expect(p(tres, '5,899'), '5,899');
    expect(p(duas, 'abc'), '');
  });

  test('capitalização só nos formulários permitidos', () {
    final proibidos = [Directory('lib/funcionalidades/identidade')];
    for (final d in proibidos) {
      for (final f in d.listSync(recursive: true).whereType<File>()) {
        final src = f.readAsStringSync();
        expect(src.contains('CapitalizarInicio'), isFalse, reason: f.path);
        expect(src.contains('CampoTexto('), isFalse, reason: f.path);
      }
    }
    for (final f in [
      'lib/funcionalidades/inicio/apresentacao/inicio_page.dart',
    ]) {
      expect(File(f).readAsStringSync().contains('CapitalizarInicio'), isFalse);
    }
  });
}
