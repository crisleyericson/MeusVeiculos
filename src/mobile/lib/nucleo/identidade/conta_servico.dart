import 'dart:convert';
import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;

enum ResultadoConta {
  sucesso,
  invalido,
  naoAutorizado,
  indisponivel,
  conectividade,
}

/// Cliente dos contratos de conta. Nunca acompanha redirecionamentos com dados sensíveis.
class ContaServico {
  ContaServico({Uri? api, http.Client? cliente})
    : _api = api ?? Uri.parse('https://localhost:7443'),
      _cliente = cliente ?? http.Client() {
    if (_api.scheme != 'https' ||
        _api.host.isEmpty ||
        _api.userInfo.isNotEmpty ||
        _api.hasQuery ||
        _api.hasFragment) {
      throw ArgumentError('A API exige uma origem HTTPS válida.');
    }
  }

  final Uri _api;
  final http.Client _cliente;

  Future<ResultadoConta> recuperar(String email) =>
      _enviar('/v1/conta/recuperar', {'email': email}, 202);
  Future<ResultadoConta> redefinir(String email, String token, String senha) =>
      _enviar('/v1/conta/redefinir', {
        'email': email,
        'token': token,
        'senha': senha,
      }, 204);
  Future<ResultadoConta> aceitarConvite(
    String email,
    String token,
    String senha,
  ) => _enviar('/v1/convites/aceitar', {
    'email': email,
    'token': token,
    'senha': senha,
  }, 204);
  Future<ResultadoConta> confirmarEmail(String email, String token) =>
      _enviar('/v1/conta/confirmar', {'email': email, 'token': token}, 204);
  Future<ResultadoConta> alterarSenha(String atual, String nova, String token) {
    if (token.isEmpty) return Future.value(ResultadoConta.naoAutorizado);
    return _enviar(
      '/v1/conta/senha',
      {'senhaAtual': atual, 'novaSenha': nova},
      204,
      token: token,
    );
  }

  Future<ResultadoConta> _enviar(
    String caminho,
    Map<String, String> dados,
    int sucesso, {
    String? token,
  }) async {
    try {
      final requisicao = http.Request('POST', _api.resolve(caminho))
        ..followRedirects = false
        ..headers['Content-Type'] = 'application/json; charset=utf-8'
        ..body = jsonEncode(dados);
      if (token != null) requisicao.headers['Authorization'] = 'Bearer $token';
      final resposta = await _cliente
          .send(requisicao)
          .timeout(const Duration(seconds: 15));
      await resposta.stream.drain<void>();
      if (resposta.statusCode == sucesso) return ResultadoConta.sucesso;
      if (resposta.statusCode == 400) return ResultadoConta.invalido;
      if (resposta.statusCode == 401 || resposta.statusCode == 403) {
        return ResultadoConta.naoAutorizado;
      }
      return ResultadoConta.indisponivel;
    } on SocketException {
      return ResultadoConta.conectividade;
    } on TimeoutException {
      return ResultadoConta.conectividade;
    } on HandshakeException {
      return ResultadoConta.conectividade;
    } catch (_) {
      return ResultadoConta.indisponivel;
    }
  }

  void dispose() => _cliente.close();
}
