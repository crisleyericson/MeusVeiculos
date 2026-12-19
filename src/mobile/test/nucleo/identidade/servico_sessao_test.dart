import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/nucleo/identidade/configuracao_ambiente.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ServicoSessao e ArmazenamentoTokens', () {
    test('configuracao ambiente desenvolvimento possui valores corretos', () {
      final env = ConfiguracaoAmbiente.desenvolvimento;
      expect(env.issuer, equals('https://localhost:7443/'));
      expect(env.clientId, equals('meusveiculos-mobile-dev'));
      expect(env.redirectUrl, isEmpty);
      expect(env.permiteAutenticacao, isFalse);
      expect(env.discoveryUrl.toString(), equals('https://localhost:7443/.well-known/openid-configuration'));
    });
    test('rejeita callback customizado e issuer HTTP', () {
      const inseguro = ConfiguracaoAmbiente(
        issuer: 'http://localhost/', clientId: 'teste',
        redirectUrl: 'com.meusveiculos://oauth', scopes: ['openid'],
      );
      expect(inseguro.permiteAutenticacao, isFalse);
    });
    test('rejeita issuer HTTP mesmo com callback HTTPS', () {
      const ambiente = ConfiguracaoAmbiente(
        issuer: 'http://localhost/', clientId: 'teste',
        redirectUrl: 'https://callback.invalid/oidc', scopes: ['openid'],
      );
      expect(ambiente.permiteAutenticacao, isFalse);
    });
    test('rejeita callback customizado mesmo com issuer HTTPS', () {
      const ambiente = ConfiguracaoAmbiente(
        issuer: 'https://localhost/', clientId: 'teste',
        redirectUrl: 'com.meusveiculos://oauth', scopes: ['openid'],
      );
      expect(ambiente.permiteAutenticacao, isFalse);
    });
  });
}
