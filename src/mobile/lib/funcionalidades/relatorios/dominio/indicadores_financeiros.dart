/// Indicadores financeiros (despesas totais, receitas, saldo, custo bruto e
/// resultado líquido por km), puros e sem persistência.
///
/// Compõe as funções existentes (`calcularGastos`, `calcularDistancia`,
/// `avaliarDistanciaParaCusto`) sem alterar as regras de consumo, distância
/// estimada e correções de odômetro.
library;

import '../../financeiro/dominio/lancamentos.dart';
import '../../veiculos/dominio/manutencoes.dart';
import '../../veiculos/dominio/registros.dart';
import 'distancia.dart';
import 'indicadores.dart';
import 'periodo.dart';

/// Registros usados nos indicadores financeiros. Cada lançamento pertence a
/// uma única fonte, então somar as quatro nunca conta algo duas vezes.
class DadosFinanceiros {
  const DadosFinanceiros({
    this.abastecimentos = const [],
    this.manutencoes = const [],
    this.leituras = const [],
    this.despesas = const [],
    this.receitas = const [],
  });

  final List<Abastecimento> abastecimentos;
  final List<Manutencao> manutencoes;
  final List<Leitura> leituras;
  final List<Despesa> despesas;
  final List<Receita> receitas;

  bool get vazio =>
      abastecimentos.isEmpty &&
      manutencoes.isEmpty &&
      despesas.isEmpty &&
      receitas.isEmpty;
}

class ParteDistribuicao {
  const ParteDistribuicao({
    required this.chave,
    required this.rotulo,
    required this.centavos,
    required this.percentual,
    this.reembolso = false,
  });

  final String chave;
  final String rotulo;
  final int centavos;

  /// Inteiro; as partes de uma distribuição somam exatamente 100.
  final int percentual;

  /// Reembolso (receita não operacional).
  final bool reembolso;
}

/// Partes ordenadas do maior valor ao menor, com percentuais que fecham 100.
List<ParteDistribuicao> _distribuir(
  Map<String, ({String rotulo, int centavos, bool reembolso})> mapa,
) {
  final itens = mapa.entries.where((e) => e.value.centavos > 0).toList()
    ..sort((a, b) {
      final c = b.value.centavos.compareTo(a.value.centavos);
      return c != 0 ? c : a.value.rotulo.compareTo(b.value.rotulo);
    });
  final pcts = percentuaisQueFecham([for (final e in itens) e.value.centavos]);
  return [
    for (var i = 0; i < itens.length; i++)
      ParteDistribuicao(
        chave: itens[i].key,
        rotulo: itens[i].value.rotulo,
        centavos: itens[i].value.centavos,
        percentual: pcts[i],
        reembolso: itens[i].value.reembolso,
      ),
  ];
}

class ResumoFinanceiro {
  const ResumoFinanceiro({
    required this.combustivelCentavos,
    required this.manutencaoCentavos,
    required this.avulsasCentavos,
    required this.receitasOperacionaisCentavos,
    required this.reembolsosCentavos,
    required this.quantidadeReceitas,
    required this.distribuicaoDespesas,
    required this.distribuicaoAvulsas,
    required this.distribuicaoReceitas,
    required this.distribuicaoTipoReceita,
  });

  final int combustivelCentavos;
  final int manutencaoCentavos;
  final int avulsasCentavos;
  final int receitasOperacionaisCentavos;
  final int reembolsosCentavos;
  final int quantidadeReceitas;

  /// Combustível, manutenção e despesas avulsas.
  final List<ParteDistribuicao> distribuicaoDespesas;

  /// Despesas avulsas por categoria (iniciais e personalizadas).
  final List<ParteDistribuicao> distribuicaoAvulsas;

  /// Receitas por categoria, com o reembolso sinalizado.
  final List<ParteDistribuicao> distribuicaoReceitas;

  /// Receitas operacionais × reembolsos.
  final List<ParteDistribuicao> distribuicaoTipoReceita;

  /// Total de despesas = combustível + manutenção + despesas avulsas.
  int get despesasTotaisCentavos =>
      combustivelCentavos + manutencaoCentavos + avulsasCentavos;

  int get receitasCentavos => receitasOperacionaisCentavos + reembolsosCentavos;

  /// Saldo financeiro = receitas − total de despesas (pode ser negativo).
  int get saldoCentavos => receitasCentavos - despesasTotaisCentavos;

  /// Há receitas no período: libera os indicadores de receita, saldo e
  /// resultado líquido (decisão F9).
  bool get temReceitas => quantidadeReceitas > 0;
}

ResumoFinanceiro calcularResumoFinanceiro(
  DadosFinanceiros dados,
  Periodo periodo,
) {
  final gastos = calcularGastos(
    dados.abastecimentos,
    dados.manutencoes,
    periodo,
  );
  final avulsas = <String, ({String rotulo, int centavos, bool reembolso})>{};
  var totalAvulsas = 0;
  for (final d in dados.despesas) {
    if (!periodo.contem(d.dataHora)) continue;
    totalAvulsas += d.valorCentavos;
    final k = d.categoria.chave;
    avulsas[k] = (
      rotulo: d.categoria.rotulo,
      centavos: (avulsas[k]?.centavos ?? 0) + d.valorCentavos,
      reembolso: false,
    );
  }
  final receitas = <String, ({String rotulo, int centavos, bool reembolso})>{};
  var operacionais = 0;
  var reembolsos = 0;
  var quantidade = 0;
  for (final r in dados.receitas) {
    if (!periodo.contem(r.dataHora)) continue;
    quantidade++;
    if (r.reembolso) {
      reembolsos += r.valorCentavos;
    } else {
      operacionais += r.valorCentavos;
    }
    final k = r.categoria.chave;
    receitas[k] = (
      rotulo: r.categoria.rotulo,
      centavos: (receitas[k]?.centavos ?? 0) + r.valorCentavos,
      reembolso: r.reembolso,
    );
  }
  return ResumoFinanceiro(
    combustivelCentavos: gastos.abastecimentosCentavos,
    manutencaoCentavos: gastos.manutencoesCentavos,
    avulsasCentavos: totalAvulsas,
    receitasOperacionaisCentavos: operacionais,
    reembolsosCentavos: reembolsos,
    quantidadeReceitas: quantidade,
    distribuicaoDespesas: _distribuir({
      'combustivel': (
        rotulo: 'Combustível',
        centavos: gastos.abastecimentosCentavos,
        reembolso: false,
      ),
      'manutencao': (
        rotulo: 'Manutenção',
        centavos: gastos.manutencoesCentavos,
        reembolso: false,
      ),
      'avulsas': (
        rotulo: 'Despesas avulsas',
        centavos: totalAvulsas,
        reembolso: false,
      ),
    }),
    distribuicaoAvulsas: _distribuir(avulsas),
    distribuicaoReceitas: _distribuir(receitas),
    distribuicaoTipoReceita: _distribuir({
      'operacionais': (
        rotulo: 'Receitas operacionais',
        centavos: operacionais,
        reembolso: false,
      ),
      'reembolsos': (
        rotulo: 'Reembolsos',
        centavos: reembolsos,
        reembolso: true,
      ),
    }),
  );
}

/// Custo bruto (só despesas) e resultado líquido (receitas − despesas) por km,
/// em milésimos de real. Sem distância confiável, nada é calculado: os valores
/// ficam nulos e o [motivo] explica (nunca zero).
class CustoFinanceiroPorKm {
  const CustoFinanceiroPorKm._(
    this.estado, {
    this.brutoMilesimos,
    this.liquidoMilesimos,
    this.combustivelMilesimos,
    this.motivo,
  });

  factory CustoFinanceiroPorKm.de(
    ResumoFinanceiro resumo,
    DistanciaPeriodo distancia,
  ) {
    final aval = avaliarDistanciaParaCusto(distancia);
    final km = aval.km;
    if (km == null) {
      return CustoFinanceiroPorKm._(aval.estado, motivo: aval.motivo);
    }
    return CustoFinanceiroPorKm._(
      aval.estado,
      brutoMilesimos: milesimosPorKm(resumo.despesasTotaisCentavos, km),
      // Sem receitas no período não há resultado líquido a mostrar.
      liquidoMilesimos: resumo.temReceitas
          ? milesimosPorKm(resumo.saldoCentavos, km)
          : null,
      combustivelMilesimos: milesimosPorKm(resumo.combustivelCentavos, km),
    );
  }

  final EstadoCusto estado;
  final int? brutoMilesimos;
  final int? liquidoMilesimos;
  final int? combustivelMilesimos;
  final String? motivo;

  bool get exibivel => estado != EstadoCusto.indisponivel;
}

class IndicadoresFinanceiros {
  const IndicadoresFinanceiros({
    required this.periodo,
    required this.resumo,
    required this.distancia,
    required this.custo,
  });

  final Periodo periodo;
  final ResumoFinanceiro resumo;
  final DistanciaPeriodo distancia;
  final CustoFinanceiroPorKm custo;
}

IndicadoresFinanceiros calcularIndicadoresFinanceiros(
  DadosFinanceiros dados,
  Periodo periodo, {
  bool veiculoUnico = true,
}) {
  final resumo = calcularResumoFinanceiro(dados, periodo);
  // Em "todos os veículos" não há distância (como nos relatórios atuais).
  final distancia = veiculoUnico
      ? calcularDistancia(dados.leituras, periodo.inicio, periodo.fimExclusivo)
      : DistanciaPeriodo.indisponivel;
  return IndicadoresFinanceiros(
    periodo: periodo,
    resumo: resumo,
    distancia: distancia,
    custo: CustoFinanceiroPorKm.de(resumo, distancia),
  );
}

class RelatorioFinanceiro {
  const RelatorioFinanceiro({
    required this.atual,
    required this.referencia,
    required this.serie,
  });

  final IndicadoresFinanceiros atual;

  /// Período equivalente anterior; nulo em "tudo".
  final IndicadoresFinanceiros? referencia;
  final List<TotaisMensais> serie;

  Variacao _v(
    int? Function(IndicadoresFinanceiros) f, {
    bool positiva = false,
  }) => Variacao(
    f(atual),
    referencia == null ? null : f(referencia!),
    referenciaPositiva: positiva,
  );

  Variacao get despesasTotais => _v((i) => i.resumo.despesasTotaisCentavos);
  Variacao get avulsas => _v((i) => i.resumo.avulsasCentavos);
  Variacao get receitas => _v((i) => i.resumo.receitasCentavos);

  /// Sem percentual com referência zero ou negativa (decisão F10).
  Variacao get saldo => _v((i) => i.resumo.saldoCentavos, positiva: true);
  Variacao get custoBruto => _v((i) => i.custo.brutoMilesimos);
  Variacao get resultadoLiquido =>
      _v((i) => i.custo.liquidoMilesimos, positiva: true);
}

RelatorioFinanceiro montarRelatorioFinanceiro(
  DadosFinanceiros dados,
  Periodo periodo,
  DateTime agora, {
  bool veiculoUnico = true,
}) {
  final ref = periodo.anteriorEquivalente(agora);
  List<Lancado> lancados<T>(
    Iterable<T> itens,
    DateTime Function(T) data,
    int Function(T) valor,
  ) => [for (final i in itens) (dataHora: data(i), centavos: valor(i))];
  return RelatorioFinanceiro(
    atual: calcularIndicadoresFinanceiros(
      dados,
      periodo,
      veiculoUnico: veiculoUnico,
    ),
    referencia: ref == null
        ? null
        : calcularIndicadoresFinanceiros(
            dados,
            ref,
            veiculoUnico: veiculoUnico,
          ),
    serie: serieMensalCompleta(
      periodo,
      combustivel: lancados(
        dados.abastecimentos,
        (a) => a.dataHora,
        (a) => a.totalCentavos,
      ),
      manutencao: lancados(
        dados.manutencoes,
        (m) => m.dataHora,
        (m) => m.totalCentavos,
      ),
      avulsas: lancados(
        dados.despesas,
        (d) => d.dataHora,
        (d) => d.valorCentavos,
      ),
      receitas: lancados(
        dados.receitas,
        (r) => r.dataHora,
        (r) => r.valorCentavos,
      ),
    ),
  );
}
