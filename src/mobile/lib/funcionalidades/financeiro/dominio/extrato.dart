/// Extrato financeiro unificado de um ou mais veículos (decisão F7).
///
/// Reúne combustível, manutenção, despesas e receitas. Leituras de odômetro
/// ficam de fora: as vinculadas já aparecem pelo lançamento de origem, então
/// nada é duplicado em relação à linha do tempo.
library;

import '../../relatorios/dominio/periodo.dart';
import '../../veiculos/dominio/manutencoes.dart';
import '../../veiculos/dominio/registros.dart';
import 'categorias.dart';
import 'lancamentos.dart';

enum TipoExtrato {
  combustivel('Combustível', saida: true),
  manutencao('Manutenção', saida: true),
  despesa('Despesa', saida: true),
  receita('Receita', saida: false);

  const TipoExtrato(this.rotulo, {required this.saida});
  final String rotulo;

  /// Despesa de dinheiro (sinal negativo) ou entrada (sinal positivo).
  final bool saida;
}

sealed class ItemExtrato {
  const ItemExtrato();

  String get id;
  String get veiculoId;
  DateTime get dataHora;
  int get valorCentavos;
  TipoExtrato get tipo;
  String get titulo;

  /// Rótulo da categoria (combustível, categoria de manutenção ou financeira).
  String get categoriaRotulo;
  String get categoriaChave;
  bool get reembolso => false;

  /// Textos pesquisáveis.
  List<String?> get textos;

  /// Sinal do valor: despesas negativas, receitas positivas.
  String get sinal => tipo.saida ? '−' : '+';
  int get valorComSinal => tipo.saida ? -valorCentavos : valorCentavos;
}

class ItemAbastecimento extends ItemExtrato {
  const ItemAbastecimento(this.abastecimento);
  final Abastecimento abastecimento;

  @override
  String get id => abastecimento.id;
  @override
  String get veiculoId => abastecimento.veiculoId;
  @override
  DateTime get dataHora => abastecimento.dataHora;
  @override
  int get valorCentavos => abastecimento.totalCentavos;
  @override
  TipoExtrato get tipo => TipoExtrato.combustivel;
  @override
  String get titulo => abastecimento.posto ?? 'Abastecimento';
  @override
  String get categoriaRotulo => abastecimento.combustivel.rotulo;
  @override
  String get categoriaChave => 'combustivel:${abastecimento.combustivel.name}';
  @override
  List<String?> get textos => [
    abastecimento.posto,
    abastecimento.combustivel.rotulo,
    abastecimento.observacao,
  ];
}

class ItemManutencao extends ItemExtrato {
  const ItemManutencao(this.manutencao);
  final Manutencao manutencao;

  @override
  String get id => manutencao.id;
  @override
  String get veiculoId => manutencao.veiculoId;
  @override
  DateTime get dataHora => manutencao.dataHora;
  @override
  int get valorCentavos => manutencao.totalCentavos;
  @override
  TipoExtrato get tipo => TipoExtrato.manutencao;
  @override
  String get titulo => manutencao.titulo;
  @override
  String get categoriaRotulo => manutencao.categoria.rotulo;
  @override
  String get categoriaChave => 'manutencao:${manutencao.categoria.name}';
  @override
  List<String?> get textos => [
    manutencao.titulo,
    manutencao.categoria.rotulo,
    manutencao.tipo.rotulo,
    manutencao.oficina,
    manutencao.observacao,
  ];
}

class ItemDespesa extends ItemExtrato {
  const ItemDespesa(this.despesa);
  final Despesa despesa;

  @override
  String get id => despesa.id;
  @override
  String get veiculoId => despesa.veiculoId;
  @override
  DateTime get dataHora => despesa.dataHora;
  @override
  int get valorCentavos => despesa.valorCentavos;
  @override
  TipoExtrato get tipo => TipoExtrato.despesa;
  @override
  String get titulo => despesa.titulo;
  @override
  String get categoriaRotulo => despesa.categoria.rotulo;
  @override
  String get categoriaChave => despesa.categoria.chave;
  @override
  List<String?> get textos => [
    despesa.titulo,
    despesa.categoria.rotulo,
    despesa.estabelecimento,
    despesa.observacao,
    despesa.forma?.rotulo,
  ];
}

class ItemReceita extends ItemExtrato {
  const ItemReceita(this.receita);
  final Receita receita;

  @override
  String get id => receita.id;
  @override
  String get veiculoId => receita.veiculoId;
  @override
  DateTime get dataHora => receita.dataHora;
  @override
  int get valorCentavos => receita.valorCentavos;
  @override
  TipoExtrato get tipo => TipoExtrato.receita;
  @override
  String get titulo => receita.titulo;
  @override
  String get categoriaRotulo => receita.categoria.rotulo;
  @override
  String get categoriaChave => receita.categoria.chave;
  @override
  bool get reembolso => receita.reembolso;
  @override
  List<String?> get textos => [
    receita.titulo,
    receita.categoria.rotulo,
    receita.origem,
    receita.observacao,
    receita.forma?.rotulo,
  ];
}

/// Monta o extrato, do mais recente ao mais antigo. Cada lançamento aparece
/// uma única vez (tipo + id), mesmo se a fonte repetir registros.
List<ItemExtrato> montarExtrato({
  Iterable<Abastecimento> abastecimentos = const [],
  Iterable<Manutencao> manutencoes = const [],
  Iterable<Despesa> despesas = const [],
  Iterable<Receita> receitas = const [],
}) {
  final vistos = <String>{};
  final itens = <ItemExtrato>[];
  void adiciona(ItemExtrato i) {
    if (vistos.add('${i.tipo.name}:${i.id}')) itens.add(i);
  }

  abastecimentos.map(ItemAbastecimento.new).forEach(adiciona);
  manutencoes.map(ItemManutencao.new).forEach(adiciona);
  despesas.map(ItemDespesa.new).forEach(adiciona);
  receitas.map(ItemReceita.new).forEach(adiciona);
  // Estável: o empate de data respeita a ordem de entrada.
  final indexados = [for (var i = 0; i < itens.length; i++) (i, itens[i])]
    ..sort((a, b) {
      final c = b.$2.dataHora.compareTo(a.$2.dataHora);
      return c != 0 ? c : a.$1.compareTo(b.$1);
    });
  return [for (final e in indexados) e.$2];
}

class FiltroExtrato {
  const FiltroExtrato({
    this.veiculoId,
    this.periodo,
    this.tipo,
    this.categoriaChave,
    this.busca = '',
  });

  /// Nulo: todos os veículos.
  final String? veiculoId;

  /// Nulo: todo o histórico.
  final Periodo? periodo;

  /// Nulo: todos os tipos.
  final TipoExtrato? tipo;
  final String? categoriaChave;
  final String busca;
}

String _simples(String s) => normalizarNomeCategoria(s);

List<ItemExtrato> filtrarExtrato(List<ItemExtrato> itens, FiltroExtrato f) {
  final alvo = _simples(f.busca);
  return [
    for (final i in itens)
      if ((f.veiculoId == null || i.veiculoId == f.veiculoId) &&
          (f.periodo == null || f.periodo!.contem(i.dataHora)) &&
          (f.tipo == null || i.tipo == f.tipo) &&
          (f.categoriaChave == null || i.categoriaChave == f.categoriaChave) &&
          (alvo.isEmpty ||
              i.textos.any((t) => t != null && _simples(t).contains(alvo)) ||
              _simples(formatarReaisExtrato(i.valorCentavos)).contains(alvo)))
        i,
  ];
}

/// "1.234,56" (sem símbolo) para a busca por valor.
String formatarReaisExtrato(int centavos) {
  final t = centavos.toString().padLeft(3, '0');
  final inteiro = t
      .substring(0, t.length - 2)
      .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');
  return '$inteiro,${t.substring(t.length - 2)}';
}

/// Categorias presentes em [itens], para o filtro (ordenadas por rótulo).
List<({String chave, String rotulo})> categoriasDoExtrato(
  Iterable<ItemExtrato> itens,
) {
  final mapa = <String, String>{};
  for (final i in itens) {
    mapa[i.categoriaChave] = i.categoriaRotulo;
  }
  return [for (final e in mapa.entries) (chave: e.key, rotulo: e.value)]
    ..sort((a, b) => _simples(a.rotulo).compareTo(_simples(b.rotulo)));
}

class TotaisExtrato {
  const TotaisExtrato({
    required this.despesasCentavos,
    required this.receitasCentavos,
  });

  final int despesasCentavos;
  final int receitasCentavos;

  int get saldoCentavos => receitasCentavos - despesasCentavos;
}

TotaisExtrato totaisDoExtrato(Iterable<ItemExtrato> itens) {
  var d = 0;
  var r = 0;
  for (final i in itens) {
    if (i.tipo.saida) {
      d += i.valorCentavos;
    } else {
      r += i.valorCentavos;
    }
  }
  return TotaisExtrato(despesasCentavos: d, receitasCentavos: r);
}
