import 'package:flutter/material.dart';

import '../../../nucleo/identidade/conta_servico.dart';
import 'componentes_conta.dart';

class TelaAceitarConvite extends StatelessWidget {
  const TelaAceitarConvite({super.key, required this.servico});
  final ContaServico servico;
  @override
  Widget build(BuildContext context) => FormularioConta(
    titulo: 'Aceitar convite',
    descricao: 'Use o e-mail e o código do convite para criar sua senha.',
    campos: const [CampoConta.email, CampoConta.token, CampoConta.senha],
    botao: 'Aceitar convite',
    sucesso: 'Convite aceito. Confira seu e-mail para confirmar a conta.',
    enviar: (v) => servico.aceitarConvite(
      v[CampoConta.email]!,
      v[CampoConta.token]!,
      v[CampoConta.senha]!,
    ),
  );
}
