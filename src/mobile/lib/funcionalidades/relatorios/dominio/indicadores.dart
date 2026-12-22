import '../../inicio/dominio/consumo.dart';
import '../../veiculos/dominio/manutencoes.dart';
import '../../veiculos/dominio/registros.dart';
import 'atipicos.dart';
import 'distancia.dart';
import 'periodo.dart';

/// Registros de um veículo (ou, para gastos, de vários) usados nos cálculos.
class DadosRelatorio {
  const DadosRelatorio({
    this.abastecimentos = const [],
    this.leituras = const [],
    this.manutencoes = const [],
  });

  final List<Abastecimento> abastecimentos;
  final List<Leitura> leituras;
  final List<Manutencao> manutencoes;

  bool get vazio =>
      abastecimentos.isEmpty && leituras.isEmpty && manutencoes.isEmpty;
}

/// Gastos em centavos inteiros. O total é o **registrado no aplicativo**:
/// despesas avulsas ainda não existem.
class Gastos {
  const Gastos({
    required this.abastecimentosCentavos,
    required this.manutencoesCentavos,
    required this.porCombustivel,
    required this.porCategoria,
    required this.registros,
  });

  final int abastecimentosCentavos;
  final int manutencoesCentavos;
  final Map<Combustivel, int> porCombustivel;
  final Map<CategoriaManutencao, int> porCategoria;
  final int registros;

  int get totalCentavos => abastecimentosCentavos + manutencoesCentavos;
}

Gastos calcularGastos(
  Iterable<Abastecimento> abastecimentos,
  Iterable<Manutencao> manutencoes,
  Periodo periodo,
) {
  final porCombustivel = <Combustivel, int>{};
  final porCategoria = <CategoriaManutencao, int>{};
  var registros = 0;
  var abast = 0;
  var manut = 0;
  for (final a in abastecimentos) {
    if (!periodo.contem(a.dataHora)) continue;
    registros++;
    abast += a.totalCentavos;
    porCombustivel[a.combustivel] =
        (porCombustivel[a.combustivel] ?? 0) + a.totalCentavos;
  }
  for (final m in manutencoes) {
    if (!periodo.contem(m.dataHora)) continue;
    registros++;
    manut += m.totalCentavos;
    porCategoria[m.categoria] =
        (porCategoria[m.categoria] ?? 0) + m.totalCentavos;
  }
  return Gastos(
    abastecimentosCentavos: abast,
    manutencoesCentavos: manut,
    porCombustivel: porCombustivel,
    porCategoria: porCategoria,
    registros: registros,
  );
}

/// [numerador] / [denominador] em percentual inteiro, com meio afastando do
/// zero, só com inteiros (sem ponto flutuante). [denominador] positivo.
int percentualInteiro(int numerador, int denominador) {
  final abs = (numerador.abs() * 200 + denominador) ~/ (denominador * 2);
  return numerador < 0 ? -abs : abs;
}

/// Percentuais inteiros que somam exatamente 100 (maiores restos).
List<int> percentuaisQueFecham(List<int> valores) {
  final total = valores.fold<int>(0, (s, v) => s + v);
  if (total <= 0) return List.filled(valores.length, 0);
  final base = [for (final v in valores) v * 100 ~/ total];
  final restos = [for (final v in valores) v * 100 % total];
  var faltam = 100 - base.fold<int>(0, (s, v) => s + v);
  // Empate de resto: o primeiro da lista ganha (resultado determinístico).
  final ordem = List<int>.generate(valores.length, (i) => i)
    ..sort((a, b) {
      final c = restos[b].compareTo(restos[a]);
      return c != 0 ? c : a.compareTo(b);
    });
  for (final i in ordem) {
    if (faltam <= 0) break;
    base[i]++;
    faltam--;
  }
  return base;
}

class GastoMensal {
  const GastoMensal(
    this.ano,
    this.mes,
    this.abastecimentosCentavos,
    this.manutencoesCentavos,
  );
  final int ano;
  final int mes;
  final int abastecimentosCentavos;
  final int manutencoesCentavos;
  int get totalCentavos => abastecimentosCentavos + manutencoesCentavos;
}

/// Valor datado, para somar por mês sem depender do tipo de lançamento.
typedef Lancado = ({DateTime dataHora, int centavos});

/// Totais de um mês, em centavos.
class TotaisMensais {
  const TotaisMensais(
    this.ano,
    this.mes, {
    this.combustivelCentavos = 0,
    this.manutencaoCentavos = 0,
    this.avulsasCentavos = 0,
    this.receitasCentavos = 0,
  });

  final int ano;
  final int mes;
  final int combustivelCentavos;
  final int manutencaoCentavos;
  final int avulsasCentavos;
  final int receitasCentavos;

  int get despesasCentavos =>
      combustivelCentavos + manutencaoCentavos + avulsasCentavos;
  int get saldoCentavos => receitasCentavos - despesasCentavos;
}

/// Série mensal completa (combustível, manutenção, despesas avulsas e
/// receitas) com a janela de [periodo]: 6 meses até o mês escolhido (mensal),
/// os 12 meses do ano (anual) ou todos os meses do primeiro ao último com
/// registro (personalizado e tudo), sem truncar: a soma de cada série é o total
/// do período. No personalizado, meses parciais só contam o que está no
/// intervalo.
List<TotaisMensais> serieMensalCompleta(
  Periodo periodo, {
  Iterable<Lancado> combustivel = const [],
  Iterable<Lancado> manutencao = const [],
  Iterable<Lancado> avulsas = const [],
  Iterable<Lancado> receitas = const [],
}) {
  final recorta =
      periodo.tipo == TipoPeriodo.personalizado ||
      periodo.tipo == TipoPeriodo.tudo;
  int chave(DateTime d) => d.year * 12 + d.month - 1;
  final series = [combustivel, manutencao, avulsas, receitas];
  final somas = [for (final _ in series) <int, int>{}];
  int? minimo;
  int? maximo;
  for (var i = 0; i < series.length; i++) {
    for (final l in series[i]) {
      if (recorta && !periodo.contem(l.dataHora)) continue;
      final k = chave(l.dataHora);
      somas[i][k] = (somas[i][k] ?? 0) + l.centavos;
      if (minimo == null || k < minimo) minimo = k;
      if (maximo == null || k > maximo) maximo = k;
    }
  }
  late int primeiro;
  late int ultimo;
  switch (periodo.tipo) {
    case TipoPeriodo.mensal:
      ultimo = chave(periodo.inicio);
      primeiro = ultimo - 5;
    case TipoPeriodo.anual:
      primeiro = chave(periodo.inicio);
      ultimo = primeiro + 11;
    case TipoPeriodo.personalizado || TipoPeriodo.tudo:
      if (minimo == null) return const [];
      primeiro = minimo;
      ultimo = maximo!;
  }
  return [
    for (var k = primeiro; k <= ultimo; k++)
      TotaisMensais(
        k ~/ 12,
        k % 12 + 1,
        combustivelCentavos: somas[0][k] ?? 0,
        manutencaoCentavos: somas[1][k] ?? 0,
        avulsasCentavos: somas[2][k] ?? 0,
        receitasCentavos: somas[3][k] ?? 0,
      ),
  ];
}

/// Gastos mês a mês para o gráfico (combustível e manutenção).
List<GastoMensal> serieMensal(
  Iterable<Abastecimento> abastecimentos,
  Iterable<Manutencao> manutencoes,
  Periodo periodo,
) => [
  for (final m in serieMensalCompleta(
    periodo,
    combustivel: [
      for (final a in abastecimentos)
        (dataHora: a.dataHora, centavos: a.totalCentavos),
    ],
    manutencao: [
      for (final m in manutencoes)
        (dataHora: m.dataHora, centavos: m.totalCentavos),
    ],
  ))
    GastoMensal(m.ano, m.mes, m.combustivelCentavos, m.manutencaoCentavos),
];

/// Distância mínima, em km, para o custo por km deixar de ser amostra pequena.
const minimoKmCustoConfiavel = 100;

enum EstadoCusto { disponivel, amostraPequena, indisponivel }

/// Distância confiável para custos por km. [km] é nulo quando indisponível
/// (ausente, estimada por ajuste de odômetro ou zero), com o [motivo].
({EstadoCusto estado, int? km, String? motivo}) avaliarDistanciaParaCusto(
  DistanciaPeriodo distancia,
) {
  if (!distancia.disponivel) {
    return (
      estado: EstadoCusto.indisponivel,
      km: null,
      motivo: 'Sem leituras de odômetro suficientes no período.',
    );
  }
  if (distancia.estimada) {
    return (
      estado: EstadoCusto.indisponivel,
      km: null,
      motivo:
          'Há ajuste de odômetro no período: a distância é estimada e não '
          'confiável para o custo por km.',
    );
  }
  final km = distancia.km!;
  if (km <= 0) {
    return (
      estado: EstadoCusto.indisponivel,
      km: null,
      motivo: 'Nenhuma distância percorrida no período.',
    );
  }
  return (
    estado: km < minimoKmCustoConfiavel
        ? EstadoCusto.amostraPequena
        : EstadoCusto.disponivel,
    km: km,
    motivo: null,
  );
}

/// Valor por km em milésimos de real, com meio afastando do zero (vale também
/// para saldo negativo). [km] positivo.
int milesimosPorKm(int centavos, int km) {
  final abs = (centavos.abs() * 10 + km ~/ 2) ~/ km;
  return centavos < 0 ? -abs : abs;
}

/// Custo por km em milésimos de real (3 casas), a partir de centavos inteiros.
class CustoPorKm {
  const CustoPorKm._(
    this.estado, {
    this.totalMilesimos,
    this.combustivelMilesimos,
    this.motivo,
  });

  factory CustoPorKm.de(Gastos gastos, DistanciaPeriodo distancia) {
    final aval = avaliarDistanciaParaCusto(distancia);
    final km = aval.km;
    if (km == null) {
      return CustoPorKm._(EstadoCusto.indisponivel, motivo: aval.motivo);
    }
    return CustoPorKm._(
      aval.estado,
      totalMilesimos: milesimosPorKm(gastos.totalCentavos, km),
      combustivelMilesimos: milesimosPorKm(gastos.abastecimentosCentavos, km),
    );
  }

  final EstadoCusto estado;
  final int? totalMilesimos;
  final int? combustivelMilesimos;
  final String? motivo;

  bool get exibivel => estado != EstadoCusto.indisponivel;
}

class PontoConsumo {
  const PontoConsumo(this.intervalo, this.atipico);
  final IntervaloConsumo intervalo;
  final bool atipico;
  DateTime get data => intervalo.fim.dataHora;
  double get kmPorLitroValor => kmPorLitro(intervalo);
}

class PontoOdometro {
  const PontoOdometro(this.leitura);
  final Leitura leitura;
  bool get correcao => leitura.motivoCorrecao != null;
}

/// Indicadores de um período para um veículo.
class Indicadores {
  const Indicadores({
    required this.periodo,
    required this.gastos,
    required this.distancia,
    required this.intervalos,
    required this.consumo,
    required this.consumoSemAtipicos,
    required this.temAtipicos,
    required this.motivoConsumoIndisponivel,
    required this.custo,
  });

  final Periodo periodo;
  final Gastos gastos;
  final DistanciaPeriodo distancia;

  /// Intervalos de consumo que fecharam no período.
  final List<IntervaloConsumo> intervalos;

  /// Média padrão, igual à do Início.
  final ResumoConsumo? consumo;

  /// Média alternativa (R8); nula sem atípicos ou sem intervalos restantes.
  final ResumoConsumo? consumoSemAtipicos;

  /// Algum intervalo do período é possível atípico. Com todos atípicos, a
  /// média alternativa não existe (não há intervalos restantes).
  final bool temAtipicos;

  /// Consumo do período conforme o filtro "ignorar atípicos", aplicado a este
  /// período isoladamente: só substitui a média padrão quando o próprio
  /// período tem atípicos. Nulo quando só restariam atípicos.
  ResumoConsumo? consumoPara({required bool ignorarAtipicos}) =>
      ignorarAtipicos && temAtipicos ? consumoSemAtipicos : consumo;

  final String? motivoConsumoIndisponivel;
  final CustoPorKm custo;
}

Indicadores calcularIndicadores(
  DadosRelatorio dados,
  Periodo periodo, {
  required List<IntervaloConsumo> historicoIntervalos,
  required AnaliseAtipicos atipicos,
}) {
  final gastos = calcularGastos(
    dados.abastecimentos,
    dados.manutencoes,
    periodo,
  );
  final distancia = calcularDistancia(
    dados.leituras,
    periodo.inicio,
    periodo.fimExclusivo,
  );
  final intervalos = [
    for (final i in historicoIntervalos)
      if (periodo.contem(i.fim.dataHora)) i,
  ];
  final consumo = ResumoConsumo.de(intervalos);
  String? motivo;
  if (consumo == null) {
    final cheios = dados.abastecimentos
        .where((a) => a.tanqueCheio && periodo.contem(a.dataHora))
        .length;
    motivo = cheios == 0
        ? 'Nenhum abastecimento de tanque cheio no período.'
        : 'Sem dois tanques cheios consecutivos válidos no período. '
              'Intervalos com GNV ou “esqueci o anterior” são ignorados.';
  }
  final temAtipicos = intervalos.any(atipicos.atipico);
  final alternativa = temAtipicos ? atipicos.semAtipicos(intervalos) : null;
  return Indicadores(
    periodo: periodo,
    gastos: gastos,
    distancia: distancia,
    intervalos: intervalos,
    consumo: consumo,
    consumoSemAtipicos: temAtipicos ? alternativa : null,
    temAtipicos: temAtipicos,
    motivoConsumoIndisponivel: motivo,
    custo: CustoPorKm.de(gastos, distancia),
  );
}

/// Variação de um valor sobre a referência. Sem percentual com referência
/// nula ou zero.
class Variacao {
  const Variacao(
    this.atual,
    this.referencia, {
    this.referenciaPositiva = false,
  });

  final int? atual;
  final int? referencia;

  /// Saldo e resultado líquido: sem percentual com referência zero ou
  /// negativa (variação sobre base negativa engana).
  final bool referenciaPositiva;

  bool get temReferencia =>
      referencia != null &&
      referencia != 0 &&
      (!referenciaPositiva || referencia! > 0);

  /// Percentual inteiro arredondado; nulo sem referência utilizável.
  int? get percentual {
    final a = atual;
    final r = referencia;
    if (a == null || r == null || !temReferencia) return null;
    return percentualInteiro(a - r, r.abs());
  }
}

class Relatorio {
  const Relatorio({
    required this.atual,
    required this.referencia,
    required this.analise,
    required this.serie,
    required this.consumoPontos,
    required this.odometro,
    required this.ignoraAtipicos,
  });

  final Indicadores atual;

  /// Indicadores do período equivalente anterior; nulo em "tudo".
  final Indicadores? referencia;
  final AnaliseAtipicos analise;
  final List<GastoMensal> serie;
  final List<PontoConsumo> consumoPontos;
  final List<PontoOdometro> odometro;
  final bool ignoraAtipicos;

  /// Média exibida: a padrão ou, a pedido, a alternativa (R8).
  ///
  /// Ignorando atípicos num período que os tem, nunca recai na média padrão:
  /// sem intervalos restantes, o resultado é nulo (indisponível).
  ResumoConsumo? get consumoExibido =>
      atual.consumoPara(ignorarAtipicos: ignoraAtipicos);

  /// Consumo da referência sob o mesmo filtro, aplicado a ela
  /// independentemente do período atual.
  ResumoConsumo? get consumoReferenciaExibido =>
      referencia?.consumoPara(ignorarAtipicos: ignoraAtipicos);
}

/// [dados] de um veículo (consumo, distância e odômetro) ou, em "todos os
/// veículos" ([veiculoUnico] falso), a soma dos registros para os gastos.
Relatorio montarRelatorio(
  DadosRelatorio dados,
  Periodo periodo,
  DateTime agora, {
  bool veiculoUnico = true,
  bool ignorarAtipicos = false,
}) {
  final historico = veiculoUnico
      ? intervalosDeConsumo(dados.abastecimentos)
      : const <IntervaloConsumo>[];
  final analise = AnaliseAtipicos.de(historico);
  Indicadores calcular(Periodo p) => calcularIndicadores(
    veiculoUnico
        ? dados
        : DadosRelatorio(
            abastecimentos: dados.abastecimentos,
            manutencoes: dados.manutencoes,
          ),
    p,
    historicoIntervalos: historico,
    atipicos: analise,
  );
  final ref = periodo.anteriorEquivalente(agora);
  final atual = calcular(periodo);
  final pontos = [
    for (final i in atual.intervalos) PontoConsumo(i, analise.atipico(i)),
  ];
  final leituras = [
    for (final l in dados.leituras)
      if (periodo.contem(l.dataHora)) PontoOdometro(l),
  ]..sort((a, b) => a.leitura.dataHora.compareTo(b.leitura.dataHora));
  return Relatorio(
    atual: atual,
    referencia: ref == null ? null : calcular(ref),
    analise: analise,
    serie: serieMensal(dados.abastecimentos, dados.manutencoes, periodo),
    consumoPontos: pontos,
    odometro: veiculoUnico ? leituras : const [],
    ignoraAtipicos: ignorarAtipicos,
  );
}
