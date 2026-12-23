/// Despesas e receitas do veículo, independentes de persistência. Valores em
/// centavos inteiros, estritamente positivos (RN-07, decisão F4).
library;

import 'categorias.dart';

/// Forma de pagamento (despesa) ou de recebimento (receita). Campo opcional;
/// lista aprovada (F2).
enum FormaPagamento {
  dinheiro('Dinheiro'),
  pix('PIX'),
  debito('Cartão de débito'),
  credito('Cartão de crédito'),
  boleto('Boleto'),
  transferencia('Transferência'),
  outro('Outro');

  const FormaPagamento(this.rotulo);
  final String rotulo;

  static FormaPagamento? porNome(String? nome) =>
      values.where((f) => f.name == nome).firstOrNull;
}

const valorMaximoCentavos = 999999999;
const descricaoMaxima = 120;
const textoCurtoMaximo = 80;
const observacaoMaxima = 500;

String? _limpo(String? texto) {
  final t = texto?.trim();
  return t == null || t.isEmpty ? null : t;
}

/// Título curto: a descrição, ou a categoria quando não há (decisão F5).
String _titulo(String? descricao, CategoriaFinanceira categoria) =>
    _limpo(descricao) ?? categoria.rotulo;

class DadosDespesa {
  const DadosDespesa({
    required this.dataHora,
    required this.categoria,
    required this.valorCentavos,
    this.descricao,
    this.km,
    this.forma,
    this.estabelecimento,
    this.observacao,
    this.motivoCorrecao,
  });

  final DateTime dataHora;
  final CategoriaFinanceira categoria;
  final int valorCentavos;
  final String? descricao;

  /// Odômetro opcional; nunca estimado nem preenchido automaticamente.
  final int? km;
  final FormaPagamento? forma;
  final String? estabelecimento;
  final String? observacao;

  /// Só quando o odômetro é uma correção explícita.
  final String? motivoCorrecao;

  String get titulo => _titulo(descricao, categoria);

  /// Textos sem espaços sobrando e vazios como nulos.
  DadosDespesa normalizada() => DadosDespesa(
    dataHora: dataHora,
    categoria: categoria,
    valorCentavos: valorCentavos,
    descricao: _limpo(descricao),
    km: km,
    forma: forma,
    estabelecimento: _limpo(estabelecimento),
    observacao: _limpo(observacao),
    motivoCorrecao: km == null ? null : _limpo(motivoCorrecao),
  );
}

class Despesa extends DadosDespesa {
  const Despesa({
    required this.id,
    required this.veiculoId,
    required super.dataHora,
    required super.categoria,
    required super.valorCentavos,
    super.descricao,
    super.km,
    super.forma,
    super.estabelecimento,
    super.observacao,
    super.motivoCorrecao,
  });

  final String id;
  final String veiculoId;
}

class DadosReceita {
  const DadosReceita({
    required this.dataHora,
    required this.categoria,
    required this.valorCentavos,
    this.descricao,
    this.forma,
    this.origem,
    this.observacao,
  });

  final DateTime dataHora;
  final CategoriaFinanceira categoria;
  final int valorCentavos;
  final String? descricao;

  /// Forma de recebimento.
  final FormaPagamento? forma;

  /// Quem pagou (cliente, plataforma).
  final String? origem;
  final String? observacao;

  String get titulo => _titulo(descricao, categoria);

  /// Reembolso não é receita operacional.
  bool get reembolso => categoria.reembolso;

  DadosReceita normalizada() => DadosReceita(
    dataHora: dataHora,
    categoria: categoria,
    valorCentavos: valorCentavos,
    descricao: _limpo(descricao),
    forma: forma,
    origem: _limpo(origem),
    observacao: _limpo(observacao),
  );
}

class Receita extends DadosReceita {
  const Receita({
    required this.id,
    required this.veiculoId,
    required super.dataHora,
    required super.categoria,
    required super.valorCentavos,
    super.descricao,
    super.forma,
    super.origem,
    super.observacao,
  });

  final String id;
  final String veiculoId;
}

/// Folga de relógio para a data de agora (F11): evita recusar um lançamento
/// feito no mesmo minuto por diferença de segundos.
const _folgaRelogio = Duration(minutes: 1);

String? _validarComum({
  required DateTime agora,
  required DateTime dataHora,
  required TipoLancamento tipo,
  required CategoriaFinanceira categoria,
  required CategoriaFinanceira? anterior,
  required int valorCentavos,
  required String? descricao,
  required String? observacao,
  required String? curto,
}) {
  if (categoria.tipo != tipo) {
    return 'A categoria não é de ${tipo == TipoLancamento.despesa ? 'despesa' : 'receita'}.';
  }
  if (categoria.arquivada && categoria.chave != anterior?.chave) {
    return 'A categoria “${categoria.rotulo}” está arquivada. Escolha outra.';
  }
  if (dataHora.isAfter(agora.add(_folgaRelogio))) {
    return 'A data e a hora não podem ser futuras.';
  }
  if (valorCentavos <= 0) return 'Informe um valor maior que zero.';
  if (valorCentavos > valorMaximoCentavos) return 'O valor é grande demais.';
  final d = _limpo(descricao);
  if (d == null && categoria.exigeDescricao) {
    return 'Informe a descrição (obrigatória na categoria “${categoria.rotulo}”).';
  }
  if ((d?.length ?? 0) > descricaoMaxima) {
    return 'A descrição aceita até $descricaoMaxima caracteres.';
  }
  if ((_limpo(curto)?.length ?? 0) > textoCurtoMaximo) {
    return 'O texto aceita até $textoCurtoMaximo caracteres.';
  }
  if ((_limpo(observacao)?.length ?? 0) > observacaoMaxima) {
    return 'A observação aceita até $observacaoMaxima caracteres.';
  }
  return null;
}

/// Mensagem do primeiro problema, ou nulo se a despesa é válida. [anterior] é
/// a categoria já gravada, que continua aceita mesmo arquivada. [agora]
/// (injetável nos testes) é o limite da data: lançamentos futuros são
/// recusados (F11).
String? validarDespesa(
  DadosDespesa d, {
  CategoriaFinanceira? anterior,
  DateTime? agora,
}) {
  final erro = _validarComum(
    agora: agora ?? DateTime.now(),
    dataHora: d.dataHora,
    tipo: TipoLancamento.despesa,
    categoria: d.categoria,
    anterior: anterior,
    valorCentavos: d.valorCentavos,
    descricao: d.descricao,
    observacao: d.observacao,
    curto: d.estabelecimento,
  );
  if (erro != null) return erro;
  final km = d.km;
  if (km != null && km < 0) return 'O odômetro não pode ser negativo.';
  if (km == null && _limpo(d.motivoCorrecao) != null) {
    return 'O motivo de correção exige um odômetro.';
  }
  return null;
}

String? validarReceita(
  DadosReceita r, {
  CategoriaFinanceira? anterior,
  DateTime? agora,
}) => _validarComum(
  agora: agora ?? DateTime.now(),
  dataHora: r.dataHora,
  tipo: TipoLancamento.receita,
  categoria: r.categoria,
  anterior: anterior,
  valorCentavos: r.valorCentavos,
  descricao: r.descricao,
  observacao: r.observacao,
  curto: r.origem,
);
