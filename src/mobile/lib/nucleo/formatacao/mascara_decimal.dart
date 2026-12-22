import 'dart:math';

import 'package:flutter/services.dart';

import 'numeros.dart';

/// Máscara numérica em tempo real (PT-BR): os dígitos entram pela direita e a
/// vírgula fica [casas] posições do fim (`1` → `0,01`; `10000` → `100,00`).
///
/// Atua só na digitação; texto atribuído por código passa intacto. Valor zero
/// deixa o campo vazio. Texto colado com separador decimal (`119,83`, `1,5`)
/// é lido como número e substitui o conteúdo; sem separador entram só os
/// dígitos. Dígitos além do limite (9 inteiros) são recusados.
class MascaraDecimal extends TextInputFormatter {
  const MascaraDecimal(this.casas, {this.zeroVisivel = false});

  final int casas;

  /// Digitar zero mostra `0,00` em vez de esvaziar o campo (valor aceito como
  /// zero, como o total de um serviço sem custo). Apagar ainda esvazia.
  final bool zeroVisivel;

  /// Parte inteira com no máximo 9 dígitos, como `lerDecimal`.
  static const _maxInteiros = 9;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue antigo,
    TextEditingValue novo,
  ) {
    final inserido = _inserido(antigo.text, novo.text);
    if (inserido.length > 1) {
      final valor = _lerColado(inserido);
      if (valor != null) return _montar(valor.toString(), zero: true);
    }
    final digitos = novo.text.replaceAll(RegExp(r'\D'), '');
    // Passou do limite: a entrada é recusada, nunca truncada em silêncio.
    if (digitos.replaceFirst(RegExp(r'^0+'), '').length >
        _maxInteiros + casas) {
      return antigo;
    }
    return _montar(
      digitos,
      zero: zeroVisivel && digitos.isNotEmpty && _digitou(antigo, novo),
    );
  }

  /// Entrou texto (digitado, colado ou substituindo a seleção), e não apenas
  /// saiu: apagar e substituir tudo por `0` têm o mesmo texto final.
  static bool _digitou(TextEditingValue antigo, TextEditingValue novo) {
    final selecionado = antigo.selection.isValid
        ? antigo.selection.end - antigo.selection.start
        : 0;
    return novo.text.length > antigo.text.length - selecionado;
  }

  /// Trecho novo de [depois], descontados o prefixo e o sufixo comuns.
  static String _inserido(String antes, String depois) {
    var inicio = 0;
    final limite = min(antes.length, depois.length);
    while (inicio < limite && antes[inicio] == depois[inicio]) {
      inicio++;
    }
    var fimAntes = antes.length;
    var fimDepois = depois.length;
    while (fimAntes > inicio &&
        fimDepois > inicio &&
        antes[fimAntes - 1] == depois[fimDepois - 1]) {
      fimAntes--;
      fimDepois--;
    }
    return depois.substring(inicio, fimDepois);
  }

  int? _lerColado(String texto) {
    final valor = texto.trim();
    final decimal =
        valor.contains(',') ||
        RegExp('^\\d+\\.\\d{1,$casas}\$').hasMatch(valor);
    return decimal ? lerDecimal(valor, casas) : null;
  }

  TextEditingValue _montar(String digitos, {required bool zero}) {
    final limpo = digitos.replaceFirst(RegExp(r'^0+'), '');
    final texto = limpo.isEmpty
        ? (zero && zeroVisivel ? formatarDecimal(0, casas) : '')
        : formatarDecimal(int.parse(limpo), casas);
    return TextEditingValue(
      text: texto,
      selection: TextSelection.collapsed(offset: texto.length),
    );
  }
}
