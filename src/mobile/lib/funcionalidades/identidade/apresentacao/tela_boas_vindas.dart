import 'package:flutter/material.dart';

import '../../../nucleo/identidade/servico_sessao.dart';
import '../../../nucleo/visual/tema.dart';

class TelaBoasVindas extends StatefulWidget {
  const TelaBoasVindas({super.key, this.falhaRestauracao = false, this.sessao});
  final bool falhaRestauracao;
  final ServicoSessao? sessao;
  @override
  State<TelaBoasVindas> createState() => _TelaBoasVindasState();
}

class _TelaBoasVindasState extends State<TelaBoasVindas> {
  bool ocupado = false;
  Future<void> entrar() async {
    setState(() => ocupado = true);
    var entrou = false;
    try {
      entrou = await widget.sessao?.entrar() ?? false;
    } catch (_) {
      entrou = false;
    }
    if (!mounted) return;
    setState(() => ocupado = false);
    if (entrou && widget.sessao?.identidade != null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          entrou
              ? 'Não foi possível validar a identidade neste dispositivo.'
              : widget.sessao?.ultimoCancelamento == true
              ? 'Entrada cancelada.'
              : 'Autenticação indisponível. Tente novamente.',
        ),
      ),
    );
  }

  void ajuda() => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const ListTile(
            title: Text(
              'Como podemos ajudar?',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),
          for (final item in <(String, String, IconData)>[
            ('Esqueci minha senha', '/recuperar', Icons.lock_reset),
            (
              'Já tenho um código de recuperação',
              '/redefinir',
              Icons.key_outlined,
            ),
            (
              'Confirmar meu e-mail',
              '/confirmar',
              Icons.mark_email_read_outlined,
            ),
          ])
            ListTile(
              leading: Icon(item.$3, color: Visual.azulClaro),
              title: Text(item.$1),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, item.$2);
              },
            ),
        ],
      ),
    ),
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                      child: Row(
                        children: [
                          // O acesso à conta é opcional: sempre há volta.
                          if (Navigator.canPop(context)) const BackButton(),
                          const Text(
                            'MV',
                            style: TextStyle(
                              color: Visual.azul,
                              fontSize: 32,
                              fontWeight: FontWeight.w900,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              'Meus Veículos',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      height: (constraints.maxHeight * .38).clamp(220.0, 400.0),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.asset(
                            'assets/images/garagem.png',
                            fit: BoxFit.cover,
                          ),
                          const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Visual.fundo,
                                  Colors.transparent,
                                  Visual.fundo,
                                ],
                                stops: [0, .12, 1],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Visual.margem,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Sua garagem,\nno seu ritmo.',
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  height: 1.08,
                                ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Carros e motos em um só lugar.',
                            style: TextStyle(fontSize: 18),
                          ),
                          const SizedBox(height: 28),
                          FilledButton(
                            onPressed: ocupado ? null : entrar,
                            child: ocupado
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      Center(child: Text('Entrar')),
                                      Align(
                                        alignment: Alignment.centerRight,
                                        child: Icon(Icons.north_east),
                                      ),
                                    ],
                                  ),
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton(
                            onPressed: () =>
                                Navigator.pushNamed(context, '/convite'),
                            child: const Text('Aceitar convite'),
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: ajuda,
                            child: const Text(
                              'Precisa de ajuda?',
                              style: TextStyle(color: Visual.azulClaro),
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
