import 'package:flutter/material.dart';

import '../../../nucleo/identidade/conta_servico.dart';
import 'componentes_conta.dart';

class TelaRedefinirSenha extends StatelessWidget {
  const TelaRedefinirSenha({super.key, required this.servico});
  final ContaServico servico;
  @override
  Widget build(BuildContext context) => FormularioConta(
    titulo: 'Redefinir senha',
    descricao: 'Informe seu e-mail, o código recebido e a nova senha.',
    campos: const [CampoConta.email, CampoConta.token, CampoConta.senha],
    botao: 'Redefinir senha',
    sucesso: 'Senha redefinida. Você já pode tentar entrar.',
    enviar: (v) => servico.redefinir(
      v[CampoConta.email]!,
      v[CampoConta.token]!,
      v[CampoConta.senha]!,
    ),
  );
}
