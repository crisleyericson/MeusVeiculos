import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'funcionalidades/veiculos/apresentacao/estado_garagem.dart';
import 'funcionalidades/veiculos/apresentacao/garagem_page.dart';
import 'funcionalidades/veiculos/dados/veiculo_repositorio_local.dart';
import 'nucleo/armazenamento/banco_local.dart';

void main({BancoLocal Function()? criarBanco}) {
  runApp(MeusVeiculosApp(criarBanco: criarBanco));
}

/// Permite observar, de fora do `dispose()` sincrono do widget, o resultado
/// (sucesso ou erro) do fechamento assincrono do banco local — sem tornar
/// `dispose()` assincrono e sem quebrar o ciclo de vida normal do widget.
abstract class FechamentoBancoObservavel {
  Future<void> get fechamentoBanco;
}

/// Raiz de composicao do aplicativo.
///
/// Abre o banco local e apresenta diretamente a Garagem, sem autenticacao,
/// sem chamadas de rede, sem sincronizacao e sem dados de exemplo (D-04).
class MeusVeiculosApp extends StatefulWidget {
  const MeusVeiculosApp({super.key, this.criarBanco});

  final BancoLocal Function()? criarBanco;

  @override
  State<MeusVeiculosApp> createState() => _MeusVeiculosAppState();
}

class _MeusVeiculosAppState extends State<MeusVeiculosApp>
    implements FechamentoBancoObservavel {
  late final BancoLocal _bancoLocal;
  late final ControladorGaragem _controlador;
  final _fechamentoBanco = Completer<void>();

  @override
  void initState() {
    super.initState();
    _bancoLocal = (widget.criarBanco ?? BancoLocal.new)();
    _controlador = ControladorGaragem(VeiculoRepositorioLocal(_bancoLocal));
    // Garante um listener em producao (onde ninguem mais aguarda
    // [fechamentoBanco]) para que um erro de fechamento nao seja reportado
    // como excecao nao tratada pela zone.
    unawaited(_fechamentoBanco.future.catchError((_) {}));
  }

  @override
  void dispose() {
    _controlador.dispose();
    unawaited(_fecharBanco());
    super.dispose();
  }

  Future<void> _fecharBanco() async {
    try {
      await _bancoLocal.close();
      _fechamentoBanco.complete();
    } catch (erro, pilha) {
      // Falha ao fechar nao deve expor caminho/SQL/dado pessoal (T-01-03):
      // a mensagem registrada e sempre generica; o erro real fica disponivel
      // apenas por [fechamentoBanco], para quem explicitamente aguardar.
      debugPrint('Nao foi possivel fechar o banco de dados local.');
      _fechamentoBanco.completeError(erro, pilha);
    }
  }

  /// Completa quando o fechamento assincrono do banco local termina, com
  /// sucesso ou com erro (ver [_fecharBanco]).
  @override
  Future<void> get fechamentoBanco => _fechamentoBanco.future;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Meus Veículos',
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: GaragemPage(controlador: _controlador, repositorio: VeiculoRepositorioLocal(_bancoLocal)),
    );
  }
}
