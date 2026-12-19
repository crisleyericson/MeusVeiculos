import 'package:flutter/material.dart';

import 'componentes_conta.dart';

class TelaSessaoExpirada extends StatelessWidget {
  const TelaSessaoExpirada({super.key});
  @override
  Widget build(BuildContext context) => PaginaConta(
    titulo: 'Sessão expirada',
    filho: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(Icons.lock_clock, size: 64),
        const SizedBox(height: 24),
        const Text(
          'Entre novamente para continuar. Seus dados locais permanecem preservados.',
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: () => Navigator.pushNamedAndRemoveUntil(
            context,
            '/acesso',
            (route) => route.isFirst,
          ),
          child: const Text('Acessar conta'),
        ),
      ],
    ),
  );
}
