import 'package:flutter/material.dart';

import '../../../nucleo/identidade/conta_servico.dart';
import 'componentes_conta.dart';

class TelaConfirmarEmail extends StatelessWidget {
  const TelaConfirmarEmail({super.key, required this.servico});
  final ContaServico servico;
  @override
  Widget build(BuildContext context) => FormularioConta(
    titulo: 'Confirmar e-mail',
    descricao: 'Informe seu e-mail e o código recebido.',
    campos: const [CampoConta.email, CampoConta.token],
    botao: 'Confirmar e-mail',
    sucesso: 'E-mail confirmado. Você já pode tentar entrar.',
    enviar: (v) =>
        servico.confirmarEmail(v[CampoConta.email]!, v[CampoConta.token]!),
  );
}
