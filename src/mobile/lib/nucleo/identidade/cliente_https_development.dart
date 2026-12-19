import 'dart:io';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

/// Cliente isolado do ambiente local. Nunca é utilizado pelo ponto de entrada padrão.
class ClienteHttpsDevelopment extends http.BaseClient {
  ClienteHttpsDevelopment({Future<Uint8List> Function()? carregarCertificado})
    : _carregarCertificado = carregarCertificado ?? _certificadoNativo;

  final Future<Uint8List> Function() _carregarCertificado;
  Future<http.Client>? _cliente;
  bool _fechado = false;

  static Future<Uint8List> _certificadoNativo() async {
    final bytes = await const MethodChannel('meusveiculos/dev_certificate')
        .invokeMethod<Uint8List>('certificate');
    if (bytes == null || bytes.isEmpty) {
      throw StateError('Certificado indisponível');
    }
    return bytes;
  }

  Future<http.Client> _criarCliente() async {
    final bytes = await _carregarCertificado();
    if (_fechado) throw StateError('Cliente fechado');
    final contexto = SecurityContext(withTrustedRoots: false)
      ..setTrustedCertificatesBytes(bytes);
    return IOClient(HttpClient(context: contexto));
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final uri = request.url;
    if (_fechado ||
        uri.scheme != 'https' ||
        uri.host != 'localhost' ||
        uri.port != 7443 ||
        uri.userInfo.isNotEmpty) {
      throw ArgumentError('Origem Development não permitida');
    }
    request.followRedirects = false;
    final cliente = await (_cliente ??= _criarCliente());
    return cliente.send(request);
  }

  @override
  void close() {
    _fechado = true;
    _cliente?.then((cliente) => cliente.close(), onError: (_) {});
    super.close();
  }
}
