/// Tipos e registros de odômetro, combustível, abastecimento e posto,
/// independentes de persistência.
library;

enum TipoVeiculo {
  carro('Carro'),
  motocicleta('Motocicleta');

  const TipoVeiculo(this.rotulo);
  final String rotulo;

  static TipoVeiculo? porNome(String? nome) =>
      values.where((t) => t.name == nome).firstOrNull;
}

enum Combustivel {
  gasolinaComum('Gasolina comum'),
  gasolinaAditivada('Gasolina aditivada'),
  gasolinaPremium('Gasolina premium'),
  etanol('Etanol'),
  dieselComum('Diesel comum'),
  dieselS10('Diesel S10'),
  gnv('GNV');

  const Combustivel(this.rotulo);
  final String rotulo;

  /// GNV é medido em m³; os demais, em litros.
  String get unidade => this == gnv ? 'm³' : 'L';

  static Combustivel? porNome(String? nome) =>
      values.where((c) => c.name == nome).firstOrNull;
}

enum OrigemLeitura {
  inicial('Odômetro inicial'),
  avulsa('Leitura avulsa'),
  abastecimento('Abastecimento');

  const OrigemLeitura(this.rotulo);
  final String rotulo;
}

class Leitura {
  const Leitura({
    required this.id,
    required this.dataHora,
    required this.km,
    required this.origem,
    this.motivoCorrecao,
    this.observacao,
  });

  final String id;
  final DateTime dataHora;
  final int km;
  final OrigemLeitura origem;
  final String? motivoCorrecao;
  final String? observacao;
}

/// Dados de um abastecimento. Quantidade e preço em milésimos e total em
/// centavos: nenhum valor passa por ponto flutuante (RN-07).
class DadosAbastecimento {
  const DadosAbastecimento({
    required this.dataHora,
    required this.km,
    required this.combustivel,
    required this.quantidadeMilesimos,
    required this.precoMilesimos,
    required this.totalCentavos,
    required this.tanqueCheio,
    this.esqueceuAnterior = false,
    this.postoId,
    this.observacao,
    this.motivoCorrecao,
  });

  final DateTime dataHora;
  final int km;
  final Combustivel combustivel;
  final int quantidadeMilesimos;
  final int precoMilesimos;
  final int totalCentavos;
  final bool tanqueCheio;

  /// O abastecimento anterior não foi registrado: o intervalo não vale.
  final bool esqueceuAnterior;
  final String? postoId;
  final String? observacao;

  /// Preenchido somente quando a leitura é uma correção explícita.
  final String? motivoCorrecao;
}

class Abastecimento extends DadosAbastecimento {
  const Abastecimento({
    required this.id,
    required this.veiculoId,
    this.posto,
    required super.dataHora,
    required super.km,
    required super.combustivel,
    required super.quantidadeMilesimos,
    required super.precoMilesimos,
    required super.totalCentavos,
    required super.tanqueCheio,
    super.esqueceuAnterior,
    super.postoId,
    super.observacao,
    super.motivoCorrecao,
  });

  final String id;
  final String veiculoId;

  /// Nome atual do posto.
  final String? posto;
}

class Posto {
  const Posto({
    required this.id,
    required this.nome,
    this.bandeira,
    this.cidade,
  });

  final String id;
  final String nome;
  final String? bandeira;
  final String? cidade;
}

/// Leitura menor que a anterior ou maior que a posterior (RF-10, RN-02).
class OdometroRecusado implements Exception {
  const OdometroRecusado({this.minimo, this.maximo});
  final int? minimo;
  final int? maximo;
}

/// Regra não atendida; a mensagem pode ser exibida.
class RegistroInvalido implements Exception {
  const RegistroInvalido(this.mensagem);
  final String mensagem;
}

class PostoDuplicado implements Exception {
  const PostoDuplicado(this.existente);
  final Posto existente;
}
