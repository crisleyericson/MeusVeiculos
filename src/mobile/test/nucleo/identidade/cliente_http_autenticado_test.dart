import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:meus_veiculos/nucleo/identidade/cliente_http_autenticado.dart';
import 'package:meus_veiculos/nucleo/identidade/servico_sessao.dart';

class SessaoFalsa extends ServicoSessao {
  int renovacoes = 0;
  @override
  Future<String?> obterAccessTokenValido() async =>
      renovacoes == 0 ? 'antigo' : 'novo';
  @override
  Future<bool> tentarRenovarToken() async {
    renovacoes++;
    return true;
  }
}

void main() {
  test('GET 401 renova e repete uma única vez', () async {
    final sessao = SessaoFalsa();
    final tokens = <String?>[];
    final cliente = ClienteHttpAutenticado(
      servicoSessao: sessao,
      clienteInterno: MockClient((req) async {
        tokens.add(req.headers['Authorization']);
        return http.Response('', 401);
      }),
    );
    expect(
      (await cliente.get(Uri.https('api.invalid', '/dados'))).statusCode,
      401,
    );
    expect(tokens, ['Bearer antigo', 'Bearer novo']);
    expect(sessao.renovacoes, 1);
    cliente.close();
  });

  test('POST 401 não é repetido nem renova automaticamente', () async {
    final sessao = SessaoFalsa();
    var chamadas = 0;
    final cliente = ClienteHttpAutenticado(
      servicoSessao: sessao,
      clienteInterno: MockClient((req) async {
        chamadas++;
        return http.Response('', 401);
      }),
    );
    expect(
      (await cliente.post(
        Uri.https('api.invalid', '/dados'),
        body: 'dados',
      )).statusCode,
      401,
    );
    expect(chamadas, 1);
    expect(sessao.renovacoes, 0);
    cliente.close();
  });
}
