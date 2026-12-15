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
    this.placaNormalizada,
  });

  final String id;
  final bool ativo;
  final bool principal;
  final String? apelido;
  final String? marca;
  final String? modelo;
  final int? ano;
  final int? odometroInicialKm;
  final String? placaNormalizada;
}
