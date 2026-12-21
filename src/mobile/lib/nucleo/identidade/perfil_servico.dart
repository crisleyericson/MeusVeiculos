import 'dart:convert';

import 'cliente_http_autenticado.dart';

class PerfilDto {
  const PerfilDto({
    required this.id,
    required this.email,
    required this.emailConfirmado,
  });

  final String id;
  final String email;
  final bool emailConfirmado;

  factory PerfilDto.fromJson(Map<String, dynamic> json) {
    return PerfilDto(
      id: json['id'] as String,
      email: json['email'] as String,
      emailConfirmado: json['emailConfirmado'] as bool,
    );
  }
}

/// Serviço para consultar o perfil autenticado na API (`GET /v1/conta/perfil`).
class PerfilServico {
  PerfilServico({
    required this._clienteHttp,
    String? baseUrl,
    this.subjectEsperado,
  }) : _baseUrl = baseUrl ?? 'https://localhost:7443';

  final ClienteHttpAutenticado _clienteHttp;
  final String _baseUrl;

  /// Subject da sessão atual; um perfil de outra identidade é recusado.
  final String? Function()? subjectEsperado;

  Future<PerfilDto?> buscarPerfil() async {
    try {
      final resposta = await _clienteHttp.get(
        Uri.parse('$_baseUrl/v1/conta/perfil'),
      );
      if (resposta.statusCode == 200) {
        final jsonMap = jsonDecode(resposta.body) as Map<String, dynamic>;
        final perfil = PerfilDto.fromJson(jsonMap);
        final esperado = subjectEsperado;
        if (esperado != null &&
            perfil.id.toLowerCase() != esperado()?.toLowerCase()) {
          return null;
        }
        return perfil;
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
