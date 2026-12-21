import 'dart:convert';

import 'configuracao_ambiente.dart';

/// Propriedade dos dados: sempre o par issuer + subject, nunca o e-mail.
class Identidade {
  const Identidade(this.issuer, this.subject);

  final String issuer;
  final String subject;

  /// Lê o ID token recebido diretamente do endpoint de token por TLS. Nonce e
  /// PKCE são conferidos pelo AppAuth; aqui se exige a correspondência com o
  /// ambiente atual.
  static Identidade? doIdToken(String? idToken, ConfiguracaoAmbiente ambiente) {
    final partes = idToken?.split('.');
    if (partes == null || partes.length != 3) return null;
    try {
      final dados = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(partes[1]))),
      );
      if (dados is! Map<String, dynamic>) return null;
      final sub = dados['sub'];
      final aud = dados['aud'];
      final exp = dados['exp'];
      if (dados['iss'] != ambiente.issuer ||
          sub is! String ||
          sub.isEmpty ||
          !(aud == ambiente.clientId ||
              (aud is List && aud.contains(ambiente.clientId))) ||
          exp is! num ||
          exp * 1000 <= DateTime.now().millisecondsSinceEpoch) {
        return null;
      }
      return Identidade(ambiente.issuer, sub);
    } on FormatException {
      return null;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is Identidade && other.issuer == issuer && other.subject == subject;

  @override
  int get hashCode => Object.hash(issuer, subject);
}
