import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:meus_veiculos/funcionalidades/identidade/apresentacao/componentes_conta.dart';
import 'package:meus_veiculos/funcionalidades/identidade/apresentacao/tela_aceitar_convite.dart';
import 'package:meus_veiculos/funcionalidades/identidade/apresentacao/tela_alterar_senha.dart';
import 'package:meus_veiculos/funcionalidades/identidade/apresentacao/tela_confirmar_email.dart';
import 'package:meus_veiculos/funcionalidades/identidade/apresentacao/tela_perfil.dart';
import 'package:meus_veiculos/funcionalidades/identidade/apresentacao/tela_recuperar_senha.dart';
import 'package:meus_veiculos/funcionalidades/identidade/apresentacao/tela_redefinir_senha.dart';
import 'package:meus_veiculos/funcionalidades/identidade/apresentacao/tela_sessao_expirada.dart';
import 'package:meus_veiculos/main.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart';
import 'package:meus_veiculos/nucleo/identidade/cliente_http_autenticado.dart';
import 'package:meus_veiculos/nucleo/identidade/conta_servico.dart';
import 'package:meus_veiculos/nucleo/identidade/perfil_servico.dart';
import 'package:meus_veiculos/nucleo/identidade/servico_sessao.dart';

class SessaoTeste extends ServicoSessao {
  @override
  Future<void> inicializar() async {}
  @override
  Future<bool> entrar() async => false;
}

class PerfilTeste extends PerfilServico {
  PerfilTeste(this.resposta)
    : super(clienteHttp: ClienteHttpAutenticado(servicoSessao: SessaoTeste()));
  final PerfilDto? resposta;
  @override
  Future<PerfilDto?> buscarPerfil() async => resposta;
}

void main() {
  test('recuperação diferencia falha de rede e resposta do serviço', () async {
    final rede = ContaServico(
      cliente: MockClient((_) async => throw const SocketException('offline')),
    );
    final servico = ContaServico(
      cliente: MockClient((_) async => http.Response('', 503)),
    );
    addTearDown(rede.dispose);
    addTearDown(servico.dispose);
    expect(
      await rede.recuperar('teste@example.invalid'),
      ResultadoConta.conectividade,
    );
    expect(
      await servico.recuperar('teste@example.invalid'),
      ResultadoConta.indisponivel,
    );
  });
  final fluxos =
      <
        (
          String,
          String,
          List<CampoConta>,
          Widget Function(ContaServico),
          int,
          String,
        )
      >[
        (
          'recuperar',
          '/v1/conta/recuperar',
          [CampoConta.email],
          (s) => TelaRecuperarSenha(servico: s),
          202,
          'Enviar instruções',
        ),
        (
          'redefinir',
          '/v1/conta/redefinir',
          [CampoConta.email, CampoConta.token, CampoConta.senha],
          (s) => TelaRedefinirSenha(servico: s),
          204,
          'Redefinir senha',
        ),
        (
          'convite',
          '/v1/convites/aceitar',
          [CampoConta.email, CampoConta.token, CampoConta.senha],
          (s) => TelaAceitarConvite(servico: s),
          204,
          'Aceitar convite',
        ),
        (
          'confirmar',
          '/v1/conta/confirmar',
          [CampoConta.email, CampoConta.token],
          (s) => TelaConfirmarEmail(servico: s),
          204,
          'Confirmar e-mail',
        ),
      ];

  for (final (nome, caminho, campos, criarTela, status, botao) in fluxos) {
    testWidgets('$nome valida campos e envia o contrato correto', (
      tester,
    ) async {
      http.Request? chamada;
      final servico = ContaServico(
        api: Uri.parse('https://api.example'),
        cliente: MockClient((r) async {
          chamada = r;
          return http.Response('', status);
        }),
      );
      await tester.pumpWidget(MaterialApp(home: criarTela(servico)));
      await tester.ensureVisible(find.widgetWithText(FilledButton, botao));
      await tester.tap(find.widgetWithText(FilledButton, botao));
      await tester.pump();
      expect(find.text('Preencha este campo.'), findsNWidgets(campos.length));
      await tester.enterText(find.byKey(const ValueKey('email')), 'invalido');
      await tester.ensureVisible(find.widgetWithText(FilledButton, botao));
      await tester.tap(find.widgetWithText(FilledButton, botao));
      await tester.pump();
      expect(find.text('Informe um e-mail válido.'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('email')),
        'pessoa@example.com',
      );
      for (final campo in campos.where((c) => c != CampoConta.email)) {
        await tester.enterText(
          find.byKey(ValueKey(campo.name)),
          campo == CampoConta.token ? 'codigo' : 'Senha123!',
        );
      }
      await tester.ensureVisible(find.widgetWithText(FilledButton, botao));
      await tester.tap(find.widgetWithText(FilledButton, botao));
      await tester.pumpAndSettle();
      expect(chamada!.url.path, caminho);
      expect(chamada!.followRedirects, false);
      final dados = jsonDecode(chamada!.body) as Map<String, dynamic>;
      expect(dados.keys.toSet(), campos.map((c) => c.name).toSet());
      expect(dados['email'], 'pessoa@example.com');
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, botao))
            .onPressed,
        isNull,
      );
      servico.dispose();
    });
  }

  testWidgets('navegação pública e acesso indisponível a partir da garagem', (
    tester,
  ) async {
    await tester.pumpWidget(
      MeusVeiculosApp(
        criarBanco: () => BancoLocal.comExecutor(NativeDatabase.memory()),
        criarSessao: SessaoTeste.new,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Garagem'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Conta'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Entrar'));
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Autenticação indisponível'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    for (final (link, titulo) in [
      ('Esqueci minha senha', 'Recuperar senha'),
      ('Já tenho um código de recuperação', 'Redefinir senha'),
      ('Confirmar meu e-mail', 'Confirmar e-mail'),
    ]) {
      await tester.ensureVisible(find.text('Precisa de ajuda?'));
      await tester.tap(find.text('Precisa de ajuda?'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(link));
      await tester.pumpAndSettle();
      expect(find.text(titulo), findsWidgets);
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(find.text('Aceitar convite'));
    await tester.tap(find.text('Aceitar convite'));
    await tester.pumpAndSettle();
    expect(find.text('Aceitar convite'), findsWidgets);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('erros do serviço público têm mensagem recuperável', (
    tester,
  ) async {
    final s = ContaServico(
      cliente: MockClient((_) async => http.Response('', 503)),
    );
    await tester.pumpWidget(MaterialApp(home: TelaRecuperarSenha(servico: s)));
    await tester.enterText(
      find.byKey(const ValueKey('email')),
      'pessoa@example.com',
    );
    await tester.tap(find.text('Enviar instruções'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Serviço indisponível'), findsOneWidget);
    s.dispose();
  });

  testWidgets('alterar senha exige token antes de chamar API', (tester) async {
    var chamadas = 0;
    final s = ContaServico(
      cliente: MockClient((_) async {
        chamadas++;
        return http.Response('', 204);
      }),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: TelaAlterarSenha(servico: s, obterToken: () async => null),
      ),
    );
    await tester.enterText(find.byKey(const ValueKey('senhaAtual')), 'atual');
    await tester.enterText(find.byKey(const ValueKey('novaSenha')), 'nova');
    await tester.tap(find.widgetWithText(FilledButton, 'Alterar senha'));
    await tester.pumpAndSettle();
    expect(chamadas, 0);
    expect(find.textContaining('sessão não permite'), findsOneWidget);
    s.dispose();
  });

  testWidgets('alterar senha autenticada envia somente campos do contrato', (
    tester,
  ) async {
    http.Request? chamada;
    final s = ContaServico(
      cliente: MockClient((req) async {
        chamada = req;
        return http.Response('', 204);
      }),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: TelaAlterarSenha(
          servico: s,
          obterToken: () async => 'token-de-teste',
        ),
      ),
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Alterar senha'));
    await tester.pump();
    expect(find.text('Preencha este campo.'), findsNWidgets(2));
    await tester.enterText(find.byKey(const ValueKey('senhaAtual')), 'atual');
    await tester.enterText(find.byKey(const ValueKey('novaSenha')), 'nova');
    await tester.tap(find.widgetWithText(FilledButton, 'Alterar senha'));
    await tester.pumpAndSettle();
    expect(chamada!.url.path, '/v1/conta/senha');
    expect(chamada!.headers['Authorization'], 'Bearer token-de-teste');
    expect(jsonDecode(chamada!.body), {
      'senhaAtual': 'atual',
      'novaSenha': 'nova',
    });
    expect(find.textContaining('Senha alterada.'), findsOneWidget);
    s.dispose();
  });

  for (final (status, mensagem) in [
    (400, 'Dados inválidos'),
    (401, 'sessão não permite'),
    (403, 'sessão não permite'),
    (503, 'Serviço indisponível'),
  ]) {
    testWidgets('alterar senha trata resposta $status sem detalhar a conta', (
      tester,
    ) async {
      final s = ContaServico(
        cliente: MockClient((_) async => http.Response('detalhe', status)),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: TelaAlterarSenha(servico: s, obterToken: () async => 'token'),
        ),
      );
      await tester.enterText(find.byKey(const ValueKey('senhaAtual')), 'atual');
      await tester.enterText(find.byKey(const ValueKey('novaSenha')), 'nova');
      await tester.tap(find.widgetWithText(FilledButton, 'Alterar senha'));
      await tester.pumpAndSettle();
      expect(find.textContaining(mensagem), findsOneWidget);
      expect(find.textContaining('detalhe'), findsNothing);
      expect(find.textContaining('Senha alterada.'), findsNothing);
      s.dispose();
    });
  }

  testWidgets('perfil indisponível apresenta opção de tentar novamente', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: TelaPerfil(
          servico: PerfilTeste(null),
          aoAlterarSenha: () {},
          aoSair: () async {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Não foi possível carregar o perfil.'), findsOneWidget);
    expect(find.text('Tentar novamente'), findsOneWidget);
  });

  testWidgets('perfil exibe dados e solicita confirmação de logout', (
    tester,
  ) async {
    var saiu = false;
    await tester.pumpWidget(
      MaterialApp(
        home: TelaPerfil(
          servico: PerfilTeste(
            const PerfilDto(
              id: 'id',
              email: 'pessoa@example.com',
              emailConfirmado: true,
            ),
          ),
          aoAlterarSenha: () {},
          aoSair: () async {
            saiu = true;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('pessoa@example.com'), findsOneWidget);
    await tester.tap(find.text('Sair da conta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(saiu, false);
    await tester.tap(find.text('Sair da conta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sair'));
    await tester.pumpAndSettle();
    expect(saiu, true);
  });

  testWidgets('sessão expirada oferece acesso e preserva dados', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: TelaSessaoExpirada()));
    expect(
      find.textContaining('Seus dados locais permanecem preservados'),
      findsOneWidget,
    );
    expect(find.text('Acessar conta'), findsOneWidget);
  });

  test('cliente rejeita origem insegura', () {
    expect(
      () => ContaServico(api: Uri.parse('http://localhost')),
      throwsArgumentError,
    );
  });
}
