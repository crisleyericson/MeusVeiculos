import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/nucleo/identidade/configuracao_ambiente.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Production', () {
    ConfiguracaoAmbiente producao({
      String issuer = 'https://api.exemplo.com.br/',
      String clientId = 'meusveiculos-mobile',
      String redirectUrl = 'https://auth.exemplo.com.br/mobile/callback',
    }) => ConfiguracaoAmbiente(
      issuer: issuer,
      clientId: clientId,
      redirectUrl: redirectUrl,
      scopes: const ['openid', 'offline_access'],
    );

    test('sem valores de build falha fechado', () {
      expect(ConfiguracaoAmbiente.producao.permiteAutenticacao, isFalse);
    });
    test('aceita conjunto completo e próprio', () {
      expect(ConfiguracaoAmbiente.producaoValida(producao()), isTrue);
    });
    test('não aceita valores que não vieram do build', () {
      expect(producao().permiteAutenticacao, isFalse);
    });
    test('rejeita incompleta ou cruzada', () {
      final staging = ConfiguracaoAmbiente.staging;
      for (final invalida in [
        producao(issuer: ''),
        producao(clientId: ''),
        producao(redirectUrl: ''),
        producao(issuer: 'http://api.exemplo.com.br/'),
        producao(issuer: 'https://api.exemplo.com.br/base/'),
        producao(issuer: 'https://localhost:7443/'),
        producao(issuer: staging.issuer),
        producao(redirectUrl: staging.redirectUrl),
        producao(clientId: staging.clientId),
        producao(redirectUrl: 'https://auth.exemplo.com.br/'),
        producao(redirectUrl: ConfiguracaoAmbiente.desenvolvimento.redirectUrl),
        producao(clientId: ConfiguracaoAmbiente.desenvolvimento.clientId),
      ]) {
        expect(
          ConfiguracaoAmbiente.producaoValida(invalida),
          isFalse,
          reason: '${invalida.issuer} ${invalida.redirectUrl}',
        );
      }
    });
  });

  group('ServicoSessao e ArmazenamentoTokens', () {
    test('configuracao ambiente desenvolvimento possui valores corretos', () {
      final env = ConfiguracaoAmbiente.desenvolvimento;
      expect(env.issuer, equals('https://localhost:7443/'));
      expect(env.clientId, equals('meusveiculos-mobile-local'));
      expect(
        env.redirectUrl,
        'com.meusveiculos.local:/oauth2redirect',
      );
      expect(env.scopes, ['openid', 'offline_access']);
      expect(env.permiteAutenticacao, isTrue);
      expect(
        env.discoveryUrl.toString(),
        equals('https://localhost:7443/.well-known/openid-configuration'),
      );
    });
    test('Development e Staging não compartilham cliente nem redirect', () {
      const dev = ConfiguracaoAmbiente.desenvolvimento;
      const staging = ConfiguracaoAmbiente.staging;
      expect(dev.issuer, isNot(staging.issuer));
      expect(dev.clientId, isNot(staging.clientId));
      expect(dev.redirectUrl, isNot(staging.redirectUrl));
      // O retorno de Development fica no aparelho: nenhum servidor o recebe.
      expect(Uri.parse(dev.redirectUrl).hasAuthority, isFalse);
    });
    test('rejeita configuração cruzada entre Development e Staging', () {
      const dev = ConfiguracaoAmbiente.desenvolvimento;
      const staging = ConfiguracaoAmbiente.staging;
      for (final (base, outro) in [(dev, staging), (staging, dev)]) {
        for (final cruzada in [
          ConfiguracaoAmbiente(
            issuer: base.issuer,
            clientId: base.clientId,
            redirectUrl: outro.redirectUrl,
            scopes: base.scopes,
          ),
          ConfiguracaoAmbiente(
            issuer: base.issuer,
            clientId: outro.clientId,
            redirectUrl: base.redirectUrl,
            scopes: base.scopes,
          ),
        ]) {
          expect(cruzada.permiteAutenticacao, isFalse);
        }
      }
    });
    test('rejeita callback customizado e issuer HTTP', () {
      const inseguro = ConfiguracaoAmbiente(
        issuer: 'http://localhost/',
        clientId: 'teste',
        redirectUrl: 'com.meusveiculos://oauth',
        scopes: ['openid'],
      );
      expect(inseguro.permiteAutenticacao, isFalse);
    });
    test('rejeita issuer HTTP mesmo com callback HTTPS', () {
      const ambiente = ConfiguracaoAmbiente(
        issuer: 'http://localhost/',
        clientId: 'teste',
        redirectUrl: 'https://callback.invalid/oidc',
        scopes: ['openid'],
      );
      expect(ambiente.permiteAutenticacao, isFalse);
    });
    test('rejeita callback customizado mesmo com issuer HTTPS', () {
      const ambiente = ConfiguracaoAmbiente(
        issuer: 'https://localhost/',
        clientId: 'teste',
        redirectUrl: 'com.meusveiculos://oauth',
        scopes: ['openid'],
      );
      expect(ambiente.permiteAutenticacao, isFalse);
    });
  });
}
