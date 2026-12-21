import 'package:flutter/material.dart';

import '../dominio/calculo_abastecimento.dart';

/// Campo numérico em PT-BR: aceita ponto ou vírgula decimal enquanto digita e
/// normaliza ao perder o foco (`27.664`, `11,995`, `119,83`). Prefixo e sufixo
/// ficam na decoração, então o texto continua só com o número.
class CampoNumero extends StatefulWidget {
  const CampoNumero({
    required this.controller,
    required this.rotulo,
    this.casas = 0,
    this.prefixo,
    this.sufixo,
    this.ajuda,
    this.estiloAjuda,
    this.readOnly = false,
    this.aoMudar,
    this.validator,
    super.key,
  });

  final TextEditingController controller;
  final String rotulo;

  /// Casas decimais; zero para inteiros (odômetro).
  final int casas;
  final String? prefixo;
  final String? sufixo;
  final String? ajuda;
  final TextStyle? estiloAjuda;
  final bool readOnly;
  final ValueChanged<String>? aoMudar;
  final FormFieldValidator<String>? validator;

  /// Texto normalizado, ou o próprio texto quando não é um número válido.
  static String normalizar(String texto, int casas) {
    if (texto.trim().isEmpty) return texto;
    final valor = casas == 0 ? lerInteiro(texto) : lerDecimal(texto, casas);
    return valor == null ? texto : formatarDecimal(valor, casas);
  }

  @override
  State<CampoNumero> createState() => _CampoNumeroState();
}

class _CampoNumeroState extends State<CampoNumero> {
  final _foco = FocusNode();

  @override
  void initState() {
    super.initState();
    _foco.addListener(() {
      if (_foco.hasFocus) return;
      final texto = widget.controller.text;
      final novo = CampoNumero.normalizar(texto, widget.casas);
      if (novo != texto) widget.controller.text = novo;
    });
  }

  @override
  void dispose() {
    _foco.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: widget.controller,
    focusNode: _foco,
    readOnly: widget.readOnly,
    keyboardType: TextInputType.numberWithOptions(decimal: widget.casas > 0),
    onChanged: widget.aoMudar,
    validator: widget.validator,
    decoration: InputDecoration(
      labelText: widget.rotulo,
      prefixText: widget.prefixo,
      suffixText: widget.sufixo,
      helperText: widget.ajuda,
      helperStyle: widget.estiloAjuda,
    ),
  );
}
