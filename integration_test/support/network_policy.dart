import 'dart:io';

/// Lancada quando qualquer codigo tenta usar o `HttpClient` de `dart:io`
/// enquanto a politica de rede do teste esta instalada.
class NetworkAccessAttempted implements Exception {
  NetworkAccessAttempted(this.descricao);

  final String descricao;

  @override
  String toString() => 'NetworkAccessAttempted: $descricao';
}

/// Politica de teste: falha e registra qualquer uso do `HttpClient`.
///
/// Cobertura best-effort: intercepta apenas o mecanismo HTTP padrao de
/// `dart:io`. Nao cobre sockets brutos nem platform channels nativos de
/// rede; por isso e complementada por verificacao manual com a rede do SO
/// desligada.
class NetworkPolicy {
  NetworkPolicy._();

  static final List<String> attempts = <String>[];

  static void installFailOnNetworkAttempt() {
    attempts.clear();
    HttpOverrides.global = _BloqueioDeRede();
  }

  static void uninstall() => HttpOverrides.global = null;
}

class _BloqueioDeRede extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _ClienteBloqueado();
}

// Qualquer chamada (open, get, getUrl, ...) e registrada e rejeitada.
class _ClienteBloqueado implements HttpClient {
  @override
  dynamic noSuchMethod(Invocation invocation) {
    final nome = invocation.memberName.toString();
    // Ajustes de configuracao (timeouts, close...) nao constituem requisicao.
    if (invocation.isSetter || nome.contains('close')) return null;
    NetworkPolicy.attempts.add(nome);
    throw NetworkAccessAttempted(nome);
  }
}
