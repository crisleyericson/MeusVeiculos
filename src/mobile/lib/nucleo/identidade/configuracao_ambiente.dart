/// Configuração OIDC parametrizada para o aplicativo mobile (Development / Production).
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

  Uri get discoveryUrl => Uri.parse('$issuer.well-known/openid-configuration');

  bool get permiteAutenticacao {
    final emissor = Uri.tryParse(issuer);
    final retorno = Uri.tryParse(redirectUrl);
    bool httpsValido(Uri? uri) =>
        uri != null && uri.scheme == 'https' && uri.host.isNotEmpty &&
        uri.userInfo.isEmpty && !uri.hasFragment;
    return httpsValido(emissor) && httpsValido(retorno) &&
        retorno!.path.isNotEmpty && clientId.trim().isNotEmpty &&
        scopes.contains('openid');
  }

  static const desenvolvimento = ConfiguracaoAmbiente(
    issuer: 'https://localhost:7443/',
    clientId: 'meusveiculos-mobile-dev',
    redirectUrl: '',
    scopes: ['openid', 'profile', 'email', 'offline_access', 'api'],
  );
}
