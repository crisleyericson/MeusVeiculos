import 'registros.dart';

/// Veículo da garagem, independente de persistência.
class Veiculo {
  const Veiculo({
    required this.id,
    required this.ativo,
    required this.principal,
    this.apelido,
    this.marca,
    this.modelo,
    this.ano,
    this.odometroInicialKm,
    this.dataLeituraInicial,
    this.placaNormalizada,
    this.tipo,
    this.combustiveis = const {},
    this.capacidadeTanqueMl,
    this.capacidadeGnvMilesimosM3,
    this.odometroAtualKm,
  });

  final String id;
  final bool ativo;
  final bool principal;
  final String? apelido;
  final String? marca;
  final String? modelo;
  final int? ano;
  final int? odometroInicialKm;

  /// Data da leitura inicial, independente da data de cadastro.
  final DateTime? dataLeituraInicial;
  final String? placaNormalizada;
  final TipoVeiculo? tipo;
  final Set<Combustivel> combustiveis;
  final int? capacidadeTanqueMl;
  final int? capacidadeGnvMilesimosM3;

  /// Leitura válida mais recente por data.
  final int? odometroAtualKm;
}
