import 'package:flutter/material.dart';

import '../../../nucleo/identidade/servico_sessao.dart';
import 'componentes_conta.dart';

class TelaAcesso extends StatefulWidget {
  const TelaAcesso({super.key, required this.sessao});
  final ServicoSessao sessao;
  @override
  State<TelaAcesso> createState() => _TelaAcessoState();
}

class _TelaAcessoState extends State<TelaAcesso> {
  bool _ocupado = false;
  String? _mensagem;

  Future<void> _entrar() async {
    setState(() {
      _ocupado = true;
      _mensagem = null;
    });
    try {
      final entrou = await widget.sessao.entrar();
      if (!mounted || (entrou && widget.sessao.identidade != null)) return;
      setState(
        () => _mensagem = entrou
            ? 'Não foi possível validar a identidade da sessão neste dispositivo.'
            : 'A autenticação está temporariamente indisponível ou foi cancelada. Tente novamente mais tarde.',
      );
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _mensagem =
            'Não foi possível iniciar a autenticação. Tente novamente.',
      );
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) => PaginaConta(
    titulo: 'Acessar conta',
    filho: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(
          Icons.lock_outline,
          size: 64,
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(height: 24),
        Text(
          'Entre com segurança',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 8),
        const Text(
          'Você será direcionado ao navegador para acessar sua conta.',
        ),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: _ocupado ? null : _entrar,
          icon: _ocupado
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.open_in_browser),
          label: const Text('Continuar no navegador'),
        ),
        if (_mensagem != null)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Semantics(liveRegion: true, child: Text(_mensagem!)),
          ),
        const SizedBox(height: 16),
        TextButton(
          onPressed: () => Navigator.pushNamed(context, '/recuperar'),
          child: const Text('Esqueci minha senha'),
        ),
        TextButton(
          onPressed: () => Navigator.pushNamed(context, '/redefinir'),
          child: const Text('Já tenho um código de recuperação'),
        ),
        TextButton(
          onPressed: () => Navigator.pushNamed(context, '/convite'),
          child: const Text('Aceitar convite'),
        ),
        TextButton(
          onPressed: () => Navigator.pushNamed(context, '/confirmar'),
          child: const Text('Confirmar e-mail'),
        ),
      ],
    ),
  );
}
