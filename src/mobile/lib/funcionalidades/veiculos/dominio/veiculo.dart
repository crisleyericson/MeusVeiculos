/// Veiculo da garagem, sem qualquer dependencia de persistencia.
///
/// O [id] e opaco (D-02): nao deve ser exibido nem interpretado pela
/// interface. Os demais campos de cadastro pertencem a fases futuras.
class Veiculo {
  const Veiculo({
    required this.id,
    required this.ativo,
    required this.principal,
  });

  String? get apelido => '';

  final String id;
  final bool ativo;
  final bool principal;
}
