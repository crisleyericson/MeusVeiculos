import 'package:flutter/material.dart';

import '../../../nucleo/formatacao/numeros.dart';
import '../../../nucleo/visual/tema.dart';
import '../dominio/indicadores.dart';
import '../dominio/indicadores_financeiros.dart';
import 'cartoes.dart' show TextoVariacao;

const _corDespesa = Color(0xFFFBBF24);
const _corReceita = Visual.sucesso;
const _corManutencao = Color(0xFFA78BFA);
const _corAvulsa = Color(0xFFF472B6);

/// R$ 0,896 (3 casas), com sinal quando negativo.
String formatarReaisMilesimos(int milesimos) =>
    '${milesimos < 0 ? '− ' : ''}R\$ ${formatarDecimal(milesimos.abs(), 3)}';

String _sinalReais(int centavos) =>
    '${centavos < 0
        ? '− '
        : centavos > 0
        ? '+ '
        : ''}'
    '${formatarReais(centavos.abs())}';

const _titulo = TextStyle(
  color: Visual.secundario,
  fontWeight: FontWeight.w600,
  fontSize: 12,
);

class _Moldura extends StatelessWidget {
  const _Moldura({required this.filhos, this.chave});
  final List<Widget> filhos;
  final Key? chave;

  @override
  Widget build(BuildContext context) => Padding(
    key: chave,
    padding: const EdgeInsets.only(bottom: 10),
    child: Material(
      color: Visual.superficie,
      borderRadius: BorderRadius.circular(Visual.raio),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: filhos,
        ),
      ),
    ),
  );
}

Widget _valor(String texto, {Key? chave, Color? cor, double tamanho = 24}) =>
    FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(
        texto,
        key: chave,
        style: TextStyle(
          fontSize: tamanho,
          fontWeight: FontWeight.w800,
          color: cor,
        ),
      ),
    );

/// Cartões financeiros dos relatórios: despesas totais, combustível,
/// manutenção, despesas avulsas, receitas, saldo, custo bruto e resultado
/// líquido por km, distribuições e evolução mensal. Só exibe; o cálculo vem de
/// [RelatorioFinanceiro]. Receitas, saldo e resultado líquido aparecem apenas
/// quando há receitas no período (decisão F9).
class PainelFinanceiro extends StatelessWidget {
  const PainelFinanceiro({required this.relatorio, super.key});

  final RelatorioFinanceiro relatorio;

  @override
  Widget build(BuildContext context) {
    final a = relatorio.atual;
    final r = a.resumo;
    final c = a.custo;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Moldura(
          filhos: [
            const Text('Despesas totais registradas', style: _titulo),
            _valor(
              formatarReais(r.despesasTotaisCentavos),
              chave: const Key('fin_despesas_totais'),
              cor: _corDespesa,
              tamanho: 28,
            ),
            TextoVariacao(
              variacao: relatorio.despesasTotais,
              formatar: formatarReais,
            ),
            const SizedBox(height: 4),
            const Text(
              'Combustível + manutenção + despesas avulsas. Não inclui '
              'depreciação nem lançamentos não registrados.',
              style: TextStyle(color: Visual.secundario, fontSize: 11.5),
            ),
          ],
        ),
        _DoisCartoes(
          esquerda: _Moldura(
            filhos: [
              const Text('Combustível', style: _titulo),
              _valor(
                formatarReais(r.combustivelCentavos),
                chave: const Key('fin_combustivel'),
                tamanho: 18,
              ),
            ],
          ),
          direita: _Moldura(
            filhos: [
              const Text('Manutenção', style: _titulo),
              _valor(
                formatarReais(r.manutencaoCentavos),
                chave: const Key('fin_manutencao'),
                tamanho: 18,
              ),
            ],
          ),
        ),
        _Moldura(
          filhos: [
            const Text('Despesas avulsas', style: _titulo),
            _valor(
              formatarReais(r.avulsasCentavos),
              chave: const Key('fin_avulsas'),
              tamanho: 18,
            ),
            TextoVariacao(variacao: relatorio.avulsas, formatar: formatarReais),
          ],
        ),
        if (r.temReceitas) ...[
          _Moldura(
            filhos: [
              const Text('Receitas', style: _titulo),
              _valor(
                formatarReais(r.receitasCentavos),
                chave: const Key('fin_receitas'),
                cor: _corReceita,
                tamanho: 22,
              ),
              TextoVariacao(
                variacao: relatorio.receitas,
                formatar: formatarReais,
              ),
              if (r.reembolsosCentavos > 0)
                Text(
                  'Operacionais ${formatarReais(r.receitasOperacionaisCentavos)}'
                  ' · reembolsos ${formatarReais(r.reembolsosCentavos)}',
                  key: const Key('fin_receitas_tipos'),
                  style: const TextStyle(
                    color: Visual.secundario,
                    fontSize: 11.5,
                  ),
                ),
            ],
          ),
          _Moldura(
            filhos: [
              const Text(
                'Saldo financeiro (receitas − despesas)',
                style: _titulo,
              ),
              _valor(
                _sinalReais(r.saldoCentavos),
                chave: const Key('fin_saldo'),
                cor: r.saldoCentavos < 0 ? Visual.erro : _corReceita,
                tamanho: 24,
              ),
              Text(
                r.saldoCentavos < 0
                    ? 'Saldo negativo'
                    : r.saldoCentavos > 0
                    ? 'Saldo positivo'
                    : 'Saldo zerado',
                style: const TextStyle(color: Visual.secundario, fontSize: 12),
              ),
              TextoVariacao(
                variacao: relatorio.saldo,
                formatar: _sinalReais,
                semBase: 'Sem referência',
              ),
            ],
          ),
        ] else
          const _Moldura(
            chave: Key('fin_sem_receitas'),
            filhos: [
              Text('Receitas e saldo', style: _titulo),
              SizedBox(height: 4),
              Text(
                'Sem receitas neste período. Use “Registrar receita” se o '
                'veículo gera renda (serviços, entregas, aluguel).',
                style: TextStyle(color: Visual.secundario, fontSize: 12.5),
              ),
            ],
          ),
        _Moldura(
          chave: const Key('fin_custo_bruto'),
          filhos: [
            const Text('Custo bruto por km (só despesas)', style: _titulo),
            if (c.brutoMilesimos == null) ...[
              _valor('Indisponível', tamanho: 20),
              Text(
                c.motivo ?? '',
                style: const TextStyle(color: Visual.secundario, fontSize: 12),
              ),
            ] else ...[
              _valor(
                '${formatarReaisMilesimos(c.brutoMilesimos!)}/km',
                chave: const Key('fin_bruto_valor'),
                tamanho: 20,
              ),
              Text(
                'Só combustível: '
                '${formatarReaisMilesimos(c.combustivelMilesimos!)}/km',
                style: const TextStyle(color: Visual.secundario, fontSize: 12),
              ),
              if (c.estado == EstadoCusto.amostraPequena)
                const Text(
                  'Amostra pequena (menos de $minimoKmCustoConfiavel km)',
                  key: Key('fin_amostra_pequena'),
                  style: TextStyle(color: Visual.secundario, fontSize: 12),
                ),
              TextoVariacao(
                variacao: relatorio.custoBruto,
                formatar: formatarReaisMilesimos,
              ),
            ],
          ],
        ),
        if (r.temReceitas)
          _Moldura(
            chave: const Key('fin_custo_liquido'),
            filhos: [
              const Text(
                'Resultado líquido por km (receitas − despesas)',
                style: _titulo,
              ),
              if (c.liquidoMilesimos == null) ...[
                _valor('Indisponível', tamanho: 20),
                Text(
                  c.motivo ?? '',
                  style: const TextStyle(
                    color: Visual.secundario,
                    fontSize: 12,
                  ),
                ),
              ] else ...[
                _valor(
                  '${c.liquidoMilesimos! > 0 ? '+ ' : ''}'
                  '${formatarReaisMilesimos(c.liquidoMilesimos!)}/km',
                  chave: const Key('fin_liquido_valor'),
                  cor: c.liquidoMilesimos! < 0 ? Visual.erro : _corReceita,
                  tamanho: 20,
                ),
                TextoVariacao(
                  variacao: relatorio.resultadoLiquido,
                  formatar: formatarReaisMilesimos,
                  semBase: 'Sem referência',
                ),
              ],
            ],
          ),
        if (r.distribuicaoDespesas.isNotEmpty)
          _Moldura(
            chave: const Key('fin_distribuicao_despesas'),
            filhos: [
              const Text('Despesas por tipo', style: _titulo),
              for (final p in r.distribuicaoDespesas)
                BarraDistribuicao(
                  parte: p,
                  cor: switch (p.chave) {
                    'manutencao' => _corManutencao,
                    'avulsas' => _corAvulsa,
                    _ => _corDespesa,
                  },
                ),
              if (r.distribuicaoAvulsas.isNotEmpty) ...[
                const SizedBox(height: 8),
                const Text('Despesas avulsas por categoria', style: _titulo),
                for (final p in r.distribuicaoAvulsas)
                  BarraDistribuicao(parte: p, cor: _corAvulsa),
              ],
            ],
          ),
        if (r.distribuicaoReceitas.isNotEmpty)
          _Moldura(
            chave: const Key('fin_distribuicao_receitas'),
            filhos: [
              const Text('Receitas por categoria', style: _titulo),
              for (final p in r.distribuicaoReceitas)
                BarraDistribuicao(parte: p, cor: _corReceita),
            ],
          ),
        if (relatorio.serie.isNotEmpty)
          GraficoDespesasReceitas(serie: relatorio.serie),
      ],
    );
  }
}

/// Barra horizontal com o percentual por extenso (sem depender de cor).
/// Marca o que é reembolso sem depender de cor, sem repetir a palavra quando
/// o próprio rótulo já a diz ("Reembolso").
String _rotuloParte(ParteDistribuicao parte) =>
    parte.reembolso && !parte.rotulo.toLowerCase().contains('reembolso')
    ? '${parte.rotulo} (reembolso)'
    : parte.rotulo;

class BarraDistribuicao extends StatelessWidget {
  const BarraDistribuicao({required this.parte, required this.cor, super.key});

  final ParteDistribuicao parte;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    // Com fonte ampliada as larguras fixas quebrariam palavras e números:
    // empilha rótulo, barra e valor.
    final ampliada = MediaQuery.textScalerOf(context).scale(12) / 12 > 1.3;
    final rotulo = Text(
      _rotuloParte(parte),
      style: const TextStyle(color: Visual.secundario, fontSize: 12),
    );
    final valor = Text(
      '${formatarReais(parte.centavos)} · ${parte.percentual}%',
      key: const Key('valor_distribuicao'),
      textAlign: TextAlign.right,
      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
    );
    final barra = ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: LinearProgressIndicator(
        value: parte.percentual / 100,
        minHeight: 14,
        color: cor,
        backgroundColor: Visual.elevada,
      ),
    );
    return Semantics(
      label:
          '${_rotuloParte(parte)}: '
          '${formatarReais(parte.centavos)}, ${parte.percentual} por cento',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: ampliada
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  rotulo,
                  const SizedBox(height: 4),
                  barra,
                  const SizedBox(height: 4),
                  valor,
                ],
              )
            : Row(
                children: [
                  SizedBox(width: 120, child: rotulo),
                  Expanded(child: barra),
                  SizedBox(width: 92, child: valor),
                ],
              ),
      ),
    );
  }
}

String _mesCurto(TotaisMensais m) {
  const nomes = [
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
  ];
  return '${nomes[m.mes - 1]}/${m.ano % 100}';
}

/// Evolução mensal de despesas × receitas, com resumo para leitor de tela e
/// tabela equivalente. Barras simples: despesas à esquerda, receitas à direita.
class GraficoDespesasReceitas extends StatelessWidget {
  const GraficoDespesasReceitas({required this.serie, super.key});

  final List<TotaisMensais> serie;

  @override
  Widget build(BuildContext context) {
    var maximo = 0;
    for (final m in serie) {
      if (m.despesasCentavos > maximo) maximo = m.despesasCentavos;
      if (m.receitasCentavos > maximo) maximo = m.receitasCentavos;
    }
    final ultimo = serie.last;
    final resumo =
        'Evolução mensal. ${_mesCurto(ultimo)}: despesas de '
        '${formatarReais(ultimo.despesasCentavos)} e receitas de '
        '${formatarReais(ultimo.receitasCentavos)}.';
    return _Moldura(
      chave: const Key('fin_grafico'),
      filhos: [
        const Text('Evolução mensal: despesas × receitas', style: _titulo),
        const SizedBox(height: 8),
        Semantics(
          label: resumo,
          excludeSemantics: true,
          child: SizedBox(
            height: 130,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final m in serie)
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _Barra(m.despesasCentavos, maximo, _corDespesa),
                              const SizedBox(width: 2),
                              _Barra(m.receitasCentavos, maximo, _corReceita),
                            ],
                          ),
                        ),
                        Text(
                          _mesCurto(m),
                          style: const TextStyle(
                            color: Visual.secundario,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        const Wrap(
          spacing: 12,
          children: [
            _Legenda(_corDespesa, 'Despesas (esquerda)'),
            _Legenda(_corReceita, 'Receitas (direita)'),
          ],
        ),
        ExpansionTile(
          key: const Key('fin_grafico_tabela'),
          tilePadding: EdgeInsets.zero,
          title: const Text('Ver em tabela', style: TextStyle(fontSize: 13)),
          children: [
            Table(
              columnWidths: const {0: FlexColumnWidth(1.1)},
              children: [
                const TableRow(
                  children: [
                    Text('Mês', style: _titulo),
                    Text(
                      'Despesas',
                      style: _titulo,
                      textAlign: TextAlign.right,
                    ),
                    Text(
                      'Receitas',
                      style: _titulo,
                      textAlign: TextAlign.right,
                    ),
                    Text('Saldo', style: _titulo, textAlign: TextAlign.right),
                  ],
                ),
                for (final m in serie)
                  TableRow(
                    children: [
                      Text(_mesCurto(m), style: const TextStyle(fontSize: 12)),
                      Text(
                        formatarDecimal(m.despesasCentavos, 2),
                        textAlign: TextAlign.right,
                        style: const TextStyle(fontSize: 12),
                      ),
                      Text(
                        formatarDecimal(m.receitasCentavos, 2),
                        textAlign: TextAlign.right,
                        style: const TextStyle(fontSize: 12),
                      ),
                      Text(
                        _sinalReais(m.saldoCentavos).replaceFirst('R\$ ', ''),
                        textAlign: TextAlign.right,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

class _Barra extends StatelessWidget {
  const _Barra(this.centavos, this.maximo, this.cor);
  final int centavos;
  final int maximo;
  final Color cor;

  @override
  Widget build(BuildContext context) => Flexible(
    child: FractionallySizedBox(
      heightFactor: maximo == 0 ? 0 : centavos / maximo,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 14),
        decoration: BoxDecoration(
          color: cor,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
    ),
  );
}

class _Legenda extends StatelessWidget {
  const _Legenda(this.cor, this.texto);
  final Color cor;
  final String texto;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: cor,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
      const SizedBox(width: 4),
      Flexible(
        child: Text(
          texto,
          style: const TextStyle(color: Visual.secundario, fontSize: 11),
        ),
      ),
    ],
  );
}

/// Dois cartões lado a lado; empilhados quando a fonte é ampliada ou a largura
/// é estreita (títulos como "Combustível" não podem quebrar no meio).
class _DoisCartoes extends StatelessWidget {
  const _DoisCartoes({required this.esquerda, required this.direita});

  final Widget esquerda;
  final Widget direita;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, caixa) {
      final ampliada = MediaQuery.textScalerOf(context).scale(12) / 12 > 1.3;
      if (ampliada || caixa.maxWidth < 300) {
        return Column(
          key: const Key('cartoes_empilhados'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [esquerda, const SizedBox(height: 10), direita],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: esquerda),
          const SizedBox(width: 10),
          Expanded(child: direita),
        ],
      );
    },
  );
}
