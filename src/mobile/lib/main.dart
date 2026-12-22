import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:http/http.dart' as http;

import 'area_autenticada.dart';
import 'area_local.dart';
import 'funcionalidades/lembretes/dados/notificacoes_lembretes.dart';
import 'funcionalidades/identidade/apresentacao/tela_acesso.dart';
import 'funcionalidades/identidade/apresentacao/tela_aceitar_convite.dart';
import 'funcionalidades/identidade/apresentacao/tela_boas_vindas.dart';
import 'funcionalidades/identidade/apresentacao/tela_confirmar_email.dart';
import 'funcionalidades/identidade/apresentacao/tela_recuperar_senha.dart';
import 'funcionalidades/identidade/apresentacao/tela_redefinir_senha.dart';
import 'funcionalidades/identidade/apresentacao/tela_sessao_expirada.dart';
import 'nucleo/armazenamento/banco_local.dart';
import 'nucleo/visual/tema.dart';
import 'nucleo/identidade/cliente_http_autenticado.dart';
import 'nucleo/identidade/configuracao_ambiente.dart';
import 'nucleo/identidade/conta_servico.dart';
import 'nucleo/identidade/identidade.dart';
import 'nucleo/identidade/perfil_servico.dart';
import 'nucleo/identidade/servico_sessao.dart';

void main({BancoLocal Function()? criarBanco}) {
  // Este ponto de entrada é sempre Production; sem os valores de build, falha
  // fechado. Development e Staging têm pontos de entrada e pacotes próprios.
  const ambiente = ConfiguracaoAmbiente.producao;
  runApp(
    MeusVeiculosApp(
      criarBanco: criarBanco,
      criarSessao: () => ServicoSessao(
        ambiente: ambiente,
        apiUrl: ambiente.permiteAutenticacao ? ambiente.apiUrl : null,
      ),
      criarContaServico: () => ContaServico(
        // Origem reservada e irresolúvel enquanto Production não for definida.
        api: ambiente.permiteAutenticacao
            ? ambiente.apiUrl
            : Uri.parse('https://production.invalid'),
      ),
    ),
  );
}

/// Permite observar, de fora do `dispose()` sincrono do widget, o resultado
/// (sucesso ou erro) do fechamento assincrono do banco local — sem tornar
/// `dispose()` assincrono e sem quebrar o ciclo de vida normal do widget.
abstract class FechamentoBancoObservavel {
  Future<void> get fechamentoBanco;
}

/// Raiz de composicao do aplicativo.
///
/// Abre a garagem local sem exigir conta; dados de uma conta só aparecem com
/// identidade OIDC validada.
class MeusVeiculosApp extends StatefulWidget {
  const MeusVeiculosApp({
    super.key,
    this.criarBanco,
    this.criarSessao,
    this.criarContaServico,
    this.criarClientePerfil,
    this.agendadorNotificacoes,
    this.provedorFusoHorario,
    this.coordenadorNotificacoes,
  });

  final BancoLocal Function()? criarBanco;
  final ServicoSessao Function()? criarSessao;
  final ContaServico Function()? criarContaServico;
  final http.Client Function()? criarClientePerfil;
  final AgendadorNotificacoes? agendadorNotificacoes;
  final ProvedorFusoHorario? provedorFusoHorario;
  final CoordenadorSessaoNotificacoes? coordenadorNotificacoes;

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
  final _navegador = GlobalKey<NavigatorState>();
  final _mensageiro = GlobalKey<ScaffoldMessengerState>();
  late final AppLifecycleListener _cicloDeVida;
  late final StreamSubscription<EstadoSessao> _mudancas;
  late final PerfilServico _perfil;
  late final AgendadorNotificacoes _agendadorNotificacoes;
  late final ProvedorFusoHorario _fusoHorario;
  late final CoordenadorSessaoNotificacoes _coordenadorNotificacoes;
  final _reconciliarNotificacoes = ValueNotifier<int>(0);
  Identidade? _identidade;

  @override
  void initState() {
    super.initState();
    _bancoLocal = (widget.criarBanco ?? BancoLocal.new)();
    _sessao = (widget.criarSessao ?? ServicoSessao.new)();
    _conta = (widget.criarContaServico ?? ContaServico.new)();
    _agendadorNotificacoes =
        widget.agendadorNotificacoes ?? AgendadorNotificacoesAndroid();
    _fusoHorario = widget.provedorFusoHorario ?? ProvedorFusoHorarioAndroid();
    _coordenadorNotificacoes =
        widget.coordenadorNotificacoes ?? CoordenadorSessaoNotificacoes();
    _fusoHorario.aoMudarFusoOuRelogio(() {
      if (mounted) _reconciliarNotificacoes.value++;
    });
    _perfil = PerfilServico(
      clienteHttp: ClienteHttpAutenticado(
        servicoSessao: _sessao,
        clienteInterno: widget.criarClientePerfil?.call(),
      ),
      baseUrl: _sessao.ambiente.apiUrl.toString(),
      subjectEsperado: () => _sessao.identidade?.subject,
    );
    _mudancas = _sessao.streamEstado.listen((_) => _aoMudarSessao());
    _cicloDeVida = AppLifecycleListener(
      onResume: () {
        if (_sessao.identidade != null) {
          unawaited(
            _sessao.obterAccessTokenValido().then((_) {}).catchError((_) {}),
          );
        }
        if (mounted) _reconciliarNotificacoes.value++;
      },
    );
    unawaited(_inicializar());
    // Garante um listener em producao (onde ninguem mais aguarda
    // [fechamentoBanco]) para que um erro de fechamento nao seja reportado
    // como excecao nao tratada pela zone.
    unawaited(_fechamentoBanco.future.catchError((_) {}));
  }

  @override
  void dispose() {
    _fusoHorario.aoMudarFusoOuRelogio(null);
    _reconciliarNotificacoes.dispose();
    _cicloDeVida.dispose();
    unawaited(_mudancas.cancel());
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
      if (mounted) {
        final identidadeInicial = _sessao.identidade;
        _coordenadorNotificacoes.ativarEscopo(
          escopoContaNotificacao(
            identidadeInicial?.issuer,
            identidadeInicial?.subject,
          ),
        );
        setState(() {
          _identidade = identidadeInicial;
          _inicializando = false;
        });
      }
    }
  }

  void _aoMudarSessao() {
    if (!mounted) return;
    // Nenhuma tela, diálogo ou notificação de uma conta sobrevive à troca de identidade.
    if (_identidade != _sessao.identidade) {
      final anterior = _identidade;
      final nova = _sessao.identidade;
      _identidade = nova;
      final escopoAnterior = escopoContaNotificacao(
        anterior?.issuer,
        anterior?.subject,
      );
      final escopoNovo = escopoContaNotificacao(nova?.issuer, nova?.subject);
      unawaited(
        _coordenadorNotificacoes.encerrarEscopo(
          _bancoLocal,
          _agendadorNotificacoes,
          escopoAnterior,
          proximoEscopo: escopoNovo,
        ),
      );
      _navegador.currentState?.popUntil((rota) => rota.isFirst);
    }
    setState(() {});
  }

  Future<void> _aposAlterarSenha() async {
    final anterior = _identidade;
    try {
      await _coordenadorNotificacoes.encerrarEscopo(
        _bancoLocal,
        _agendadorNotificacoes,
        escopoContaNotificacao(anterior?.issuer, anterior?.subject),
        proximoEscopo: '',
      );
    } catch (_) {}
    await _sessao.sair();
    _mensageiro.currentState?.showSnackBar(
      const SnackBar(
        content: Text('Senha alterada. Entre novamente para continuar.'),
      ),
    );
  }

  Widget _inicio() {
    if (_inicializando) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final expirada = _sessao.estado == EstadoSessao.expirado;
    final identidade = _sessao.identidade;
    if (identidade != null && !expirada) {
      return AreaAutenticada(
        key: ValueKey(identidade),
        identidade: identidade,
        banco: _bancoLocal,
        sessao: _sessao,
        conta: _conta,
        perfil: _perfil,
        aoAlterarSenhaConcluida: _aposAlterarSenha,
        agendadorNotificacoes: _agendadorNotificacoes,
        fusoHorario: _fusoHorario,
        coordenadorNotificacoes: _coordenadorNotificacoes,
        gatilhoReconciliacao: _reconciliarNotificacoes,
      );
    }
    return Builder(
      builder: (context) => AreaLocal(
        banco: _bancoLocal,
        sessaoExpirada: expirada,
        agendadorNotificacoes: _agendadorNotificacoes,
        fusoHorario: _fusoHorario,
        coordenadorNotificacoes: _coordenadorNotificacoes,
        gatilhoReconciliacao: _reconciliarNotificacoes,
        aoAbrirConta: _sessao.ambiente.permiteAutenticacao
            ? () => Navigator.pushNamed(context, '/conta')
            : null,
      ),
    );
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
        '/conta': (_) =>
            TelaBoasVindas(falhaRestauracao: _falha, sessao: _sessao),
        '/acesso': (_) => TelaAcesso(sessao: _sessao),
        '/recuperar': (_) => TelaRecuperarSenha(servico: _conta),
        '/redefinir': (_) => TelaRedefinirSenha(servico: _conta),
        '/convite': (_) => TelaAceitarConvite(servico: _conta),
        '/confirmar': (_) => TelaConfirmarEmail(servico: _conta),
        '/sessao-expirada': (_) => const TelaSessaoExpirada(),
      },
      navigatorKey: _navegador,
      scaffoldMessengerKey: _mensageiro,
      home: _inicio(),
    );
  }
}
