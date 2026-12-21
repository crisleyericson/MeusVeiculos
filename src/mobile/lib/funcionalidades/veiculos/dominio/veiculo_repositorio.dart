import 'registros.dart';
import 'veiculo.dart';
import 'veiculo_regras.dart';

/// Dados validados e normalizados para um novo veículo.
class CadastroVeiculo {
  CadastroVeiculo({
    required String apelido,
    required String marca,
    required String modelo,
    required this.ano,
    required this.odometroInicialKm,
    String? placaNormalizada,
    this.tipo,
    this.combustiveis = const {},
    this.capacidadeTanqueMl,
    this.capacidadeGnvMilesimosM3,
  }) : placaNormalizada = VeiculoRegras.normalizarPlaca(placaNormalizada ?? ''),
       apelido = apelido.trim(),
       marca = marca.trim(),
       modelo = modelo.trim() {
    final erros = {
      'apelido': VeiculoRegras.textoObrigatorio(apelido, 'apelido'),
      'marca': VeiculoRegras.textoObrigatorio(marca, 'marca'),
      'modelo': VeiculoRegras.textoObrigatorio(modelo, 'modelo'),
      'ano': VeiculoRegras.ano(ano.toString()),
      'odometroInicialKm': VeiculoRegras.odometro(odometroInicialKm.toString()),
      'placaNormalizada': VeiculoRegras.placa(this.placaNormalizada ?? ''),
    }..removeWhere((_, valor) => valor == null);
    if (erros.isNotEmpty) {
      throw CadastroVeiculoInvalido(erros.cast<String, String>());
    }
  }

  final String apelido;
  final String marca;
  final String modelo;
  final int ano;
  final int odometroInicialKm;
  final String? placaNormalizada;

  /// Nulo mantém o tipo e as capacidades já gravados.
  final TipoVeiculo? tipo;

  /// Vazio mantém os combustíveis já gravados.
  final Set<Combustivel> combustiveis;
  final int? capacidadeTanqueMl;
  final int? capacidadeGnvMilesimosM3;
}

class CadastroVeiculoInvalido implements Exception {
  CadastroVeiculoInvalido(this.erros);
  final Map<String, String> erros;
}

class PlacaDuplicada implements Exception {}

/// Contrato de acesso aos veiculos da garagem.
///
/// A interface do aplicativo depende somente deste contrato.
abstract interface class VeiculoRepositorio {
  /// Lista os veiculos ativos da garagem. Garagem sem veiculos devolve
  /// lista vazia; qualquer falha de leitura deve ser sinalizada por
  /// excecao, nunca por lista vazia.
  Future<List<Veiculo>> listarAtivos();

  Future<String> cadastrar(CadastroVeiculo cadastro);

  Future<void> atualizar(String id, CadastroVeiculo cadastro);

  Future<void> definirPrincipal(String id);

  Future<List<Veiculo>> listarInativos();

  Future<void> inativar(String id);

  Future<void> recuperar(String id);
}
