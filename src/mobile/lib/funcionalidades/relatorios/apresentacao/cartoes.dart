import 'package:flutter/material.dart';

import '../../../nucleo/formatacao/numeros.dart';
import '../../../nucleo/visual/tema.dart';
import '../dominio/indicadores.dart';
import '../dominio/periodo.dart';
import 'graficos.dart';

class MensagemRelatorio extends StatelessWidget {
  const MensagemRelatorio(this.texto, {super.key});
  final String texto;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(Visual.margem),
      child: Text(
        texto,
        textAlign: TextAlign.center,
        style: const TextStyle(color: Visual.secundario, fontSize: 15),
      ),
    ),
  );
}

class FiltroVeiculo extends StatelessWidget {
  const FiltroVeiculo({
    required this.chave,
    required this.rotulo,
    required this.aoTocar,
    super.key,
  });
  final Key chave;
  final String rotulo;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Veículo: $rotulo',
    child: InkWell(
      key: chave,
      borderRadius: BorderRadius.circular(Visual.raio),
      onTap: aoTocar,
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: Visual.superficie,
          border: Border.all(color: Visual.borda),
          borderRadius: BorderRadius.circular(Visual.raio),
        ),
        child: Row(
          children: [
            const Icon(Icons.directions_car_outlined, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                rotulo,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            const Icon(Icons.arrow_drop_down),
          ],
        ),
      ),
    ),
  );
}

class FiltroPeriodo extends StatelessWidget {
  const FiltroPeriodo({
    required this.tipo,
    required this.aoEscolher,
    super.key,
  });
  final TipoPeriodo tipo;
  final ValueChanged<TipoPeriodo> aoEscolher;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 4,
    children: [
      for (final t in TipoPeriodo.values)
        ChoiceChip(
          key: Key('relatorios_periodo_${t.name}'),
          label: Text(t.rotulo),
          selected: tipo == t,
          onSelected: (_) => aoEscolher(t),
          materialTapTargetSize: MaterialTapTargetSize.padded,
        ),
    ],
  );
}

class TextoVariacao extends StatelessWidget {
  const TextoVariacao({
    required this.variacao,
    required this.formatar,
    this.semBase = 'Sem base para comparar',
    super.key,
  });

  final Variacao variacao;
  final String Function(int) formatar;

  /// Texto quando o período de referência não tem valor utilizável.
  final String semBase;

  @override
  Widget build(BuildContext context) {
    final ref = variacao.referencia;
    final p = variacao.percentual;
    final String texto;
    if (ref == null) {
      texto = semBase;
    } else if (p == null) {
      texto = 'Sem referência (anterior: ${formatar(ref)})';
    } else {
      final seta = p > 0
          ? '▲'
          : p < 0
          ? '▼'
          : '=';
      texto = '$seta ${p > 0 ? '+' : ''}$p% · anterior ${formatar(ref)}';
    }
    return Text(
      texto,
      style: const TextStyle(color: Visual.secundario, fontSize: 12),
    );
  }
}

BoxDecoration get _moldura => BoxDecoration(
  color: Visual.superficie,
  borderRadius: BorderRadius.circular(Visual.raio),
);

const _estiloTitulo = TextStyle(
  color: Visual.secundario,
  fontWeight: FontWeight.w600,
  fontSize: 12,
);

class CartaoTotal extends StatelessWidget {
  const CartaoTotal({
    required this.chave,
    required this.gastos,
    required this.variacao,
    super.key,
  });

  final Key chave;
  final Gastos gastos;
  final Variacao? variacao;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(14),
    decoration: _moldura,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Total registrado no app', style: _estiloTitulo),
        Text(
          formatarReais(gastos.totalCentavos),
          key: chave,
          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
        ),
        if (variacao != null)
          TextoVariacao(variacao: variacao!, formatar: formatarReais),
        const SizedBox(height: 4),
        const Text(
          'Soma de abastecimentos e manutenções. Não inclui despesas avulsas.',
          style: TextStyle(color: Visual.secundario, fontSize: 11.5),
        ),
      ],
    ),
  );
}

class Indicador extends StatelessWidget {
  const Indicador({
    required this.titulo,
    required this.valor,
    required this.cor,
    this.nota,
    this.variacao,
    super.key,
  });

  final String titulo;
  final String valor;
  final Color cor;
  final String? nota;
  final Widget? variacao;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(14),
    decoration: _moldura,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(titulo, style: _estiloTitulo),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            valor,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: cor,
            ),
          ),
        ),
        if (variacao != null) ...[const SizedBox(height: 2), variacao!],
        if (nota != null) ...[
          const SizedBox(height: 4),
          Text(
            nota!,
            style: const TextStyle(color: Visual.secundario, fontSize: 11.5),
          ),
        ],
      ],
    ),
  );
}

class IndicadorIndisponivel extends StatelessWidget {
  const IndicadorIndisponivel({
    required this.titulo,
    required this.motivo,
    super.key,
  });
  final String titulo;
  final String motivo;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(14),
    decoration: _moldura,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(titulo, style: _estiloTitulo),
        const SizedBox(height: 2),
        const Text(
          'Indisponível',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: Visual.secundario,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          motivo,
          style: const TextStyle(color: Visual.secundario, fontSize: 11.5),
        ),
      ],
    ),
  );
}

class AvisoAtipicos extends StatelessWidget {
  const AvisoAtipicos({
    required this.chave,
    required this.quantidade,
    required this.total,
    required this.ignorando,
    required this.aoAlternar,
    this.doPeriodoAnterior = false,
    super.key,
  });

  /// Os atípicos contados são do período de referência (o atual não tem).
  final bool doPeriodoAnterior;
  final Key chave;
  final int quantidade;
  final int total;
  final bool ignorando;
  final ValueChanged<bool> aoAlternar;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Material(
      color: Visual.superficie,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Visual.raio),
        side: BorderSide(color: corAtipico.withValues(alpha: 0.5)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 6, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              doPeriodoAnterior
                  ? '$quantidade de $total intervalos do período anterior pode ser um consumo atípico'
                  : '$quantidade de $total intervalos pode ser um consumo atípico',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
            const SizedBox(height: 2),
            const Text(
              'Estão fora de 50%–200% da mediana do veículo. Não significa erro e nenhum registro foi alterado. A média padrão é a mesma do Início.',
              style: TextStyle(color: Visual.secundario, fontSize: 11.5),
            ),
            SwitchListTile(
              key: chave,
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: const Text(
                'Ignorar atípicos na média',
                style: TextStyle(fontSize: 13),
              ),
              value: ignorando,
              onChanged: aoAlternar,
            ),
          ],
        ),
      ),
    ),
  );
}

/// Dois cartões lado a lado; empilhados quando a fonte do sistema é grande,
/// para não quebrar palavras ao meio.
class ParDeCartoes extends StatelessWidget {
  const ParDeCartoes({
    required this.primeiro,
    required this.segundo,
    super.key,
  });
  final Widget primeiro;
  final Widget segundo;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.textScalerOf(context).scale(10) > 13) {
      return Column(children: [primeiro, segundo]);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: primeiro),
        const SizedBox(width: 10),
        Expanded(child: segundo),
      ],
    );
  }
}
