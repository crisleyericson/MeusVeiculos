import 'package:flutter/material.dart';

import '../../../nucleo/visual/tema.dart';
import '../../veiculos/apresentacao/formatadores_veiculo.dart';
import '../../veiculos/dominio/calculo_abastecimento.dart';
import '../dominio/historico.dart';
import 'categorias.dart';

const _abreviaturas = [
  'jan.',
  'fev.',
  'mar.',
  'abr.',
  'mai.',
  'jun.',
  'jul.',
  'ago.',
  'set.',
  'out.',
  'nov.',
  'dez.',
];

String formatarDiaMes(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')} ${_abreviaturas[d.month - 1]}';

const _largura = 44.0;

/// Trilho tracejado vertical que costura os lançamentos.
class _Trilho extends CustomPainter {
  const _Trilho();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Visual.borda
      ..strokeWidth = 2;
    const traco = 5.0;
    const vao = 4.0;
    final x = size.width / 2;
    for (var y = 0.0; y < size.height; y += traco + vao) {
      canvas.drawLine(Offset(x, y), Offset(x, y + traco), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

class _Gutter extends StatelessWidget {
  const _Gutter({this.no});
  final Widget? no;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: _largura,
    child: Stack(
      alignment: Alignment.center,
      children: [
        const Positioned.fill(child: CustomPaint(painter: _Trilho())),
        ?no,
      ],
    ),
  );
}

/// Linha de um mês: rótulo e indicadores com dados suficientes.
class CabecalhoMes extends StatelessWidget {
  const CabecalhoMes({required this.resumo, this.capacidadeMl, super.key});

  final ResumoMensal resumo;
  final int? capacidadeMl;

  @override
  Widget build(BuildContext context) {
    final consumo = resumo.consumo;
    final indicadores = <Widget>[
      if (resumo.gastoCentavos != null)
        _Indicador(
          'Gasto com combustível',
          formatarReais(resumo.gastoCentavos!),
          corGasto,
        ),
      if (resumo.distanciaKm != null)
        _Indicador(
          resumo.distanciaEstimada ? 'Percorrido (estimado)' : 'Percorrido',
          formatarOdometro(resumo.distanciaKm),
          corDistancia,
        ),
      if (consumo != null)
        _Indicador(
          'Consumo médio',
          '${formatarDecimal(consumo.kmPorLitroDecimos, 1)} km/L',
          corConsumo,
        ),
      if (consumo != null && capacidadeMl != null && capacidadeMl! > 0)
        _Indicador(
          'Autonomia estimada',
          formatarOdometro(consumo.autonomiaEstimadaKm(capacidadeMl!)),
          corAutonomia,
        ),
      if (consumo != null)
        _Indicador(
          'Entre tanques cheios',
          formatarOdometro(consumo.distanciaMediaEntreCompletosKm),
          corEntreCompletos,
        ),
    ];
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _Gutter(),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(0, 12, Visual.espaco, 4),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Visual.superficie,
                  borderRadius: BorderRadius.circular(Visual.raio),
                  border: Border.all(color: Visual.borda),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formatarMes(DateTime(resumo.ano, resumo.mes))
                          .toUpperCase(),
                      style: const TextStyle(
                        color: Visual.secundario,
                        fontSize: 12.5,
                        letterSpacing: 1.4,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (indicadores.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Wrap(spacing: 18, runSpacing: 10, children: indicadores),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Indicador extends StatelessWidget {
  const _Indicador(this.rotulo, this.valor, this.cor);
  final String rotulo;
  final String valor;
  final Color cor;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$rotulo: $valor',
    excludeSemantics: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          valor,
          style: TextStyle(
            color: cor,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          rotulo,
          style: const TextStyle(color: Visual.secundario, fontSize: 12.5),
        ),
      ],
    ),
  );
}

/// Lançamento com o nó colorido da categoria à esquerda e o valor à direita.
class LinhaLancamento extends StatelessWidget {
  const LinhaLancamento({required this.evento, this.aoTocar, super.key});

  final EventoHistorico evento;
  final VoidCallback? aoTocar;

  ({String titulo, String detalhe, String? valor})
  get _textos => switch (evento) {
    EventoAbastecimento(:final abastecimento) => (
      titulo: abastecimento.combustivel.rotulo,
      detalhe: [
        formatarOdometro(abastecimento.km),
        '${formatarDecimal(abastecimento.quantidadeMilesimos, 3)} ${abastecimento.combustivel.unidade}',
        if (abastecimento.tanqueCheio) 'cheio' else 'parcial',
        ?abastecimento.posto,
      ].join(' · '),
      valor: formatarReais(abastecimento.totalCentavos),
    ),
    EventoManutencao(:final manutencao) => (
      titulo: manutencao.titulo,
      detalhe: [
        manutencao.tipo.rotulo,
        if (manutencao.descricao?.trim().isNotEmpty == true)
          manutencao.categoria.rotulo,
        formatarOdometro(manutencao.km),
        ?manutencao.oficina,
      ].join(' · '),
      valor: formatarReais(manutencao.totalCentavos),
    ),
    EventoDespesa(:final despesa) => (
      titulo: despesa.titulo,
      detalhe: [
        if (despesa.descricao?.trim().isNotEmpty == true)
          despesa.categoria.rotulo,
        if (despesa.km != null) formatarOdometro(despesa.km!),
        ?despesa.forma?.rotulo,
        ?despesa.estabelecimento,
      ].join(' · '),
      valor: '−${formatarReais(despesa.valorCentavos)}',
    ),
    EventoReceita(:final receita) => (
      titulo: receita.titulo,
      detalhe: [
        if (receita.descricao?.trim().isNotEmpty == true)
          receita.categoria.rotulo,
        ?receita.forma?.rotulo,
        ?receita.origem,
      ].join(' · '),
      valor: '+${formatarReais(receita.valorCentavos)}',
    ),
    EventoLeitura(:final leitura) => (
      titulo: leitura.origem.rotulo,
      detalhe: leitura.observacao?.trim().isNotEmpty == true
          ? leitura.observacao!.trim()
          : formatarOdometro(leitura.km),
      valor: formatarOdometro(leitura.km),
    ),
  };

  @override
  Widget build(BuildContext context) {
    final estilo = estiloDe(evento.categoria);
    final t = _textos;
    return InkWell(
      onTap: aoTocar,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Gutter(
              no: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: estilo.cor,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  estilo.icone,
                  size: 21,
                  color: const Color(0xFF0B0F16),
                  semanticLabel: evento.categoria.rotulo,
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.titulo,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                          if (t.detalhe.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              t.detalhe,
                              style: const TextStyle(
                                color: Visual.secundario,
                                fontSize: 13.5,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        if (t.valor != null)
                          Text(
                            t.valor!,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                        const SizedBox(height: 3),
                        Text(
                          formatarDiaMes(evento.dataHora),
                          style: const TextStyle(
                            color: Visual.secundario,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: Visual.espaco),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
