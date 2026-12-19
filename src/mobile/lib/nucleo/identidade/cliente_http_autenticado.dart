import 'package:http/http.dart' as http;

import 'servico_sessao.dart';

/// Cliente HTTP que injeta o Bearer token e executa renovação automática em caso de 401.
class ClienteHttpAutenticado extends http.BaseClient {
  ClienteHttpAutenticado({
    required this._servicoSessao,
    http.Client? clienteInterno,
  }) : _clienteInterno = clienteInterno ?? http.Client();

  final ServicoSessao _servicoSessao;
  final http.Client _clienteInterno;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (request.url.scheme != 'https' || request.url.userInfo.isNotEmpty) {
      throw ArgumentError('A requisição autenticada exige HTTPS');
    }
    request.followRedirects = false;
    final token = await _servicoSessao.obterAccessTokenValido();
    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    var resposta = await _clienteInterno.send(request);

    if (resposta.statusCode == 401 &&
        request is http.Request &&
        const {
          'GET',
          'HEAD',
          'OPTIONS',
        }.contains(request.method.toUpperCase())) {
      // Tenta renovar o token uma única vez
      final renovado = await _servicoSessao.tentarRenovarToken();
      if (renovado) {
        // Clona a requisição original com o novo token
        final novoToken = await _servicoSessao.obterAccessTokenValido();
        final novaRequisicao = _clonarRequisicao(request);
        if (novoToken != null) {
          novaRequisicao.headers['Authorization'] = 'Bearer $novoToken';
        }
        await resposta.stream.drain<void>();
        return _clienteInterno.send(novaRequisicao);
      }
    }

    return resposta;
  }

  http.BaseRequest _clonarRequisicao(http.BaseRequest original) {
    if (original is http.Request) {
      final copia = http.Request(original.method, original.url)
        ..headers.addAll(original.headers)
        ..followRedirects = original.followRedirects
        ..maxRedirects = original.maxRedirects
        ..persistentConnection = original.persistentConnection
        ..bodyBytes = original.bodyBytes;
      return copia;
    }
    return original;
  }

  @override
  void close() {
    _clienteInterno.close();
    super.close();
  }
}
