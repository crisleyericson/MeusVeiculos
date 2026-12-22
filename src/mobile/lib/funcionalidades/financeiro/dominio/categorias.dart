/// Categorias de despesas e receitas, independentes de persistência.
///
/// As categorias iniciais ficam em enum (código); as personalizadas pertencem
/// à conta e são arquivadas, nunca excluídas (decisão F1).
library;

enum TipoLancamento {
  despesa('Despesa'),
  receita('Receita');

  const TipoLancamento(this.rotulo);
  final String rotulo;

  static TipoLancamento? porNome(String? nome) =>
      values.where((t) => t.name == nome).firstOrNull;
}

/// Contrato comum das categorias iniciais e personalizadas.
abstract interface class CategoriaFinanceira {
  TipoLancamento get tipo;
  String get rotulo;

  /// Identificador estável para agrupar, filtrar e comparar.
  String get chave;

  /// A descrição do lançamento é obrigatória ("Outros" em despesas, F5; e
  /// "Outras receitas", F13).
  bool get exigeDescricao;

  /// Ressarcimento de despesa, não receita operacional.
  bool get reembolso;

  bool get personalizada;

  /// Arquivada: continua válida nos registros existentes, mas não pode ser
  /// escolhida em novos lançamentos.
  bool get arquivada;
}

enum CategoriaDespesa implements CategoriaFinanceira {
  ipva('IPVA'),
  licenciamento('Licenciamento'),
  seguro('Seguro'),
  multas('Multas'),
  pedagios('Pedágios'),
  estacionamento('Estacionamento'),
  lavagem('Lavagem e estética'),
  financiamento('Financiamento'),
  documentacao('Documentação'),
  acessorios('Acessórios'),
  outros('Outros');

  const CategoriaDespesa(this.rotulo);

  @override
  final String rotulo;

  @override
  TipoLancamento get tipo => TipoLancamento.despesa;
  @override
  String get chave => 'despesa:$name';
  @override
  bool get exigeDescricao => this == outros;
  @override
  bool get reembolso => false;
  @override
  bool get personalizada => false;
  @override
  bool get arquivada => false;

  static CategoriaDespesa? porNome(String? nome) =>
      values.where((c) => c.name == nome).firstOrNull;
}

enum CategoriaReceita implements CategoriaFinanceira {
  servicos('Prestação de serviços'),
  passageiros('Transporte de passageiros'),
  entregas('Entregas'),
  aluguel('Aluguel'),
  reembolsos('Reembolso', reembolso: true),
  outras('Outras receitas');

  const CategoriaReceita(this.rotulo, {this.reembolso = false});

  @override
  final String rotulo;
  @override
  final bool reembolso;

  @override
  TipoLancamento get tipo => TipoLancamento.receita;
  @override
  String get chave => 'receita:$name';
  @override
  bool get exigeDescricao => this == outras;
  @override
  bool get personalizada => false;
  @override
  bool get arquivada => false;

  static CategoriaReceita? porNome(String? nome) =>
      values.where((c) => c.name == nome).firstOrNull;
}

/// Categoria criada pela pessoa, por conta e por tipo.
class CategoriaPersonalizada implements CategoriaFinanceira {
  const CategoriaPersonalizada({
    required this.id,
    required this.tipo,
    required this.nome,
    this.ativa = true,
  });

  final String id;
  @override
  final TipoLancamento tipo;
  final String nome;
  final bool ativa;

  @override
  String get rotulo => nome;
  @override
  String get chave => 'personalizada:$id';
  @override
  bool get exigeDescricao => false;
  @override
  bool get reembolso => false;
  @override
  bool get personalizada => true;
  @override
  bool get arquivada => !ativa;

  CategoriaPersonalizada copiaCom({String? nome, bool? ativa}) =>
      CategoriaPersonalizada(
        id: id,
        tipo: tipo,
        nome: nome ?? this.nome,
        ativa: ativa ?? this.ativa,
      );
}

/// Categorias iniciais do [tipo], na ordem de exibição.
List<CategoriaFinanceira> categoriasIniciais(TipoLancamento tipo) =>
    tipo == TipoLancamento.despesa
    ? CategoriaDespesa.values
    : CategoriaReceita.values;

/// Categorias que podem ser escolhidas em um novo lançamento: as iniciais e as
/// personalizadas ativas do mesmo tipo. [mantida] é a categoria já gravada no
/// lançamento em edição; permanece mesmo arquivada.
List<CategoriaFinanceira> categoriasSelecionaveis(
  TipoLancamento tipo,
  Iterable<CategoriaPersonalizada> personalizadas, {
  CategoriaFinanceira? mantida,
}) {
  final lista = <CategoriaFinanceira>[
    ...categoriasIniciais(tipo),
    for (final c in personalizadas)
      if (c.tipo == tipo && c.ativa) c,
  ];
  if (mantida != null &&
      mantida.tipo == tipo &&
      !lista.any((c) => c.chave == mantida.chave)) {
    lista.add(mantida);
  }
  return lista;
}

/// Procura por [chave] entre as iniciais e as personalizadas (arquivadas
/// inclusive: o histórico continua mostrando seu nome atual).
CategoriaFinanceira? resolverCategoria(
  String chave,
  Iterable<CategoriaPersonalizada> personalizadas,
) {
  for (final c in <CategoriaFinanceira>[
    ...CategoriaDespesa.values,
    ...CategoriaReceita.values,
    ...personalizadas,
  ]) {
    if (c.chave == chave) return c;
  }
  return null;
}

const _acentos = {
  'á': 'a',
  'à': 'a',
  'â': 'a',
  'ã': 'a',
  'ä': 'a',
  'é': 'e',
  'è': 'e',
  'ê': 'e',
  'ë': 'e',
  'í': 'i',
  'ì': 'i',
  'î': 'i',
  'ï': 'i',
  'ó': 'o',
  'ò': 'o',
  'ô': 'o',
  'õ': 'o',
  'ö': 'o',
  'ú': 'u',
  'ù': 'u',
  'û': 'u',
  'ü': 'u',
  'ç': 'c',
  'ñ': 'n',
};

/// Nome sem espaços sobrando, sem diferença de caixa nem de acento.
String normalizarNomeCategoria(String nome) {
  final compacto = nome.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
  return compacto.split('').map((c) => _acentos[c] ?? c).join();
}

const nomeCategoriaMinimo = 2;
const nomeCategoriaMaximo = 30;

/// Mensagem de erro, ou nulo se [nome] pode ser usado como categoria
/// personalizada do [tipo].
///
/// Compara com as iniciais e com todas as personalizadas do mesmo tipo
/// (arquivadas inclusive). [ignorarId] exclui a própria categoria ao renomear.
String? validarNomeCategoria(
  String nome,
  TipoLancamento tipo,
  Iterable<CategoriaPersonalizada> existentes, {
  String? ignorarId,
}) {
  final compacto = nome.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (compacto.length < nomeCategoriaMinimo ||
      compacto.length > nomeCategoriaMaximo) {
    return 'O nome deve ter de $nomeCategoriaMinimo a '
        '$nomeCategoriaMaximo caracteres.';
  }
  final alvo = normalizarNomeCategoria(compacto);
  for (final c in categoriasIniciais(tipo)) {
    if (normalizarNomeCategoria(c.rotulo) == alvo) {
      return 'Já existe uma categoria chamada “${c.rotulo}”.';
    }
  }
  for (final c in existentes) {
    if (c.tipo == tipo &&
        c.id != ignorarId &&
        normalizarNomeCategoria(c.nome) == alvo) {
      return 'Já existe uma categoria chamada “${c.nome}”'
          '${c.ativa ? '' : ' (arquivada)'}.';
    }
  }
  return null;
}

/// Nome gravado: espaços compactados e primeira letra maiúscula.
String nomeCategoriaGravado(String nome) {
  final compacto = nome.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (compacto.isEmpty) return compacto;
  return compacto[0].toUpperCase() + compacto.substring(1);
}
