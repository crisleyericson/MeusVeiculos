import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'funcionalidades/veiculos/apresentacao/estado_garagem.dart';
import 'funcionalidades/veiculos/apresentacao/garagem_page.dart';
import 'funcionalidades/veiculos/dados/veiculo_repositorio_local.dart';
import 'nucleo/armazenamento/banco_local.dart';

void main() {
  runApp(const MeusVeiculosApp());
}

/// Raiz de composicao do aplicativo.
///
/// Abre o banco local e apresenta diretamente a Garagem, sem autenticacao,
/// sem chamadas de rede, sem sincronizacao e sem dados de exemplo (D-04).
class MeusVeiculosApp extends StatefulWidget {
  const MeusVeiculosApp({super.key});

  @override
  State<MeusVeiculosApp> createState() => _MeusVeiculosAppState();
}

class _MeusVeiculosAppState extends State<MeusVeiculosApp> {
  late final BancoLocal _bancoLocal;
  late final ControladorGaragem _controlador;

  @override
  void initState() {
    super.initState();
    _bancoLocal = BancoLocal();
    _controlador = ControladorGaragem(VeiculoRepositorioLocal(_bancoLocal));
  }

  @override
  void dispose() {
    _controlador.dispose();
    // Falha ao fechar nao deve expor caminho/SQL (T-01-03).
    _bancoLocal.close().catchError(
          (_) => debugPrint('Nao foi possivel fechar o banco de dados local.'),
        );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Meus Veículos',
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: GaragemPage(controlador: _controlador),
    );
  }
}
