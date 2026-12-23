import '../../financeiro/dominio/lancamentos.dart';
import '../../veiculos/dominio/manutencoes.dart';
import '../../veiculos/dominio/registros.dart';
import '../../relatorios/dominio/distancia.dart';
import 'consumo.dart';

enum CategoriaHistorico {
  abastecimento('Abastecimentos'),
  manutencao('Manutenções'),
  odometro('Odômetro'),
  despesa('Despesas'),
  receita('Receitas');

  const CategoriaHistorico(this.rotulo);
  final String rotulo;
}

/// Lançamento do histórico unificado do veículo.
sealed class EventoHistorico {
  const EventoHistorico();

  DateTime get dataHora;

  /// Nulo quando o lançamento não tem odômetro (receitas e despesas sem km):
  /// nunca se mostra zero nem valor estimado.
  int? get km;
  CategoriaHistorico get categoria;
  String get id;
}

class EventoAbastecimento extends EventoHistorico {
  const EventoAbastecimento(this.abastecimento);
  final Abastecimento abastecimento;

  @override
  DateTime get dataHora => abastecimento.dataHora;
  @override
  int get km => abastecimento.km;
  @override
  CategoriaHistorico get categoria => CategoriaHistorico.abastecimento;
  @override
  String get id => abastecimento.id;
}

class EventoManutencao extends EventoHistorico {
  const EventoManutencao(this.manutencao);
  final Manutencao manutencao;

  @override
  DateTime get dataHora => manutencao.dataHora;
  @override
  int get km => manutencao.km;
  @override
  CategoriaHistorico get categoria => CategoriaHistorico.manutencao;
  @override
  String get id => manutencao.id;
}

class EventoDespesa extends EventoHistorico {
  const EventoDespesa(this.despesa);
  final Despesa despesa;

  @override
  DateTime get dataHora => despesa.dataHora;
  @override
  int? get km => despesa.km;
  @override
  CategoriaHistorico get categoria => CategoriaHistorico.despesa;
  @override
  String get id => despesa.id;
}

class EventoReceita extends EventoHistorico {
  const EventoReceita(this.receita);
  final Receita receita;

  @override
  DateTime get dataHora => receita.dataHora;
  @override
  int? get km => null;
  @override
  CategoriaHistorico get categoria => CategoriaHistorico.receita;
  @override
  String get id => receita.id;
}

class EventoLeitura extends EventoHistorico {
  const EventoLeitura(this.leitura);
  final Leitura leitura;

  @override
  DateTime get dataHora => leitura.dataHora;
  @override
  int get km => leitura.km;
  @override
  CategoriaHistorico get categoria => CategoriaHistorico.odometro;
  @override
  String get id => leitura.id;
}

/// Do mais recente ao mais antigo. As leituras geradas por abastecimentos,
/// manutenções e despesas não entram: o próprio lançamento já aparece.
List<EventoHistorico> montarHistorico(
  Iterable<Abastecimento> abastecimentos,
  Iterable<Leitura> leituras, [
  Iterable<Manutencao> manutencoes = const [],
  Iterable<Despesa> despesas = const [],
  Iterable<Receita> receitas = const [],
]) {
  final eventos = <EventoHistorico>[
    for (final a in abastecimentos) EventoAbastecimento(a),
    for (final m in manutencoes) EventoManutencao(m),
    for (final d in despesas) EventoDespesa(d),
    for (final r in receitas) EventoReceita(r),
    for (final l in leituras)
      if (l.origem != OrigemLeitura.abastecimento &&
          l.origem != OrigemLeitura.manutencao &&
          l.origem != OrigemLeitura.despesa)
        EventoLeitura(l),
  ]..sort((a, b) => b.dataHora.compareTo(a.dataHora));
  return eventos;
}

/// 12345 → "12.345", como o km aparece na tela.
String _comMilhar(int km) => km.toString().replaceAllMapped(
  RegExp(r'(\d)(?=(\d{3})+$)'),
  (m) => '${m[1]}.',
);

/// Filtro por categoria e texto (posto, combustível, serviço, oficina,
/// observação, km).
List<EventoHistorico> filtrarHistorico(
  List<EventoHistorico> eventos, {
  CategoriaHistorico? categoria,
  String busca = '',
}) {
  final alvo = busca.trim().toLowerCase();
  bool casa(EventoHistorico e) {
    if (alvo.isEmpty) return true;
    final textos = switch (e) {
      EventoAbastecimento(:final abastecimento) => [
        abastecimento.posto,
        abastecimento.combustivel.rotulo,
        abastecimento.observacao,
        abastecimento.tanqueCheio ? 'tanque cheio' : 'parcial',
      ],
      EventoManutencao(:final manutencao) => [
        manutencao.titulo,
        manutencao.categoria.rotulo,
        manutencao.tipo.rotulo,
        manutencao.descricao,
        manutencao.oficina,
        manutencao.observacao,
      ],
      EventoDespesa(:final despesa) => [
        despesa.titulo,
        despesa.categoria.rotulo,
        despesa.descricao,
        despesa.estabelecimento,
        despesa.observacao,
        despesa.forma?.rotulo,
      ],
      EventoReceita(:final receita) => [
        receita.titulo,
        receita.categoria.rotulo,
        receita.descricao,
        receita.origem,
        receita.observacao,
        receita.forma?.rotulo,
      ],
      EventoLeitura(:final leitura) => [
        leitura.origem.rotulo,
        leitura.observacao,
      ],
    };
    final km = e.km;
    return [
      ...textos,
      if (km != null) ...[km.toString(), _comMilhar(km)],
    ].any((t) => t != null && t.toLowerCase().contains(alvo));
  }

  return [
    for (final e in eventos)
      if ((categoria == null || e.categoria == categoria) && casa(e)) e,
  ];
}

/// Indicadores de um mês. Cada campo é nulo quando faltam dados.
class ResumoMensal {
  const ResumoMensal({
    required this.ano,
    required this.mes,
    this.gastoCentavos,
    this.distanciaKm,
    this.distanciaEstimada = false,
    this.consumo,
  });

  final int ano;
  final int mes;
  final int? gastoCentavos;

  /// Distância percorrida no mês, pelas leituras de odômetro.
  final int? distanciaKm;

  /// Há ajuste de odômetro no mês (qualificação de `calcularDistancia`): o
  /// valor pode estar subestimado.
  final bool distanciaEstimada;

  /// Intervalos válidos cujo tanque cheio de fechamento caiu no mês.
  final ResumoConsumo? consumo;

  bool get vazio =>
      gastoCentavos == null && distanciaKm == null && consumo == null;
}

/// Resumo de cada mês com lançamentos, do mais recente ao mais antigo.
/// Considera o histórico completo do veículo, não o filtro da tela.
List<ResumoMensal> resumosMensais(
  Iterable<Abastecimento> abastecimentos,
  Iterable<Leitura> leituras,
) {
  final porMes = <int, List<Abastecimento>>{};
  int chave(DateTime d) => d.year * 12 + d.month - 1;
  for (final a in abastecimentos) {
    porMes.putIfAbsent(chave(a.dataHora), () => []).add(a);
  }
  for (final l in leituras) {
    porMes.putIfAbsent(chave(l.dataHora), () => []);
  }
  // Intervalos agrupados por mês uma única vez (sem varrer a lista por mês).
  final intervalosPorMes = <int, List<IntervaloConsumo>>{};
  for (final i in intervalosDeConsumo(abastecimentos)) {
    intervalosPorMes.putIfAbsent(chave(i.fim.dataHora), () => []).add(i);
  }
  final leiturasOrdenadas = ordenarLeiturasCronologicamente(leituras);
  final chaves = porMes.keys.toList()..sort((a, b) => b.compareTo(a));
  return [
    for (final k in chaves)
      () {
        final ano = k ~/ 12;
        final mes = k % 12 + 1;
        final doMes = porMes[k]!;
        final periodoDistancia = calcularDistanciaOrdenada(
          leiturasOrdenadas,
          DateTime(ano, mes),
          DateTime(ano, mes + 1),
        );
        final distancia = periodoDistancia.km;
        return ResumoMensal(
          ano: ano,
          mes: mes,
          gastoCentavos: doMes.isEmpty
              ? null
              : doMes.fold<int>(0, (s, a) => s + a.totalCentavos),
          distanciaKm: distancia != null && distancia > 0 ? distancia : null,
          distanciaEstimada: periodoDistancia.estimada,
          consumo: ResumoConsumo.de(intervalosPorMes[k] ?? const []),
        );
      }(),
  ];
}
