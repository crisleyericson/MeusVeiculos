import 'dart:async';

import 'package:flutter_appauth/flutter_appauth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:meus_veiculos/nucleo/identidade/armazenamento_tokens.dart';
import 'package:meus_veiculos/nucleo/identidade/servico_sessao.dart';

class AppAuthFalso extends FlutterAppAuth {
  int chamadas = 0;
  final resposta = Completer<TokenResponse>();

  @override
  Future<TokenResponse> token(TokenRequest request) {
    chamadas++;
    return resposta.future;
  }
}

class StorageComFalha extends FlutterSecureStorage {
  String? valor;
  bool falhar = false;

  @override
  Future<void> write({
    required String key,
    required String? value,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (falhar) {
      valor = '{"versao":1';
      throw StateError('falha de gravação simulada');
    }
    valor = value;
  }

  @override
  Future<String?> read({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => valor;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ArmazenamentoTokens armazenamento;
  late ServicoSessao sessao;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    armazenamento = const ArmazenamentoTokens();
    sessao = ServicoSessao(armazenamento: armazenamento);
  });

  test('inicia anônimo quando não há tokens', () async {
    await sessao.inicializar();
    expect(sessao.estado, EstadoSessao.anonimo);
    expect(await sessao.obterAccessTokenValido(), isNull);
  });

  test('restaura sessão e limpa tokens ao sair', () async {
    await armazenamento.salvar(
      accessToken: 'acesso',
      refreshToken: 'renovacao',
      idToken: 'identidade',
      expiracao: DateTimeOffset(
        DateTime.now().toUtc().add(const Duration(hours: 1)),
        Duration.zero,
      ),
      email: 'teste@example.invalid',
    );
    await sessao.inicializar();
    expect(sessao.estado, EstadoSessao.autenticado);
    expect(await sessao.obterAccessTokenValido(), 'acesso');
    await sessao.sair();
    expect(sessao.estado, EstadoSessao.anonimo);
    expect(await armazenamento.lerAccessToken(), isNull);
    expect(await armazenamento.lerRefreshToken(), isNull);
    expect(await armazenamento.lerIdToken(), isNull);
    expect(await armazenamento.lerEmail(), isNull);
    expect(await armazenamento.lerExpiracao(), isNull);
  });

  test('serializa renovações concorrentes e salva tokens novos', () async {
    await armazenamento.salvar(
      accessToken: 'antigo',
      refreshToken: 'refresh-antigo',
      idToken: null,
      expiracao: null,
      email: null,
    );
    final auth = AppAuthFalso();
    sessao = ServicoSessao(armazenamento: armazenamento, appAuth: auth);
    final primeira = sessao.tentarRenovarToken();
    final segunda = sessao.tentarRenovarToken();
    await Future<void>.delayed(Duration.zero);
    expect(auth.chamadas, 1);
    auth.resposta.complete(
      TokenResponse('novo', 'refresh-novo', null, null, null, null, null),
    );
    expect(await Future.wait([primeira, segunda]), [true, true]);
    expect(await armazenamento.lerAccessToken(), 'novo');
    expect(await armazenamento.lerRefreshToken(), 'refresh-novo');
    expect(sessao.estado, EstadoSessao.autenticado);
  });

  test('não renova sem refresh token', () async {
    final auth = AppAuthFalso();
    sessao = ServicoSessao(armazenamento: armazenamento, appAuth: auth);
    expect(await sessao.tentarRenovarToken(), isFalse);
    expect(auth.chamadas, 0);
  });

  test('refresh concluído depois do logout não restaura tokens', () async {
    await armazenamento.salvar(
      accessToken: 'antigo',
      refreshToken: 'refresh',
      idToken: null,
      expiracao: null,
      email: null,
    );
    final auth = AppAuthFalso();
    sessao = ServicoSessao(armazenamento: armazenamento, appAuth: auth);
    final pendente = sessao.tentarRenovarToken();
    await Future<void>.delayed(Duration.zero);
    await sessao.sair();
    auth.resposta.complete(
      TokenResponse('novo', 'novo-refresh', null, null, null, null, null),
    );
    expect(await pendente, isFalse);
    expect(await armazenamento.lerAccessToken(), isNull);
    expect(sessao.estado, EstadoSessao.anonimo);
  });

  test('invalid_grant expira a sessão e apaga as credenciais', () async {
    await armazenamento.salvar(
      accessToken: 'antigo',
      refreshToken: 'refresh',
      idToken: null,
      expiracao: null,
      email: null,
    );
    final auth = AppAuthFalso();
    sessao = ServicoSessao(armazenamento: armazenamento, appAuth: auth);
    final pendente = sessao.tentarRenovarToken();
    await Future<void>.delayed(Duration.zero);
    auth.resposta.completeError(
      FlutterAppAuthPlatformException(
        code: 'falha',
        platformErrorDetails: FlutterAppAuthPlatformErrorDetails(
          error: 'invalid_grant',
        ),
      ),
    );
    expect(await pendente, isFalse);
    expect(sessao.estado, EstadoSessao.expirado);
    expect(await armazenamento.lerRefreshToken(), isNull);
  });

  test('registro corrompido não restaura sessão', () async {
    FlutterSecureStorage.setMockInitialValues({
      'meus_veiculos_sessao_v1': '{invalido',
    });
    await sessao.inicializar();
    expect(sessao.estado, EstadoSessao.anonimo);
    expect(await armazenamento.lerAccessToken(), isNull);
  });

  test(
    'gravação parcial corrompida não combina tokens antigos e novos',
    () async {
      final nativo = StorageComFalha();
      final tokens = ArmazenamentoTokens(storage: nativo);
      await tokens.salvar(
        accessToken: 'antigo',
        refreshToken: 'refresh-antigo',
        idToken: null,
        expiracao: null,
        email: null,
      );
      nativo.falhar = true;
      await expectLater(
        tokens.salvar(
          accessToken: 'novo',
          refreshToken: 'refresh-novo',
          idToken: null,
          expiracao: null,
          email: null,
        ),
        throwsStateError,
      );
      expect(await tokens.lerAccessToken(), isNull);
      expect(await tokens.lerRefreshToken(), isNull);
    },
  );

  test('logout revoga apenas sessão atual e limpa credenciais', () async {
    await armazenamento.salvar(
      accessToken: 'acesso',
      refreshToken: 'refresh',
      idToken: null,
      expiracao: DateTimeOffset(
        DateTime.now().toUtc().add(const Duration(hours: 1)),
        Duration.zero,
      ),
      email: null,
    );
    final chamadas = <String>[];
    final cliente = MockClient((request) async {
      chamadas.add('${request.method} ${request.url.path}');
      if (request.method == 'GET') {
        return http.Response(
          '[{"id":"11111111-1111-1111-1111-111111111111","atual":false},{"id":"22222222-2222-2222-2222-222222222222","atual":true}]',
          200,
        );
      }
      return http.Response('', 204);
    });
    sessao = ServicoSessao(
      armazenamento: armazenamento,
      apiUrl: Uri.parse('https://api.invalid'),
      clienteHttp: cliente,
    );
    expect(await sessao.sair(), ResultadoLogout.revogado);
    expect(chamadas, [
      'GET /v1/sessoes',
      'DELETE /v1/sessoes/22222222-2222-2222-2222-222222222222',
    ]);
    expect(await armazenamento.lerAccessToken(), isNull);
  });

  test('logout offline limpa e não declara revogação', () async {
    await armazenamento.salvar(
      accessToken: 'acesso',
      refreshToken: 'refresh',
      idToken: null,
      expiracao: DateTimeOffset(
        DateTime.now().toUtc().add(const Duration(hours: 1)),
        Duration.zero,
      ),
      email: null,
    );
    sessao = ServicoSessao(
      armazenamento: armazenamento,
      apiUrl: Uri.parse('https://api.invalid'),
      clienteHttp: MockClient(
        (_) async => throw http.ClientException('offline'),
      ),
    );
    expect(await sessao.sair(), ResultadoLogout.naoConfirmado);
    expect(await armazenamento.lerAccessToken(), isNull);
    expect(await armazenamento.lerRefreshToken(), isNull);
  });
}
