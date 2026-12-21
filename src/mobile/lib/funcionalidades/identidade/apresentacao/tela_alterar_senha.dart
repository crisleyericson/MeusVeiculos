import 'package:flutter/material.dart';

import '../../../nucleo/identidade/conta_servico.dart';
import 'componentes_conta.dart';

/// A composição deve fornecer somente a sessão autenticada corrente.
class TelaAlterarSenha extends StatelessWidget {
  const TelaAlterarSenha({
    super.key,
    required this.servico,
    required this.obterToken,
    this.aoConcluir,
  });
  final ContaServico servico;
  final Future<String?> Function() obterToken;
  final Future<void> Function()? aoConcluir;
  @override
  Widget build(BuildContext context) => FormularioConta(
    titulo: 'Alterar senha',
    descricao: 'Informe sua senha atual e escolha uma nova senha.',
    campos: const [CampoConta.senhaAtual, CampoConta.novaSenha],
    botao: 'Alterar senha',
    sucesso: 'Senha alterada. Entre novamente para continuar.',
    enviar: (v) async {
      final token = await obterToken();
      if (token == null || token.isEmpty) return ResultadoConta.naoAutorizado;
      final resultado = await servico.alterarSenha(
        v[CampoConta.senhaAtual]!,
        v[CampoConta.novaSenha]!,
        token,
      );
      if (resultado == ResultadoConta.sucesso) await aoConcluir?.call();
      return resultado;
    },
  );
}
