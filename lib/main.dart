import 'package:flutter/material.dart';

import 'nucleo/armazenamento/banco_local.dart';

void main() {
  runApp(const MeusVeiculosApp());
}

/// Raiz de composicao do aplicativo.
///
/// Compoe a abertura do banco local no bootstrap, sem autenticacao, sem
/// chamadas de rede, sem sincronizacao e sem dados de exemplo (ver Task 1
/// do plano 01-01). A experiencia de carregamento/estado vazio (D-03/D-04)
/// pertence a outro plano desta mesma fase.
class MeusVeiculosApp extends StatefulWidget {
  const MeusVeiculosApp({super.key});

  @override
  State<MeusVeiculosApp> createState() => _MeusVeiculosAppState();
}

class _MeusVeiculosAppState extends State<MeusVeiculosApp> {
  late final BancoLocal _bancoLocal;

  @override
  void initState() {
    super.initState();
    _bancoLocal = BancoLocal();
    _confirmarAberturaDoBanco();
  }

  /// Confirma que o banco local abre normalmente, sem nunca expor o
  /// caminho do arquivo, dados pessoais ou SQL em logs/mensagens.
  Future<void> _confirmarAberturaDoBanco() async {
    try {
      await _bancoLocal.customStatement('SELECT 1');
    } catch (_) {
      debugPrint('Nao foi possivel abrir o banco de dados local.');
    }
  }

  @override
  void dispose() {
    _bancoLocal.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Meus Veiculos',
      home: const Scaffold(
        body: Center(child: Text('Meus Veiculos')),
      ),
    );
  }
}
