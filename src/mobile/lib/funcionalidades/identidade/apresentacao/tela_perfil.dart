import 'package:flutter/material.dart';

import '../../../nucleo/identidade/perfil_servico.dart';
import 'componentes_conta.dart';

/// Exibida apenas por uma composição que já validou a identidade da sessão.
class TelaPerfil extends StatefulWidget {
  const TelaPerfil({
    super.key,
    required this.servico,
    required this.aoAlterarSenha,
    required this.aoSair,
  });
  final PerfilServico servico;
  final VoidCallback aoAlterarSenha;
  final Future<void> Function() aoSair;
  @override
  State<TelaPerfil> createState() => _TelaPerfilState();
}

class _TelaPerfilState extends State<TelaPerfil> {
  late Future<PerfilDto?> _perfil;
  bool _saindo = false;
  @override
  void initState() {
    super.initState();
    _perfil = widget.servico.buscarPerfil();
  }

  Future<void> _sair() async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sair da conta?'),
        content: const Text(
          'Seus dados locais permanecerão neste dispositivo.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sair'),
          ),
        ],
      ),
    );
    if (confirmado != true || !mounted) return;
    setState(() => _saindo = true);
    try {
      await widget.aoSair();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível concluir a saída.')),
        );
      }
    } finally {
      if (mounted) setState(() => _saindo = false);
    }
  }

  @override
  Widget build(BuildContext context) => PaginaConta(
    titulo: 'Meu perfil',
    filho: FutureBuilder<PerfilDto?>(
      future: _perfil,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        final perfil = snapshot.data;
        if (perfil == null || snapshot.hasError) {
          return Column(
            children: [
              const Text('Não foi possível carregar o perfil.'),
              TextButton(
                onPressed: () =>
                    setState(() => _perfil = widget.servico.buscarPerfil()),
                child: const Text('Tentar novamente'),
              ),
              TextButton(
                onPressed: _saindo ? null : _sair,
                child: Text(_saindo ? 'Saindo...' : 'Sair da conta'),
              ),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.account_circle_outlined, size: 72),
            const SizedBox(height: 24),
            Text(perfil.email, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              perfil.emailConfirmado
                  ? 'E-mail confirmado'
                  : 'E-mail não confirmado',
            ),
            const SizedBox(height: 8),
            SelectableText('Identificador: ${perfil.id}'),
            const SizedBox(height: 24),
            OutlinedButton(
              onPressed: _saindo ? null : widget.aoAlterarSenha,
              child: const Text('Alterar senha'),
            ),
            TextButton(
              onPressed: _saindo ? null : _sair,
              child: Text(_saindo ? 'Saindo...' : 'Sair da conta'),
            ),
          ],
        );
      },
    ),
  );
}
