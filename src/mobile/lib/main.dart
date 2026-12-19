import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'funcionalidades/identidade/apresentacao/tela_acesso.dart';
import 'funcionalidades/identidade/apresentacao/tela_aceitar_convite.dart';
import 'funcionalidades/identidade/apresentacao/tela_boas_vindas.dart';
import 'funcionalidades/identidade/apresentacao/tela_confirmar_email.dart';
import 'funcionalidades/identidade/apresentacao/tela_recuperar_senha.dart';
import 'funcionalidades/identidade/apresentacao/tela_redefinir_senha.dart';
import 'funcionalidades/identidade/apresentacao/tela_sessao_expirada.dart';
import 'nucleo/armazenamento/banco_local.dart';
import 'nucleo/visual/tema.dart';
import 'nucleo/identidade/conta_servico.dart';
import 'nucleo/identidade/servico_sessao.dart';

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
/// Mantém a garagem fechada até existir uma identidade OIDC validada.
class MeusVeiculosApp extends StatefulWidget {
  const MeusVeiculosApp({
    super.key,
    this.criarBanco,
    this.criarSessao,
    this.criarContaServico,
  });

  final BancoLocal Function()? criarBanco;
  final ServicoSessao Function()? criarSessao;
  final ContaServico Function()? criarContaServico;

  @override
  State<MeusVeiculosApp> createState() => _MeusVeiculosAppState();
}

class _MeusVeiculosAppState extends State<MeusVeiculosApp>
    implements FechamentoBancoObservavel {
  late final BancoLocal _bancoLocal;
  late final ServicoSessao _sessao;
  late final ContaServico _conta;
  bool _inicializando = true;
  bool _falha = false;
  final _fechamentoBanco = Completer<void>();

  @override
  void initState() {
    super.initState();
    _bancoLocal = (widget.criarBanco ?? BancoLocal.new)();
    _sessao = (widget.criarSessao ?? ServicoSessao.new)();
    _conta = (widget.criarContaServico ?? ContaServico.new)();
    unawaited(_inicializar());
    // Garante um listener em producao (onde ninguem mais aguarda
    // [fechamentoBanco]) para que um erro de fechamento nao seja reportado
    // como excecao nao tratada pela zone.
    unawaited(_fechamentoBanco.future.catchError((_) {}));
  }

  @override
  void dispose() {
    _conta.dispose();
    unawaited(_fecharBanco());
    super.dispose();
  }

  Future<void> _inicializar() async {
    try {
      await _sessao.inicializar();
    } catch (_) {
      _falha = true;
    } finally {
      if (mounted) setState(() => _inicializando = false);
    }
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
      debugShowCheckedModeBanner: false,
      theme: Visual.tema,
      routes: {
        '/acesso': (_) => TelaAcesso(sessao: _sessao),
        '/recuperar': (_) => TelaRecuperarSenha(servico: _conta),
        '/redefinir': (_) => TelaRedefinirSenha(servico: _conta),
        '/convite': (_) => TelaAceitarConvite(servico: _conta),
        '/confirmar': (_) => TelaConfirmarEmail(servico: _conta),
        '/sessao-expirada': (_) => const TelaSessaoExpirada(),
      },
      home: _inicializando
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : _sessao.estado == EstadoSessao.expirado
          ? const TelaSessaoExpirada()
          : TelaBoasVindas(falhaRestauracao: _falha, sessao: _sessao),
    );
  }
}
