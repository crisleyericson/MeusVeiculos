/// Manutenções do veículo, independentes de persistência. Valores em centavos
/// inteiros (RN-07).
library;

enum TipoManutencao {
  preventiva('Preventiva'),
  corretiva('Corretiva');

  const TipoManutencao(this.rotulo);
  final String rotulo;

  static TipoManutencao? porNome(String? nome) =>
      values.where((t) => t.name == nome).firstOrNull;
}

enum CategoriaManutencao {
  oleo('Óleo e lubrificantes'),
  filtros('Filtros'),
  pneus('Pneus'),
  freios('Freios'),
  bateria('Bateria'),
  transmissao('Transmissão e relação'),
  suspensao('Suspensão'),
  revisao('Revisão'),
  eletrica('Elétrica'),
  arrefecimento('Arrefecimento'),
  funilaria('Funilaria'),
  escapamento('Escapamento'),
  outros('Outros');

  const CategoriaManutencao(this.rotulo);
  final String rotulo;

  static CategoriaManutencao? porNome(String? nome) =>
      values.where((c) => c.name == nome).firstOrNull;
}

/// Diferença tolerada entre peças + mão de obra e o total (R$ 0,05).
const toleranciaManutencaoCentavos = 5;

class DadosManutencao {
  const DadosManutencao({
    required this.dataHora,
    required this.km,
    required this.tipo,
    required this.categoria,
    required this.totalCentavos,
    this.descricao,
    this.pecasCentavos,
    this.maoDeObraCentavos,
    this.oficina,
    this.observacao,
    this.motivoCorrecao,
  });

  final DateTime dataHora;
  final int km;
  final TipoManutencao tipo;
  final CategoriaManutencao categoria;

  /// Zero é serviço sem custo.
  final int totalCentavos;
  final String? descricao;
  final int? pecasCentavos;
  final int? maoDeObraCentavos;
  final String? oficina;
  final String? observacao;

  /// Preenchido somente quando a leitura é uma correção explícita.
  final String? motivoCorrecao;

  /// Peças + mão de obra, quando ao menos um foi informado.
  int? get somaCentavos => pecasCentavos == null && maoDeObraCentavos == null
      ? null
      : (pecasCentavos ?? 0) + (maoDeObraCentavos ?? 0);

  bool get divergente =>
      totalDivergente(pecasCentavos, maoDeObraCentavos, totalCentavos);
}

/// Aviso não bloqueante: soma e total diferem em mais de R$ 0,05.
bool totalDivergente(int? pecas, int? maoDeObra, int? total) {
  if (total == null || (pecas == null && maoDeObra == null)) return false;
  return ((pecas ?? 0) + (maoDeObra ?? 0) - total).abs() >
      toleranciaManutencaoCentavos;
}

class Manutencao extends DadosManutencao {
  const Manutencao({
    required this.id,
    required this.veiculoId,
    required super.dataHora,
    required super.km,
    required super.tipo,
    required super.categoria,
    required super.totalCentavos,
    super.descricao,
    super.pecasCentavos,
    super.maoDeObraCentavos,
    super.oficina,
    super.observacao,
    super.motivoCorrecao,
  });

  final String id;
  final String veiculoId;

  /// Título curto: a descrição, ou a categoria quando não há.
  String get titulo {
    final d = descricao?.trim() ?? '';
    return d.isEmpty ? categoria.rotulo : d;
  }
}
