import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:meus_veiculos/nucleo/identidade/cliente_http_autenticado.dart';
import 'package:meus_veiculos/nucleo/identidade/perfil_servico.dart';
import 'package:meus_veiculos/nucleo/identidade/servico_sessao.dart';

class _Sessao extends ServicoSessao {
  @override
  Future<String?> obterAccessTokenValido() async => 'token-sintetico';
  @override
  Future<bool> tentarRenovarToken() async => false;
}

const _perfil = {
  'id': 'AAAAAAAA-0000-0000-0000-000000000001',
  'email': 'sintetico@example.invalid',
  'emailConfirmado': true,
};

PerfilServico _servico(MockClient cliente, {String? subject}) => PerfilServico(
  clienteHttp: ClienteHttpAutenticado(
    servicoSessao: _Sessao(),
    clienteInterno: cliente,
  ),
  baseUrl: 'https://localhost:7443',
  subjectEsperado: () => subject,
);

void main() {
  test('consulta somente com Bearer, sem identificador do cliente', () async {
    late http.Request enviada;
    final servico = _servico(
      MockClient((requisicao) async {
        enviada = requisicao;
        return http.Response(jsonEncode(_perfil), 200);
      }),
      subject: 'aaaaaaaa-0000-0000-0000-000000000001',
    );

    final perfil = await servico.buscarPerfil();

    expect(enviada.method, 'GET');
    expect(enviada.url.toString(), 'https://localhost:7443/v1/conta/perfil');
    expect(enviada.body, isEmpty);
    expect(enviada.headers['Authorization'], 'Bearer token-sintetico');
    expect(perfil!.id, _perfil['id']);
    expect(perfil.email, _perfil['email']);
    expect(perfil.emailConfirmado, isTrue);
  });

  test('recusa perfil de outra identidade', () async {
    final servico = _servico(
      MockClient((_) async => http.Response(jsonEncode(_perfil), 200)),
      subject: 'bbbbbbbb-0000-0000-0000-000000000002',
    );
    expect(await servico.buscarPerfil(), isNull);
  });

  test('recusa perfil quando não há sessão identificada', () async {
    final servico = _servico(
      MockClient((_) async => http.Response(jsonEncode(_perfil), 200)),
    );
    expect(await servico.buscarPerfil(), isNull);
  });

  test('401 e resposta fora do contrato não exibem dados', () async {
    final naoAutorizado = _servico(
      MockClient((_) async => http.Response('', 401)),
    );
    final incompleta = _servico(
      MockClient((_) async => http.Response('{"id":"x"}', 200)),
    );
    expect(await naoAutorizado.buscarPerfil(), isNull);
    expect(await incompleta.buscarPerfil(), isNull);
  });
}
