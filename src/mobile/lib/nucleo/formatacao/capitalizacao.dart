import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Coloca em maiúscula a primeira letra do texto (ignorando espaços iniciais),
/// sem tocar no restante: acentos, siglas e maiúsculas manuais ficam como
/// digitados. Só atua na digitação, nunca em valores já gravados.
class CapitalizarInicio extends TextInputFormatter {
  const CapitalizarInicio();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue antigo,
    TextEditingValue novo,
  ) => novo.copyWith(text: capitalizarInicio(novo.text));
}

/// Primeira letra em maiúscula; devolve o texto igual se a troca mudaria o
/// tamanho (`ß` → `SS`), para não deslocar o cursor.
String capitalizarInicio(String texto) {
  final inicio = texto.length - texto.trimLeft().length;
  if (inicio >= texto.length) return texto;
  final letra = String.fromCharCode(texto.runes.elementAt(inicio));
  final maiuscula = letra.toUpperCase();
  if (maiuscula == letra || maiuscula.length != letra.length) return texto;
  return texto.replaceRange(inicio, inicio + letra.length, maiuscula);
}

/// Campo de texto livre: capitalização de início de frase no teclado e
/// garantia da primeira letra maiúscula. Não use em e-mail, senha, URL, placa,
/// códigos ou busca.
class CampoTexto extends StatelessWidget {
  const CampoTexto({
    required this.controller,
    required this.rotulo,
    this.maxLinhas = 1,
    this.maxLength,
    this.aoMudar,
    this.validator,
    this.sufixo,
    super.key,
  });

  final TextEditingController controller;
  final String rotulo;
  final int maxLinhas;
  final int? maxLength;
  final ValueChanged<String>? aoMudar;
  final FormFieldValidator<String>? validator;
  final String? sufixo;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    textCapitalization: TextCapitalization.sentences,
    inputFormatters: const [CapitalizarInicio()],
    maxLines: maxLinhas,
    maxLength: maxLength,
    onChanged: aoMudar,
    validator: validator,
    decoration: InputDecoration(labelText: rotulo, suffixText: sufixo),
  );
}
