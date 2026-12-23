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
  abastecimento('Abastecimento'),
  manutencao('Manutenção'),
  // Sempre ao final: a origem é persistida pelo nome, mas a ordem é contrato.
  despesa('Despesa');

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
///
/// Traz as leituras que entram em conflito, para a mensagem e o diálogo, e a
/// data sugerida para a leitura inicial quando só ela causa o conflito.
class OdometroRecusado implements Exception {
  const OdometroRecusado({
    this.anterior,
    this.posterior,
    this.km,
    this.dataHora,
    this.sugestaoDataInicial,
  });

  /// Leitura vigente na data informada (a mais recente até ela).
  final Leitura? anterior;

  /// Primeira leitura depois da data informada.
  final Leitura? posterior;

  /// Valor e data recusados.
  final int? km;
  final DateTime? dataHora;

  /// Nova data da leitura inicial que tornaria o lançamento coerente.
  final DateTime? sugestaoDataInicial;

  int? get minimo => anterior?.km;

  /// Uma correção posterior já rompe a sequência: não limita valores antigos.
  int? get maximo => posterior?.motivoCorrecao == null ? posterior?.km : null;
}

/// Início do dia de [data].
DateTime inicioDoDia(DateTime data) =>
    DateTime(data.year, data.month, data.day);

/// Sem correção, a leitura fica entre a anterior e a posterior (D1, D2).
/// [leituras] vem da mais recente para a mais antiga. Devolve nulo se aceita.
OdometroRecusado? avaliarLeitura(
  List<Leitura> leituras,
  int km,
  DateTime dataHora, {
  String? ignorarId,
  bool sugerir = true,
}) {
  final outras = [
    for (final l in leituras)
      if (l.id != ignorarId) l,
  ];
  final anterior = outras
      .where((l) => !l.dataHora.isAfter(dataHora))
      .firstOrNull;
  final posterior = outras
      .where((l) => l.dataHora.isAfter(dataHora))
      .lastOrNull;
  final maximo = posterior?.motivoCorrecao == null ? posterior?.km : null;
  if (!((anterior != null && km < anterior.km) ||
      (maximo != null && km > maximo))) {
    return null;
  }
  DateTime? sugestao;
  final inicial = outras
      .where((l) => l.origem == OrigemLeitura.inicial)
      .firstOrNull;
  if (sugerir &&
      inicial != null &&
      inicial.dataHora.isAfter(dataHora) &&
      km >= inicial.km) {
    // Só a data da inicial atrapalha se, movida para antes, a leitura passa.
    // A inicial passa a anteceder tudo: o novo lançamento e as demais leituras.
    final primeira = outras
        .where((l) => l.id != inicial.id)
        .map((l) => l.dataHora)
        .fold(dataHora, (a, b) => b.isBefore(a) ? b : a);
    final candidata = inicioDoDia(primeira);
    final movida = [
      for (final l in leituras)
        if (l.id == inicial.id)
          Leitura(
            id: l.id,
            dataHora: candidata,
            km: l.km,
            origem: l.origem,
            motivoCorrecao: l.motivoCorrecao,
            observacao: l.observacao,
          )
        else
          l,
    ]..sort((a, b) => b.dataHora.compareTo(a.dataHora));
    if (avaliarLeitura(movida, km, dataHora, sugerir: false) == null &&
        avaliarLeitura(
              movida.where((l) => l.id != inicial.id).toList(),
              inicial.km,
              candidata,
              sugerir: false,
            ) ==
            null) {
      sugestao = candidata;
    }
  }
  return OdometroRecusado(
    anterior: anterior,
    posterior: posterior,
    km: km,
    dataHora: dataHora,
    sugestaoDataInicial: sugestao,
  );
}

/// Já existe um abastecimento igual (veículo, dia, km, combustível e total).
class PossivelDuplicidade implements Exception {
  const PossivelDuplicidade(this.existente);
  final Abastecimento existente;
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
