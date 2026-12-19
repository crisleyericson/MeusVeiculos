import 'package:flutter/material.dart';

import '../../../nucleo/identidade/conta_servico.dart';
import 'componentes_conta.dart';

class TelaRecuperarSenha extends StatelessWidget {
  const TelaRecuperarSenha({super.key, required this.servico});
  final ContaServico servico;
  @override
  Widget build(BuildContext context) => FormularioConta(
    titulo: 'Recuperar senha',
    descricao: 'Informe seu e-mail para receber instruções de recuperação.',
    campos: const [CampoConta.email],
    botao: 'Enviar instruções',
    sucesso: 'Se existir uma conta elegível, as instruções serão enviadas.',
    enviar: (v) => servico.recuperar(v[CampoConta.email]!),
    acaoExtra: TextButton(
      onPressed: () => Navigator.pushNamed(context, '/redefinir'),
      child: const Text('Já tenho um código'),
    ),
  );
}
