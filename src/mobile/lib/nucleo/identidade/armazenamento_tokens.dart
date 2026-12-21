import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Armazena tokens e metadados de sessão em armazenamento seguro nativo.
class ArmazenamentoTokens {
  const ArmazenamentoTokens({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const _chave = 'meus_veiculos_sessao_v1';
  static const _legadas = [
    'meus_veiculos_access_token',
    'meus_veiculos_refresh_token',
    'meus_veiculos_id_token',
    'meus_veiculos_expiracao',
    'meus_veiculos_email_perfil',
  ];

  Future<void> salvar({
    required String accessToken,
    required String? refreshToken,
    required String? idToken,
    required DateTimeOffset? expiracao,
    required String? email,
    String? issuer,
    String? subject,
  }) async {
    if (accessToken.isEmpty) throw ArgumentError('Token de acesso vazio');
    await _storage.write(
      key: _chave,
      value: jsonEncode({
        'versao': 1,
        'accessToken': accessToken,
        'refreshToken': refreshToken,
        'idToken': idToken,
        'expiracao': expiracao?.toIso8601String(),
        'email': email,
        'issuer': issuer,
        'subject': subject,
      }),
    );
  }

  Future<Map<String, dynamic>?> _ler() async {
    final texto = await _storage.read(key: _chave);
    if (texto == null) return null;
    try {
      final valor = jsonDecode(texto);
      if (valor is! Map<String, dynamic> ||
          valor['versao'] != 1 ||
          valor['accessToken'] is! String ||
          (valor['accessToken'] as String).isEmpty ||
          [
            'refreshToken',
            'idToken',
            'expiracao',
            'email',
            'issuer',
            'subject',
          ].any((k) => valor[k] != null && valor[k] is! String) ||
          (valor['expiracao'] != null &&
              DateTime.tryParse(valor['expiracao'] as String) == null)) {
        return null;
      }
      return valor;
    } on FormatException {
      return null;
    }
  }

  Future<String?> lerAccessToken() async =>
      (await _ler())?['accessToken'] as String?;
  Future<String?> lerRefreshToken() async =>
      (await _ler())?['refreshToken'] as String?;
  Future<String?> lerIdToken() async => (await _ler())?['idToken'] as String?;
  Future<String?> lerEmail() async => (await _ler())?['email'] as String?;

  Future<(String, String)?> lerIdentidade() async {
    final registro = await _ler();
    final issuer = registro?['issuer'] as String?;
    final subject = registro?['subject'] as String?;
    if (issuer == null || subject == null || subject.isEmpty) return null;
    return (issuer, subject);
  }

  /// Decisão "vincular depois", por conta. Sobrevive ao logout.
  String _chaveAdiado(String issuer, String subject) =>
      'meus_veiculos_legado_adiado:${jsonEncode([issuer, subject])}';

  Future<bool> vinculoAdiado(String issuer, String subject) async =>
      await _storage.read(key: _chaveAdiado(issuer, subject)) != null;

  Future<void> adiarVinculo(String issuer, String subject) =>
      _storage.write(key: _chaveAdiado(issuer, subject), value: '1');

  Future<DateTimeOffset?> lerExpiracao() async {
    final valor = (await _ler())?['expiracao'] as String?;
    if (valor == null) return null;
    try {
      return DateTimeOffset.parse(valor);
    } catch (_) {
      return null;
    }
  }

  Future<void> limpar() async {
    await _storage.delete(key: _chave);
    for (final chave in _legadas) {
      await _storage.delete(key: chave);
    }
  }
}

/// Representação leve compatível com DateTimeOffset para Dart.
class DateTimeOffset {
  const DateTimeOffset(this.dateTime, this.offset);

  final DateTime dateTime;
  final Duration offset;

  static DateTimeOffset now() {
    final now = DateTime.now();
    return DateTimeOffset(now.toUtc(), now.timeZoneOffset);
  }

  static DateTimeOffset? parse(String value) {
    try {
      final dt = DateTime.parse(value);
      return DateTimeOffset(dt.toUtc(), Duration.zero);
    } catch (_) {
      return null;
    }
  }

  String toIso8601String() => dateTime.toIso8601String();

  bool get isExpired {
    return DateTime.now().toUtc().isAfter(dateTime);
  }
}
