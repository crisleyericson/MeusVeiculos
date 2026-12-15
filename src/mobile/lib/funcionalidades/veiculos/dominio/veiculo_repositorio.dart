import 'veiculo.dart';

/// Contrato de acesso aos veiculos da garagem.
///
/// A interface do aplicativo depende somente deste contrato; o adaptador
/// local (Drift/SQLite) fica em `dados/` e pode ser substituido ou
/// complementado por uma API no futuro.
abstract interface class VeiculoRepositorio {
  /// Lista os veiculos ativos da garagem. Garagem sem veiculos devolve
  /// lista vazia; qualquer falha de leitura deve ser sinalizada por
  /// excecao, nunca por lista vazia.
  Future<List<Veiculo>> listarAtivos();
}
