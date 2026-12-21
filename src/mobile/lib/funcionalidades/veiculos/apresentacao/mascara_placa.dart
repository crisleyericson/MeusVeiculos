import 'package:flutter/services.dart';

/// Máscara `AAA-0000` ou `AAA-0A00`: cada posição só aceita o caractere válido.
/// O banco continua guardando sem formatação.
class MascaraPlaca extends TextInputFormatter {
  const MascaraPlaca();

  static const _posicoes = [
    '[A-Z]',
    '[A-Z]',
    '[A-Z]',
    '[0-9]',
    '[A-Z0-9]',
    '[0-9]',
    '[0-9]',
  ];

  static String _limpar(String texto) =>
      texto.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');

  static bool _valida(String limpa) =>
      limpa.length <= _posicoes.length &&
      Iterable<int>.generate(limpa.length)
          .every((i) => RegExp(_posicoes[i]).hasMatch(limpa[i]));

  static String _formatar(String limpa) => limpa.length <= 3
      ? limpa
      : '${limpa.substring(0, 3)}-${limpa.substring(3)}';

  /// Texto inicial do campo a partir do valor armazenado.
  static String exibir(String armazenada) {
    final limpa = _limpar(armazenada);
    return _valida(limpa) ? _formatar(limpa) : armazenada;
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final limpa = _limpar(newValue.text);
    final apagando = newValue.text.length < oldValue.text.length;
    if (!_valida(limpa)) {
      // Apagar no meio desloca os caracteres: deixa a pessoa corrigir sem
      // perder o restante. Digitar ou colar algo fora de posição não entra.
      return apagando
          ? newValue.copyWith(text: newValue.text.toUpperCase())
          : oldValue;
    }
    final texto = _formatar(limpa);
    final cursor = newValue.selection.end;
    var posicao = texto.length;
    if (cursor >= 0 && cursor < newValue.text.length) {
      final antes = _limpar(newValue.text.substring(0, cursor)).length;
      posicao = antes > 3 ? antes + 1 : antes;
    }
    return TextEditingValue(
      text: texto,
      selection: TextSelection.collapsed(offset: posicao),
    );
  }
}
