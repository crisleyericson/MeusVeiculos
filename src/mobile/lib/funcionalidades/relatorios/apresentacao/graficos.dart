import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../nucleo/formatacao/numeros.dart';
import '../../../nucleo/visual/tema.dart';
import '../../inicio/apresentacao/categorias.dart';
import '../../veiculos/apresentacao/formatadores_veiculo.dart';
import '../dominio/indicadores.dart';

/// Manutenção usa violeta, distinta do âmbar do combustível; os rótulos e
/// as formas dos marcadores reforçam a cor.
const corManutencaoGrafico = corEntreCompletos;
const corAvulsaGrafico = Color(0xFFF472B6);
const corAtipico = Color(0xFFF87171);

const _estiloEixo = TextStyle(color: Visual.secundario, fontSize: 10.5);
const _estiloTooltip = TextStyle(
  color: Visual.texto,
  fontSize: 12,
  fontWeight: FontWeight.w600,
);

String mesAbreviado(int mes) => const [
  'jan',
  'fev',
  'mar',
  'abr',
  'mai',
  'jun',
  'jul',
  'ago',
  'set',
  'out',
  'nov',
  'dez',
][mes - 1];

double _dias(DateTime d) =>
    d.millisecondsSinceEpoch / Duration.millisecondsPerDay;
DateTime _data(double dias) => DateTime.fromMillisecondsSinceEpoch(
  (dias * Duration.millisecondsPerDay).round(),
);

/// Moldura comum: título, resumo textual para leitores de tela, gráfico e
/// lista de valores (alternativa ao toque).
class CartaoGrafico extends StatelessWidget {
  const CartaoGrafico({
    required this.titulo,
    required this.resumo,
    required this.grafico,
    required this.valores,
    this.legenda,
    this.nota,
    this.altura = 180,
    super.key,
  });

  /// Nulo: o conteúdo define a altura (barras de participação).
  final double? altura;
  final String titulo;
  final String resumo;
  final Widget grafico;
  final List<(String, String)> valores;
  final Widget? legenda;
  final String? nota;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Material(
      color: Visual.superficie,
      borderRadius: BorderRadius.circular(Visual.raio),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titulo,
              style: const TextStyle(
                color: Visual.secundario,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 10),
            Semantics(
              label: '$titulo. $resumo',
              child: ExcludeSemantics(
                // Textos internos do gráfico (eixos) limitados a 1,2x: eles não
                // quebram linha; a leitura completa fica em "Ver valores".
                child: MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: altura == null
                        ? MediaQuery.textScalerOf(context)
                        : MediaQuery.textScalerOf(context)
                              .clamp(maxScaleFactor: 1.2),
                  ),
                  child: SizedBox(height: altura, child: grafico),
                ),
              ),
            ),
            if (legenda != null) ...[const SizedBox(height: 8), legenda!],
            if (nota != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  nota!,
                  style: const TextStyle(
                    color: Visual.secundario,
                    fontSize: 12,
                  ),
                ),
              ),
            Theme(
              data: Theme.of(context)
                  .copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: const Text(
                  'Ver valores',
                  style: TextStyle(fontSize: 13, color: Visual.azulClaro),
                ),
                children: [
                  for (final (a, b) in valores)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              a,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                          Text(
                            b,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 6),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class LegendaItem extends StatelessWidget {
  const LegendaItem(this.cor, this.texto, {this.icone, super.key});
  final Color cor;
  final String texto;
  final IconData? icone;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icone ?? Icons.square_rounded, size: 12, color: cor),
      const SizedBox(width: 4),
      Flexible(child: Text(texto, style: _estiloEixo.copyWith(fontSize: 12))),
      const SizedBox(width: 12),
    ],
  );
}

Widget _tituloData(double v, TitleMeta meta) {
  if (v != meta.min &&
      v != meta.max &&
      (v - (meta.min + meta.max) / 2).abs() > 0.5 * meta.appliedInterval) {
    return const SizedBox.shrink();
  }
  return SideTitleWidget(
    meta: meta,
    child: Text(formatarDia(_data(v)), style: _estiloEixo),
  );
}

FlTitlesData _titulos({
  required GetTitleWidgetFunction baixo,
  double? intervaloBaixo,
  String Function(double)? formatoEsquerda,
}) => FlTitlesData(
  topTitles: const AxisTitles(),
  rightTitles: const AxisTitles(),
  bottomTitles: AxisTitles(
    sideTitles: SideTitles(
      showTitles: true,
      reservedSize: 24,
      interval: intervaloBaixo,
      getTitlesWidget: baixo,
    ),
  ),
  leftTitles: AxisTitles(
    sideTitles: SideTitles(
      showTitles: true,
      reservedSize: 56,
      getTitlesWidget: (v, meta) => v == meta.max || v == meta.min
          ? const SizedBox.shrink()
          : SideTitleWidget(
              meta: meta,
              child: Text(
                formatoEsquerda?.call(v) ?? v.toStringAsFixed(0),
                style: _estiloEixo,
              ),
            ),
    ),
  ),
);

FlGridData get _grade => FlGridData(
  drawVerticalLine: false,
  getDrawingHorizontalLine: (_) =>
      const FlLine(color: Visual.borda, strokeWidth: 0.6, dashArray: [3, 4]),
);

String _kmPorLitro(double v) => formatarDecimal((v * 10).round(), 1);

/// Evolução do consumo: um ponto por intervalo; atípicos com marcador em
/// cruz (forma, além da cor).
class GraficoConsumo extends StatelessWidget {
  const GraficoConsumo({required this.pontos, super.key});
  final List<PontoConsumo> pontos;

  @override
  Widget build(BuildContext context) {
    final spots = [
      for (final p in pontos) FlSpot(_dias(p.data), p.kmPorLitroValor),
    ];
    final ys = spots.map((s) => s.y);
    final maxY = ys.reduce((a, b) => a > b ? a : b);
    final minY = ys.reduce((a, b) => a < b ? a : b);
    final folga = (maxY - minY) * 0.2 + 1;
    return LineChart(
      LineChartData(
        minY: (minY - folga).clamp(0, double.infinity),
        maxY: maxY + folga,
        gridData: _grade,
        borderData: FlBorderData(show: false),
        titlesData: _titulos(
          baixo: _tituloData,
          intervaloBaixo: spots.length > 1
              ? (spots.last.x - spots.first.x) / 2
              : null,
          formatoEsquerda: _kmPorLitro,
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => Visual.elevada,
            fitInsideHorizontally: true,
            fitInsideVertically: true,
            maxContentWidth: 220,
            getTooltipItems: (toques) => [
              for (final t in toques)
                LineTooltipItem(
                  '${formatarData(pontos[t.spotIndex].data)}\n'
                  '${_kmPorLitro(pontos[t.spotIndex].kmPorLitroValor)} km/L'
                  '${pontos[t.spotIndex].atipico ? '\nPossível consumo atípico' : ''}',
                  _estiloTooltip,
                ),
            ],
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            color: corConsumo,
            barWidth: 2.5,
            isCurved: false,
            dotData: FlDotData(
              getDotPainter: (spot, _, barData, index) => pontos[index].atipico
                  ? FlDotCrossPainter(color: corAtipico, size: 12, width: 3)
                  : FlDotCirclePainter(
                      radius: 4,
                      color: corConsumo,
                      strokeColor: Visual.superficie,
                      strokeWidth: 1.5,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Gastos por mês, empilhando combustível, manutenção e despesas avulsas.
/// Até este número de meses o gráfico cabe na largura; acima, rola na
/// horizontal (a série nunca é truncada).
const mesesSemRolagem = 12;
const _larguraPorMes = 56.0;

class GraficoGastos extends StatelessWidget {
  const GraficoGastos({required this.serie, this.destaque, super.key});
  final List<TotaisMensais> serie;

  /// Mês (ano, mês) do período escolhido, com contorno.
  final (int, int)? destaque;

  @override
  Widget build(BuildContext context) {
    if (serie.length <= mesesSemRolagem) return _grafico();
    return LayoutBuilder(
      builder: (context, c) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        // Começa no fim: os meses mais recentes primeiro.
        reverse: true,
        child: SizedBox(
          width: (serie.length * _larguraPorMes).clamp(c.maxWidth, 1e6),
          child: _grafico(),
        ),
      ),
    );
  }

  Widget _grafico() {
    final muitos = serie.length > mesesSemRolagem;
    final maxCent = serie
        .map((s) => s.despesasCentavos)
        .fold<int>(0, (a, b) => a > b ? a : b);
    final maxY = maxCent == 0 ? 100.0 : maxCent / 100 * 1.15;
    return BarChart(
      BarChartData(
        maxY: maxY,
        gridData: _grade,
        borderData: FlBorderData(show: false),
        alignment: BarChartAlignment.spaceAround,
        titlesData: _titulos(
          baixo: (v, meta) => SideTitleWidget(
            meta: meta,
            child: Text(
              muitos
                  ? '${mesAbreviado(serie[v.toInt()].mes)}/${serie[v.toInt()].ano % 100}'
                  : mesAbreviado(serie[v.toInt()].mes),
              style: _estiloEixo,
            ),
          ),
          intervaloBaixo: 1,
          formatoEsquerda: (v) => 'R\$ ${formatarDecimal(v.round(), 0)}',
        ),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => Visual.elevada,
            fitInsideHorizontally: true,
            fitInsideVertically: true,
            maxContentWidth: 220,
            getTooltipItem: (g, i, rod, r) {
              final s = serie[i];
              return BarTooltipItem(
                '${mesAbreviado(s.mes)}/${s.ano}\n'
                'Combustível ${formatarReais(s.combustivelCentavos)}\n'
                'Manutenção ${formatarReais(s.manutencaoCentavos)}\n'
                'Avulsas ${formatarReais(s.avulsasCentavos)}\n'
                'Total ${formatarReais(s.despesasCentavos)}',
                _estiloTooltip,
              );
            },
          ),
        ),
        barGroups: [
          for (var i = 0; i < serie.length; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: serie[i].despesasCentavos / 100,
                  width: 22,
                  borderRadius: BorderRadius.circular(4),
                  borderSide: destaque == (serie[i].ano, serie[i].mes)
                      ? const BorderSide(color: Visual.texto, width: 2)
                      : BorderSide.none,
                  rodStackItems: [
                    BarChartRodStackItem(
                      0,
                      serie[i].combustivelCentavos / 100,
                      corGasto,
                    ),
                    BarChartRodStackItem(
                      serie[i].combustivelCentavos / 100,
                      (serie[i].combustivelCentavos +
                              serie[i].manutencaoCentavos) /
                          100,
                      corManutencaoGrafico,
                    ),
                    BarChartRodStackItem(
                      (serie[i].combustivelCentavos +
                              serie[i].manutencaoCentavos) /
                          100,
                      serie[i].despesasCentavos / 100,
                      corAvulsaGrafico,
                    ),
                  ],
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Evolução do odômetro; correções têm marcador em losango vazado.
class GraficoOdometro extends StatelessWidget {
  const GraficoOdometro({required this.pontos, super.key});
  final List<PontoOdometro> pontos;

  @override
  Widget build(BuildContext context) {
    final spots = [
      for (final p in pontos)
        FlSpot(_dias(p.leitura.dataHora), p.leitura.km.toDouble()),
    ];
    final ys = spots.map((s) => s.y);
    final maxY = ys.reduce((a, b) => a > b ? a : b);
    final minY = ys.reduce((a, b) => a < b ? a : b);
    final folga = (maxY - minY) * 0.15 + 1;
    return LineChart(
      LineChartData(
        minY: minY - folga,
        maxY: maxY + folga,
        gridData: _grade,
        borderData: FlBorderData(show: false),
        titlesData: _titulos(
          baixo: _tituloData,
          intervaloBaixo: spots.length > 1
              ? (spots.last.x - spots.first.x) / 2
              : null,
          formatoEsquerda: (v) => formatarDecimal(v.round(), 0),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => Visual.elevada,
            fitInsideHorizontally: true,
            fitInsideVertically: true,
            maxContentWidth: 220,
            getTooltipItems: (toques) => [
              for (final t in toques)
                LineTooltipItem(
                  '${formatarData(pontos[t.spotIndex].leitura.dataHora)}\n'
                  '${formatarOdometro(pontos[t.spotIndex].leitura.km)}'
                  '${pontos[t.spotIndex].correcao ? '\nCorreção: ${pontos[t.spotIndex].leitura.motivoCorrecao}' : ''}',
                  _estiloTooltip,
                ),
            ],
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            color: corDistancia,
            barWidth: 2.5,
            dotData: FlDotData(
              getDotPainter: (spot, _, barData, index) => pontos[index].correcao
                  ? FlDotSquarePainter(
                      color: Visual.fundo,
                      size: 10,
                      strokeColor: Visual.texto,
                      strokeWidth: 2,
                    )
                  : FlDotCirclePainter(
                      radius: 3.5,
                      color: corDistancia,
                      strokeColor: Visual.superficie,
                      strokeWidth: 1.5,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Barra horizontal de participação (widgets simples: legível e acessível).
class BarraParticipacao extends StatelessWidget {
  const BarraParticipacao({
    required this.rotulo,
    required this.percentual,
    required this.valor,
    required this.cor,
    super.key,
  });

  final String rotulo;
  final int percentual;
  final String valor;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    final grande = MediaQuery.textScalerOf(context).scale(10) > 13;
    final estiloRotulo = const TextStyle(
      fontSize: 13,
      color: Visual.secundario,
    );
    final estiloPercentual = const TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w700,
    );
    final barra = Stack(
      children: [
        Container(
          height: 16,
          decoration: BoxDecoration(
            color: Visual.elevada,
            borderRadius: BorderRadius.circular(6),
          ),
        ),
        FractionallySizedBox(
          widthFactor: (percentual / 100).clamp(0.02, 1.0),
          child: Container(
            height: 16,
            decoration: BoxDecoration(
              color: cor,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
        ),
      ],
    );
    return Semantics(
      label: '$rotulo, $percentual%, $valor',
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: grande
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(rotulo, style: estiloRotulo)),
                        Text('$percentual%', style: estiloPercentual),
                      ],
                    ),
                    const SizedBox(height: 4),
                    barra,
                  ],
                )
              : Row(
                  children: [
                    SizedBox(
                      width: 112,
                      child: Text(
                        rotulo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: estiloRotulo,
                      ),
                    ),
                    Expanded(child: barra),
                    SizedBox(
                      width: 44,
                      child: Text(
                        '$percentual%',
                        textAlign: TextAlign.end,
                        style: estiloPercentual,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
