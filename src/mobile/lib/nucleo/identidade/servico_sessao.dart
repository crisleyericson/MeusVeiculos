import 'dart:async';
import 'dart:convert';

import 'package:flutter_appauth/flutter_appauth.dart';
import 'package:http/http.dart' as http;

import 'configuracao_ambiente.dart';
import 'armazenamento_tokens.dart';
import 'identidade.dart';

enum EstadoSessao { anonimo, autenticando, autenticado, offline, expirado }

enum ResultadoLogout { revogado, naoConfirmado }

/// Serviço central de sessão e autenticação OIDC (Authorization Code + PKCE S256).
class ServicoSessao {
  ServicoSessao({
    ConfiguracaoAmbiente? ambiente,
    FlutterAppAuth? appAuth,
    ArmazenamentoTokens? armazenamento,
    this.apiUrl,
    http.Client? clienteHttp,
    this.aoEncerrarSessao,
  }) : _ambiente = ambiente ?? ConfiguracaoAmbiente.desenvolvimento,
       _appAuth = appAuth ?? const FlutterAppAuth(),
       _armazenamento = armazenamento ?? const ArmazenamentoTokens(),
       _clienteHttp = clienteHttp ?? http.Client();

  final ConfiguracaoAmbiente _ambiente;
  final FlutterAppAuth _appAuth;
  final ArmazenamentoTokens _armazenamento;
  final Uri? apiUrl;
  final http.Client _clienteHttp;
  final Future<void> Function(Identidade? anterior)? aoEncerrarSessao;

  ConfiguracaoAmbiente get ambiente => _ambiente;

  /// Somente preenchida por um ID token validado neste ambiente.
  Identidade? _identidade;
  Identidade? get identidade => _identidade;

  Future<bool> vinculoAdiado(Identidade i) =>
      _armazenamento.vinculoAdiado(i.issuer, i.subject);
  Future<void> adiarVinculo(Identidade i) =>
      _armazenamento.adiarVinculo(i.issuer, i.subject);

  EstadoSessao _estado = EstadoSessao.anonimo;
  EstadoSessao get estado => _estado;
  bool ultimoCancelamento = false;

  final _controladorEstado = StreamController<EstadoSessao>.broadcast();
  Stream<EstadoSessao> get streamEstado => _controladorEstado.stream;

  Completer<bool>? _completerRefresh;
  int _geracao = 0;
  Future<void> _gravacao = Future.value();

  Future<void> _serializar(Future<void> Function() acao) {
    final proxima = _gravacao.then((_) => acao());
    _gravacao = proxima.catchError((Object _) {});
    return proxima;
  }

  void _atualizarEstado(EstadoSessao novoEstado) {
    _estado = novoEstado;
    _controladorEstado.add(novoEstado);
  }

  /// Inicializa verificando tokens salvos localmente (suporte offline).
  Future<void> inicializar() async {
    final geracao = _geracao;
    final token = await _armazenamento.lerAccessToken();
    final refreshToken = await _armazenamento.lerRefreshToken();
    final expiracao = await _armazenamento.lerExpiracao();
    final dono = await _armazenamento.lerIdentidade();
    if (geracao != _geracao) return;
    if (dono != null && dono.$1 != _ambiente.issuer) {
      await _serializar(_armazenamento.limpar);
      _atualizarEstado(EstadoSessao.anonimo);
      return;
    }

    if (token != null &&
        refreshToken != null &&
        refreshToken.isNotEmpty &&
        expiracao != null) {
      _identidade = dono == null ? null : Identidade(dono.$1, dono.$2);
      if (expiracao.isExpired && _identidade != null) {
        // A abertura não depende de rede: libera os dados locais da conta e
        // renova em segundo plano.
        _atualizarEstado(EstadoSessao.offline);
        unawaited(tentarRenovarToken().catchError((Object _) => false));
      } else if (expiracao.isExpired) {
        // Tenta renovar se houver internet; se offline, entra em modo offline com sessão preservada
        final renovado = await tentarRenovarToken();
        if (!renovado &&
            geracao == _geracao &&
            _estado != EstadoSessao.expirado) {
          _atualizarEstado(EstadoSessao.offline);
        }
      } else {
        _atualizarEstado(EstadoSessao.autenticado);
      }
    } else {
      _atualizarEstado(EstadoSessao.anonimo);
    }
  }

  /// Executa login por navegador externo com Authorization Code + PKCE S256.
  Future<bool> entrar() async {
    ultimoCancelamento = false;
    if (!_ambiente.permiteAutenticacao) return false;
    final geracao = _geracao;
    _atualizarEstado(EstadoSessao.autenticando);
    try {
      final resultado = await _appAuth.authorizeAndExchangeCode(
        AuthorizationTokenRequest(
          _ambiente.clientId,
          _ambiente.redirectUrl,
          issuer: _ambiente.issuer,
          scopes: _ambiente.scopes,
        ),
      );

      final identidade = Identidade.doIdToken(resultado.idToken, _ambiente);
      if (resultado.accessToken != null && identidade != null) {
        final expiracao = resultado.accessTokenExpirationDateTime != null
            ? DateTimeOffset(
                resultado.accessTokenExpirationDateTime!.toUtc(),
                Duration.zero,
              )
            : null;

        await _serializar(() async {
          if (geracao != _geracao) return;
          await _armazenamento.salvar(
            accessToken: resultado.accessToken!,
            refreshToken: resultado.refreshToken,
            idToken: resultado.idToken,
            expiracao: expiracao,
            email: null,
            issuer: identidade.issuer,
            subject: identidade.subject,
          );
        });
        if (geracao != _geracao) return false;
        _identidade = identidade;
        _atualizarEstado(EstadoSessao.autenticado);
        return true;
      }
      _atualizarEstado(EstadoSessao.anonimo);
      return false;
    } on FlutterAppAuthUserCancelledException {
      ultimoCancelamento = true;
      _atualizarEstado(EstadoSessao.anonimo);
      return false;
    } catch (_) {
      _atualizarEstado(EstadoSessao.anonimo);
      return false;
    }
  }

  /// Renova o token de acesso de forma serializada (controle de concorrência).
  Future<bool> tentarRenovarToken() async {
    if (_completerRefresh != null) {
      return _completerRefresh!.future;
    }

    _completerRefresh = Completer<bool>();
    final geracao = _geracao;
    try {
      final refreshToken = await _armazenamento.lerRefreshToken();
      if (refreshToken == null) {
        _completerRefresh!.complete(false);
        _completerRefresh = null;
        return false;
      }

      final resultado = await _appAuth.token(
        TokenRequest(
          _ambiente.clientId,
          _ambiente.redirectUrl,
          issuer: _ambiente.issuer,
          refreshToken: refreshToken,
          scopes: _ambiente.scopes,
        ),
      );

      if (geracao != _geracao) {
        _completerRefresh!.complete(false);
        _completerRefresh = null;
        return false;
      }

      if (resultado.accessToken != null) {
        final expiracao = resultado.accessTokenExpirationDateTime != null
            ? DateTimeOffset(
                resultado.accessTokenExpirationDateTime!.toUtc(),
                Duration.zero,
              )
            : null;

        final dono = await _armazenamento.lerIdentidade();
        final recebida = Identidade.doIdToken(resultado.idToken, _ambiente);
        if (dono != null &&
            recebida != null &&
            recebida != Identidade(dono.$1, dono.$2)) {
          await _expirar();
          _completerRefresh!.complete(false);
          _completerRefresh = null;
          return false;
        }

        await _serializar(() async {
          if (geracao != _geracao) return;
          await _armazenamento.salvar(
            accessToken: resultado.accessToken!,
            refreshToken: resultado.refreshToken ?? refreshToken,
            idToken: resultado.idToken,
            expiracao: expiracao,
            email: null,
            issuer: dono?.$1,
            subject: dono?.$2,
          );
        });
        if (geracao != _geracao) {
          _completerRefresh!.complete(false);
          _completerRefresh = null;
          return false;
        }
        _atualizarEstado(EstadoSessao.autenticado);
        _completerRefresh!.complete(true);
        _completerRefresh = null;
        return true;
      }

      await sair();
      _completerRefresh!.complete(false);
      _completerRefresh = null;
      return false;
    } on FlutterAppAuthPlatformException catch (erro) {
      if (geracao == _geracao &&
          erro.platformErrorDetails.error ==
              FlutterAppAuthOAuthError.invalidGrant) {
        try {
          await _expirar();
        } catch (_) {
          _completerRefresh!.complete(false);
          _completerRefresh = null;
          rethrow;
        }
      } else if (geracao == _geracao) {
        _marcarOffline();
      }
      _completerRefresh!.complete(false);
      _completerRefresh = null;
      return false;
    } catch (_) {
      // Falha de rede: a sessão é preservada.
      if (geracao == _geracao) _marcarOffline();
      _completerRefresh!.complete(false);
      _completerRefresh = null;
      return false;
    }
  }

  void _marcarOffline() {
    if (_identidade != null && _estado == EstadoSessao.autenticado) {
      _atualizarEstado(EstadoSessao.offline);
    }
  }

  Future<void> _expirar() async {
    final anterior = _identidade;
    ++_geracao;
    _identidade = null;
    _atualizarEstado(EstadoSessao.expirado);
    await _serializar(_armazenamento.limpar);
    try {
      await aoEncerrarSessao?.call(anterior);
    } catch (_) {
      // Falha na limpeza externa (ex.: notificações) nunca reverte expiração.
    }
  }

  /// Logout explícito: limpa tokens locais e retorna ao estado anônimo sem apagar dados da garagem.
  Future<ResultadoLogout> sair() async {
    // A revogação exige Bearer válido: renova antes, se possível.
    if (apiUrl != null && _completerRefresh == null) {
      final validade = await _armazenamento.lerExpiracao();
      if (validade != null && validade.isExpired) {
        await tentarRenovarToken()
            .timeout(const Duration(seconds: 10), onTimeout: () => false)
            .catchError((Object _) => false);
      }
    }
    final anterior = _identidade;
    ++_geracao;
    _identidade = null;
    _atualizarEstado(EstadoSessao.anonimo);
    String? token;
    DateTimeOffset? expiracao;
    await _serializar(() async {
      try {
        token = await _armazenamento.lerAccessToken();
        expiracao = await _armazenamento.lerExpiracao();
      } finally {
        await _armazenamento.limpar();
      }
    });
    try {
      await aoEncerrarSessao?.call(anterior);
    } catch (_) {
      // Falha na limpeza externa (ex.: notificações) nunca mantém sessão ativa.
    }
    final api = apiUrl;
    if (api == null ||
        api.scheme != 'https' ||
        api.host.isEmpty ||
        api.userInfo.isNotEmpty ||
        token == null ||
        expiracao == null ||
        expiracao!.isExpired) {
      return ResultadoLogout.naoConfirmado;
    }
    try {
      final lista = http.Request('GET', api.resolve('/v1/sessoes'))
        ..followRedirects = false
        ..headers['Authorization'] = 'Bearer $token';
      const limite = Duration(seconds: 10);
      final resposta = await http.Response.fromStream(
        await _clienteHttp.send(lista).timeout(limite),
      );
      if (resposta.statusCode != 200) return ResultadoLogout.naoConfirmado;
      final dados = jsonDecode(resposta.body);
      if (dados is! List) return ResultadoLogout.naoConfirmado;
      final atuais = dados
          .whereType<Map<String, dynamic>>()
          .where((sessao) => sessao['atual'] == true)
          .toList();
      if (atuais.length != 1 || atuais.single['id'] is! String) {
        return ResultadoLogout.naoConfirmado;
      }
      final id = atuais.single['id'] as String;
      if (!RegExp(
        r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
      ).hasMatch(id)) {
        return ResultadoLogout.naoConfirmado;
      }
      final exclusao = http.Request('DELETE', api.resolve('/v1/sessoes/$id'))
        ..followRedirects = false
        ..headers['Authorization'] = 'Bearer $token';
      final resultado = await _clienteHttp.send(exclusao).timeout(limite);
      await resultado.stream.drain<void>();
      return resultado.statusCode == 204
          ? ResultadoLogout.revogado
          : ResultadoLogout.naoConfirmado;
    } catch (_) {
      return ResultadoLogout.naoConfirmado;
    }
  }

  Future<String?> obterAccessTokenValido() async {
    final geracao = _geracao;
    final token = await _armazenamento.lerAccessToken();
    final expiracao = await _armazenamento.lerExpiracao();

    if (token == null || expiracao == null || geracao != _geracao) return null;

    if (expiracao.isExpired) {
      final renovado = await tentarRenovarToken();
      if (!renovado) {
        return null;
      }
      final novoToken = await _armazenamento.lerAccessToken();
      return geracao == _geracao ? novoToken : null;
    }
    return token;
  }
}
