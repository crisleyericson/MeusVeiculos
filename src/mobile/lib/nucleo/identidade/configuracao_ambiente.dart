/// Configuração OIDC parametrizada para o aplicativo mobile
/// (Development, Staging e Production).
class ConfiguracaoAmbiente {
  const ConfiguracaoAmbiente({
    required this.issuer,
    required this.clientId,
    required this.redirectUrl,
    required this.scopes,
  });

  final String issuer;
  final String clientId;
  final String redirectUrl;
  final List<String> scopes;

  /// A API é servida pelo próprio issuer.
  Uri get apiUrl => Uri.parse(issuer).replace(path: '');

  Uri get discoveryUrl => Uri.parse('$issuer.well-known/openid-configuration');

  /// Somente conjuntos conhecidos: impede misturar valores entre ambientes.
  bool get permiteAutenticacao {
    if (!_completa(this)) return false;
    if (_mesmosValores(desenvolvimento) || _mesmosValores(staging)) return true;
    // Production vem do build e não pode reaproveitar outro ambiente.
    return _mesmosValores(producao) && producaoValida(this);
  }

  bool _mesmosValores(ConfiguracaoAmbiente a) =>
      a.issuer == issuer &&
      a.clientId == clientId &&
      a.redirectUrl == redirectUrl;

  static bool _httpsValido(Uri? uri) =>
      uri != null &&
      uri.scheme == 'https' &&
      uri.host.isNotEmpty &&
      uri.userInfo.isEmpty &&
      !uri.hasQuery &&
      !uri.hasFragment;

  static bool _completa(ConfiguracaoAmbiente a) {
    final retorno = Uri.tryParse(a.redirectUrl);
    final retornoValido =
        a.redirectUrl == _retornoDesenvolvimento ||
        (_httpsValido(retorno) && retorno!.path.length > 1);
    return _httpsValido(Uri.tryParse(a.issuer)) &&
        retornoValido &&
        a.clientId.trim().isNotEmpty &&
        a.scopes.contains('openid');
  }

  /// Regras de uma configuração de Production: completa, com issuer na raiz de
  /// um domínio público e sem reaproveitar Development ou Staging.
  static bool producaoValida(ConfiguracaoAmbiente a) {
    if (!_completa(a)) return false;
    final emissor = Uri.parse(a.issuer);
    final retorno = Uri.parse(a.redirectUrl);
    final outros = [desenvolvimento, staging];
    bool hostProibido(String host) =>
        host == 'localhost' ||
        host == '127.0.0.1' ||
        host.endsWith('.invalid') ||
        outros.any(
          (o) =>
              host == Uri.parse(o.issuer).host ||
              host == Uri.parse(o.redirectUrl).host,
        );
    return retorno.scheme == 'https' &&
        emissor.path == '/' &&
        !hostProibido(emissor.host) &&
        !hostProibido(retorno.host) &&
        outros.every((o) => o.clientId != a.clientId);
  }

  /// Esquema privado do pacote `.local`: o Android não verifica App Link em
  /// localhost, e assim o código local nunca é enviado a outro servidor.
  static const _retornoDesenvolvimento =
      'com.meusveiculos.local:/oauth2redirect';

  static const desenvolvimento = ConfiguracaoAmbiente(
    issuer: 'https://localhost:7443/',
    clientId: 'meusveiculos-mobile-local',
    redirectUrl: _retornoDesenvolvimento,
    scopes: ['openid', 'offline_access'],
  );

  static const staging = ConfiguracaoAmbiente(
    issuer: 'https://meusveiculos-api.srv1921690.hstgr.cloud/',
    clientId: 'meusveiculos-mobile-dev',
    redirectUrl:
        'https://meusveiculos-auth.srv1921690.hstgr.cloud/mobile/callback',
    scopes: ['openid', 'offline_access'],
  );

  /// Sem domínio aprovado no repositório: os valores chegam por `--dart-define`.
  static const producao = ConfiguracaoAmbiente(
    issuer: String.fromEnvironment('MV_ISSUER'),
    clientId: String.fromEnvironment('MV_CLIENT_ID'),
    redirectUrl: String.fromEnvironment('MV_REDIRECT_URL'),
    scopes: ['openid', 'offline_access'],
  );
}
