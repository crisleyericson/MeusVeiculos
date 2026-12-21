import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_appauth/flutter_appauth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo_repositorio.dart';
import 'package:meus_veiculos/main.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart'
    hide Veiculo;
import 'package:meus_veiculos/nucleo/identidade/armazenamento_tokens.dart';
import 'package:meus_veiculos/nucleo/identidade/configuracao_ambiente.dart';
import 'package:meus_veiculos/nucleo/identidade/identidade.dart';
import 'package:meus_veiculos/nucleo/identidade/servico_sessao.dart';

const ambiente = ConfiguracaoAmbiente.staging;

String idToken(String sub, {String? iss, String? aud, int horas = 1}) {
  String parte(Map<String, Object> dados) =>
      base64Url.encode(utf8.encode(jsonEncode(dados))).replaceAll('=', '');
  final exp =
      DateTime.now().add(Duration(hours: horas)).millisecondsSinceEpoch ~/ 1000;
  return '${parte({'alg': 'RS256'})}.'
      '${parte({'iss': iss ?? ambiente.issuer, 'aud': aud ?? ambiente.clientId, 'sub': sub, 'exp': exp})}.x';
}

class AppAuthFalso extends FlutterAppAuth {
  String? proximoIdToken;
  String? idTokenRenovado;
  bool offline = false;

  @override
  Future<AuthorizationTokenResponse> authorizeAndExchangeCode(
    AuthorizationTokenRequest request,
  ) async => AuthorizationTokenResponse(
    'acesso',
    'renovacao',
    DateTime.now().add(const Duration(minutes: 10)),
    proximoIdToken,
    'Bearer',
    null,
    null,
    null,
  );

  @override
  Future<TokenResponse> token(TokenRequest request) async {
    if (offline) throw StateError('sem rede');
    return TokenResponse(
      'novo',
      'novo-refresh',
      DateTime.now().add(const Duration(minutes: 10)),
      idTokenRenovado,
      'Bearer',
      null,
      null,
    );
  }
}

Future<void> gravar(String sub, {required Duration validade, String? issuer}) =>
    const ArmazenamentoTokens().salvar(
      accessToken: 'acesso',
      refreshToken: 'renovacao',
      idToken: null,
      expiracao: DateTimeOffset(
        DateTime.now().toUtc().add(validade),
        Duration.zero,
      ),
      email: null,
      issuer: issuer ?? ambiente.issuer,
      subject: sub,
    );

CadastroVeiculo veiculo(String apelido, {String? placa}) => CadastroVeiculo(
  placaNormalizada: placa,
  apelido: apelido,
  marca: 'Marca',
  modelo: 'Modelo',
  ano: 2020,
  odometroInicialKm: 10,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppAuthFalso auth;
  late ServicoSessao sessao;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    auth = AppAuthFalso();
    sessao = ServicoSessao(ambiente: ambiente, appAuth: auth);
  });

  test('Staging é aceito e valores cruzados são rejeitados', () {
    expect(ambiente.permiteAutenticacao, isTrue);
    expect(ambiente.apiUrl.toString(), isNot(endsWith('/')));
    final cruzado = ConfiguracaoAmbiente(
      issuer: 'https://outro.invalid/',
      clientId: ambiente.clientId,
      redirectUrl: ambiente.redirectUrl,
      scopes: ambiente.scopes,
    );
    expect(cruzado.permiteAutenticacao, isFalse);
  });

  test('ID token exige issuer, audiência, subject e validade', () {
    Identidade? ler(String? token) => Identidade.doIdToken(token, ambiente);
    expect(ler(idToken('a'))?.subject, 'a');
    expect(ler(idToken('a', iss: 'https://outro.invalid/')), isNull);
    expect(ler(idToken('a', aud: 'outro')), isNull);
    expect(ler(idToken('a', horas: -1)), isNull);
    expect(ler(idToken('')), isNull);
    expect(ler('lixo'), isNull);
    expect(ler(null), isNull);
  });

  test('login sem identidade válida não grava credenciais', () async {
    auth.proximoIdToken = idToken('a', iss: 'https://outro.invalid/');
    final estados = <EstadoSessao>[];
    sessao.streamEstado.listen(estados.add);
    expect(await sessao.entrar(), isFalse);
    expect(sessao.estado, EstadoSessao.anonimo);
    expect(await const ArmazenamentoTokens().lerAccessToken(), isNull);
    expect(estados, [EstadoSessao.autenticando, EstadoSessao.anonimo]);
  });

  test('restaura offline a identidade sem depender da rede', () async {
    await gravar('a', validade: const Duration(hours: -1));
    auth.offline = true;
    await sessao.inicializar();
    expect(sessao.estado, EstadoSessao.offline);
    expect(sessao.identidade, Identidade(ambiente.issuer, 'a'));
    expect(await sessao.tentarRenovarToken(), isFalse);
    expect(sessao.identidade, isNotNull);
    expect(await const ArmazenamentoTokens().lerRefreshToken(), 'renovacao');
  });

  test('sessão de outro issuer é descartada', () async {
    await gravar(
      'a',
      validade: const Duration(hours: 1),
      issuer: 'https://outro.invalid/',
    );
    await sessao.inicializar();
    expect(sessao.estado, EstadoSessao.anonimo);
    expect(sessao.identidade, isNull);
    expect(await const ArmazenamentoTokens().lerRefreshToken(), isNull);
  });

  test('refresh preserva a identidade e recusa troca de subject', () async {
    await gravar('a', validade: const Duration(hours: 1));
    await sessao.inicializar();
    expect(await sessao.tentarRenovarToken(), isTrue);
    expect((await const ArmazenamentoTokens().lerIdentidade())?.$2, 'a');
    auth.idTokenRenovado = idToken('b');
    expect(await sessao.tentarRenovarToken(), isFalse);
    expect(sessao.estado, EstadoSessao.expirado);
    expect(sessao.identidade, isNull);
    expect(await const ArmazenamentoTokens().lerRefreshToken(), isNull);
  });

  testWidgets('garagem segue a identidade e não atribui legado sozinha', (
    tester,
  ) async {
    sessao = ServicoSessao(ambiente: ambiente, appAuth: auth);
    final banco = BancoLocal.comExecutor(NativeDatabase.memory());
    await VeiculoRepositorioLocal(banco).cadastrar(veiculo('Legado'));
    await VeiculoRepositorioLocal(
      banco,
      issuer: ambiente.issuer,
      subject: 'a',
    ).cadastrar(veiculo('Da conta A'));

    await tester.pumpWidget(
      MeusVeiculosApp(criarBanco: () => banco, criarSessao: () => sessao),
    );
    await tester.pumpAndSettle();
    expect(find.text('Legado'), findsOneWidget);
    expect(find.text('Da conta A'), findsNothing);

    auth.proximoIdToken = idToken('a');
    await tester.tap(find.text('Garagem'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Conta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
    expect(find.text('Vincular dados deste aparelho?'), findsOneWidget);
    await tester.tap(find.text('Decidir depois'));
    await tester.pumpAndSettle();
    expect(find.text('Da conta A'), findsOneWidget);
    expect(find.text('Legado'), findsNothing);
    expect(find.text('Revisar'), findsOneWidget);
    expect(await VeiculoRepositorioLocal(banco).contarLegados(), 1);

    // Logout com uma tela aberta: nada da conta permanece na pilha.
    await tester.tap(find.text('Garagem'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Meu perfil'));
    await tester.pumpAndSettle();
    await sessao.sair();
    await tester.pumpAndSettle();
    expect(find.text('Meu perfil'), findsNothing);
    expect(find.text('Legado'), findsOneWidget);
    expect(find.text('Da conta A'), findsNothing);

    auth.proximoIdToken = idToken('b');
    await tester.tap(find.text('Garagem'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Conta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Decidir depois'));
    await tester.pumpAndSettle();
    expect(find.text('Cadastre seu primeiro veículo'), findsOneWidget);
    expect(find.text('Da conta A'), findsNothing);

    await tester.tap(find.text('Revisar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vincular'));
    await tester.pumpAndSettle();
    expect(find.text('Legado'), findsOneWidget);
    expect(find.text('Revisar'), findsNothing);
    expect(await VeiculoRepositorioLocal(banco).contarLegados(), 0);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  testWidgets('abre offline com os dados da conta e fecha ao expirar', (
    tester,
  ) async {
    sessao = ServicoSessao(ambiente: ambiente, appAuth: auth);
    final banco = BancoLocal.comExecutor(NativeDatabase.memory());
    await VeiculoRepositorioLocal(
      banco,
      issuer: ambiente.issuer,
      subject: 'a',
    ).cadastrar(veiculo('Da conta A'));
    await gravar('a', validade: const Duration(hours: -1));
    auth.offline = true;

    await tester.pumpWidget(
      MeusVeiculosApp(criarBanco: () => banco, criarSessao: () => sessao),
    );
    await tester.pumpAndSettle();
    expect(find.text('Da conta A'), findsOneWidget);
    expect(find.textContaining('Sem conexão'), findsOneWidget);

    auth
      ..offline = false
      ..idTokenRenovado = idToken('b');
    await sessao.tentarRenovarToken();
    await tester.pumpAndSettle();
    expect(find.textContaining('Sessão expirada'), findsOneWidget);
    expect(find.text('Da conta A'), findsNothing);
    expect(
      await VeiculoRepositorioLocal(
        banco,
        issuer: ambiente.issuer,
        subject: 'a',
      ).listarAtivos(),
      hasLength(1),
    );

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  test('falha parcial na vinculação preserva todos os legados', () async {
    final banco = BancoLocal.comExecutor(NativeDatabase.memory());
    addTearDown(banco.close);
    final legado = VeiculoRepositorioLocal(banco);
    final conta = VeiculoRepositorioLocal(
      banco,
      issuer: ambiente.issuer,
      subject: 'a',
    );
    await legado.cadastrar(veiculo('Sem conflito'));
    await legado.cadastrar(veiculo('Conflito', placa: 'ABC1D23'));
    await conta.cadastrar(veiculo('Da conta', placa: 'ABC1D23'));

    await expectLater(
      conta.vincularLegados(confirmado: true),
      throwsA(anything),
    );
    expect(await legado.contarLegados(), 2);
    expect(await conta.listarAtivos(), hasLength(1));
  });

  test('legado sem confirmação é preservado e não troca de dono', () async {
    final banco = BancoLocal.comExecutor(NativeDatabase.memory());
    addTearDown(banco.close);
    final legado = VeiculoRepositorioLocal(banco);
    final a = VeiculoRepositorioLocal(
      banco,
      issuer: ambiente.issuer,
      subject: 'a',
    );
    final b = VeiculoRepositorioLocal(
      banco,
      issuer: ambiente.issuer,
      subject: 'b',
    );
    await legado.cadastrar(veiculo('Legado'));

    await expectLater(
      a.vincularLegados(confirmado: false),
      throwsA(isA<StateError>()),
    );
    expect(await legado.contarLegados(), 1);

    expect(await a.vincularLegados(confirmado: true), 1);
    expect(await b.vincularLegados(confirmado: true), 0);
    expect(await a.listarAtivos(), hasLength(1));
    expect(await b.listarAtivos(), isEmpty);
  });

  testWidgets('adiamento vale após sair e entrar na mesma conta', (
    tester,
  ) async {
    sessao = ServicoSessao(ambiente: ambiente, appAuth: auth);
    final banco = BancoLocal.comExecutor(NativeDatabase.memory());
    await VeiculoRepositorioLocal(banco).cadastrar(veiculo('Legado'));
    await tester.pumpWidget(
      MeusVeiculosApp(criarBanco: () => banco, criarSessao: () => sessao),
    );
    await tester.pumpAndSettle();

    auth.proximoIdToken = idToken('a');
    await tester.tap(find.text('Garagem'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Conta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Decidir depois'));
    await tester.pumpAndSettle();
    await sessao.sair();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Garagem'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Conta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
    expect(find.text('Vincular dados deste aparelho?'), findsNothing);
    expect(find.text('Revisar'), findsOneWidget);
    expect(await VeiculoRepositorioLocal(banco).contarLegados(), 1);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
}
