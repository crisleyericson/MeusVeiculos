import 'package:flutter/material.dart';

import '../../../nucleo/formatacao/limites_data.dart';
import '../../../nucleo/formatacao/numeros.dart';
import '../../../nucleo/visual/tema.dart';
import '../../inicio/apresentacao/categorias.dart';
import '../../veiculos/apresentacao/estado_garagem.dart';
import '../../veiculos/apresentacao/formatadores_veiculo.dart';
import '../../veiculos/dados/registros_locais.dart';
import '../../veiculos/dominio/veiculo.dart';
import '../dados/carregador_relatorio.dart';
import '../dominio/indicadores.dart';
import '../dominio/periodo.dart';
import 'cartoes.dart';
import 'graficos.dart';

const chaveRelatoriosPage = Key('relatorios_page');
const chaveRelatoriosVeiculo = Key('relatorios_veiculo');
const chaveRelatoriosVazio = Key('relatorios_vazio');
const chaveRelatoriosTotal = Key('relatorios_total');
const chaveRelatoriosIgnorarAtipicos = Key('relatorios_ignorar_atipicos');
const chaveRelatoriosProximo = Key('relatorios_proximo');
const chaveRelatoriosAnterior = Key('relatorios_anterior');

/// Valor interno da opção "Todos os veículos" no filtro.
const _idTodos = '*todos*';

String _apelido(Veiculo v) => v.apelido ?? v.placaNormalizada ?? 'Veículo';

/// Relatórios e indicadores (somente leitura).
class RelatoriosPage extends StatefulWidget {
  const RelatoriosPage({
    required this.controlador,
    required this.registros,
    this.veiculoInicialId,
    this.relogio = DateTime.now,
    super.key = chaveRelatoriosPage,
  });

  final ControladorGaragem controlador;
  final RegistrosLocais registros;
  final String? veiculoInicialId;
  final DateTime Function() relogio;

  @override
  State<RelatoriosPage> createState() => _RelatoriosPageState();
}

class _RelatoriosPageState extends State<RelatoriosPage> {
  late final CarregadorRelatorio _carregador = CarregadorRelatorio(
    widget.registros,
  );
  List<Veiculo> _veiculos = const [];
  String? _escolhido;
  TipoPeriodo _tipo = TipoPeriodo.mensal;
  late DateTime _referencia = DateTime(
    widget.relogio().year,
    widget.relogio().month,
  );
  Periodo? _personalizado;
  bool _ignorarAtipicos = false;
  DadosRelatorio? _dados;
  bool _carregando = true;
  String? _erro;

  DateTime get _agora => widget.relogio();
  bool get _ehTodos => _escolhido == _idTodos;

  @override
  void initState() {
    super.initState();
    final estado = widget.controlador.estado;
    if (estado is GaragemComDados) _veiculos = estado.veiculos;
    final ids = _veiculos.map((v) => v.id);
    _escolhido = ids.contains(widget.veiculoInicialId)
        ? widget.veiculoInicialId
        : (_veiculos.where((v) => v.principal).firstOrNull ??
                  _veiculos.firstOrNull)
              ?.id;
    if (_escolhido == null) {
      _carregando = false;
    } else {
      _carregar();
    }
  }

  Future<void> _carregar() async {
    final id = _escolhido;
    if (id == null) return;
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final dados = id == _idTodos
          ? await _carregador.todos(_veiculos.map((v) => v.id))
          : await _carregador.veiculo(id);
      if (!mounted || _escolhido != id) return;
      setState(() {
        _dados = dados;
        _carregando = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _carregando = false;
          _erro = 'Não foi possível carregar os relatórios.';
        });
      }
    }
  }

  Periodo get _periodo => switch (_tipo) {
    TipoPeriodo.mensal => Periodo.mensal(_referencia.year, _referencia.month),
    TipoPeriodo.anual => Periodo.anual(_referencia.year),
    TipoPeriodo.personalizado =>
      _personalizado ?? Periodo.mensal(_agora.year, _agora.month),
    TipoPeriodo.tudo => Periodo.tudo(),
  };

  bool get _noPresente => _periodo.fimExclusivo.isAfter(_agora);

  void _mover(int passo) => setState(() {
    _referencia = _tipo == TipoPeriodo.anual
        ? DateTime(_referencia.year + passo)
        : DateTime(_referencia.year, _referencia.month + passo);
  });

  Future<void> _escolherIntervalo() async {
    final agora = _agora;
    final hoje = DateTime(agora.year, agora.month, agora.day);
    final r = await showDateRangePicker(
      context: context,
      firstDate: primeiraDataPermitida,
      lastDate: hoje,
      initialDateRange: intervaloInicialSeletor(_periodo, agora),
      helpText: 'Período do relatório',
      saveText: 'Aplicar',
    );
    if (r == null || !mounted) return;
    setState(() {
      _personalizado = Periodo.personalizado(r.start, r.end);
      _tipo = TipoPeriodo.personalizado;
    });
  }

  void _trocarTipo(TipoPeriodo t) {
    if (t == TipoPeriodo.personalizado) {
      _escolherIntervalo();
      return;
    }
    setState(() => _tipo = t);
  }

  Future<void> _escolherVeiculo() async {
    final id = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Visual.superficie,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final v in _veiculos)
              ListTile(
                title: Text(_apelido(v)),
                selected: v.id == _escolhido,
                onTap: () => Navigator.pop(c, v.id),
              ),
            if (_veiculos.length > 1)
              ListTile(
                title: const Text('Todos os veículos'),
                subtitle: const Text('Somente gastos e distribuição'),
                selected: _ehTodos,
                onTap: () => Navigator.pop(c, _idTodos),
              ),
          ],
        ),
      ),
    );
    if (id == null || id == _escolhido) return;
    setState(() {
      _escolhido = id;
      _dados = null;
    });
    await _carregar();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Relatórios')),
    body: _corpo(),
  );

  Widget _corpo() {
    if (_veiculos.isEmpty) {
      return const MensagemRelatorio(
        'Cadastre um veículo na Garagem para ver relatórios.',
      );
    }
    final veiculo = _veiculos.where((v) => v.id == _escolhido).firstOrNull;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        Visual.espaco,
        8,
        Visual.espaco,
        Visual.margem,
      ),
      children: [
        FiltroVeiculo(
          chave: chaveRelatoriosVeiculo,
          rotulo: _ehTodos
              ? 'Todos os veículos'
              : _apelido(veiculo ?? _veiculos.first),
          aoTocar: _escolherVeiculo,
        ),
        const SizedBox(height: 10),
        FiltroPeriodo(tipo: _tipo, aoEscolher: _trocarTipo),
        if (_tipo != TipoPeriodo.tudo) _navegador(),
        const SizedBox(height: 8),
        if (_erro != null)
          MensagemRelatorio(_erro!)
        else if (_carregando || _dados == null)
          const Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator()),
          )
        else
          ..._conteudo(_dados!),
      ],
    );
  }

  Widget _navegador() {
    final p = _periodo;
    final texto = switch (_tipo) {
      TipoPeriodo.mensal => formatarMes(p.inicio),
      TipoPeriodo.anual => '${p.inicio.year}',
      _ => '${formatarData(p.inicio)} a ${formatarData(p.ultimoDia)}',
    };
    final navega = _tipo == TipoPeriodo.mensal || _tipo == TipoPeriodo.anual;
    return Row(
      children: [
        IconButton(
          key: chaveRelatoriosAnterior,
          tooltip: 'Período anterior',
          onPressed: navega ? () => _mover(-1) : null,
          icon: const Icon(Icons.chevron_left),
        ),
        Expanded(
          child: Center(
            child: _tipo == TipoPeriodo.personalizado
                ? TextButton(onPressed: _escolherIntervalo, child: Text(texto))
                : Text(
                    texto,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
          ),
        ),
        IconButton(
          key: chaveRelatoriosProximo,
          tooltip: 'Próximo período',
          onPressed: navega && !_noPresente ? () => _mover(1) : null,
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }

  List<Widget> _conteudo(DadosRelatorio dados) {
    final periodo = _periodo;
    final r = montarRelatorio(
      dados,
      periodo,
      _agora,
      veiculoUnico: !_ehTodos,
      ignorarAtipicos: _ignorarAtipicos,
    );
    final a = r.atual;
    final semRegistros = _ehTodos
        ? a.gastos.registros == 0
        : a.gastos.registros == 0 &&
              !a.distancia.disponivel &&
              r.odometro.isEmpty;
    if (semRegistros) {
      return [
        Container(
          key: chaveRelatoriosVazio,
          padding: const EdgeInsets.all(28),
          child: Column(
            children: [
              const Text(
                'Sem registros neste período',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              const Text(
                'Escolha outro período ou veja todo o histórico.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Visual.secundario),
              ),
              if (_tipo != TipoPeriodo.tudo) ...[
                const SizedBox(height: 14),
                OutlinedButton(
                  onPressed: () => setState(() => _tipo = TipoPeriodo.tudo),
                  child: const Text('Ver todo o histórico'),
                ),
              ],
            ],
          ),
        ),
      ];
    }
    final ref = r.referencia;
    final refPeriodo = periodo.anteriorEquivalente(_agora);
    return [
      if (refPeriodo != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            'Comparado a ${formatarData(refPeriodo.inicio)} – ${formatarData(refPeriodo.ultimoDia)}',
            style: const TextStyle(color: Visual.secundario, fontSize: 12),
          ),
        ),
      CartaoTotal(
        chave: chaveRelatoriosTotal,
        gastos: a.gastos,
        variacao: ref == null
            ? null
            : Variacao(a.gastos.totalCentavos, ref.gastos.totalCentavos),
      ),
      ParDeCartoes(
        primeiro: Indicador(
          titulo: 'Abastecimentos',
          valor: formatarReais(a.gastos.abastecimentosCentavos),
          cor: corGasto,
          variacao: ref == null
              ? null
              : TextoVariacao(
                  variacao: Variacao(
                    a.gastos.abastecimentosCentavos,
                    ref.gastos.abastecimentosCentavos,
                  ),
                  formatar: formatarReais,
                ),
        ),
        segundo: Indicador(
          titulo: 'Manutenções',
          valor: formatarReais(a.gastos.manutencoesCentavos),
          cor: corManutencaoGrafico,
          variacao: ref == null
              ? null
              : TextoVariacao(
                  variacao: Variacao(
                    a.gastos.manutencoesCentavos,
                    ref.gastos.manutencoesCentavos,
                  ),
                  formatar: formatarReais,
                ),
        ),
      ),
      if (_ehTodos)
        const IndicadorIndisponivel(
          titulo: 'Consumo, distância e custo por km',
          motivo: 'Selecione um veículo: estes indicadores não são somados entre veículos.',
        )
      else
        ..._indicadoresVeiculo(r),
      ..._graficos(r),
      ..._distribuicao(a.gastos),
    ];
  }

  List<Widget> _indicadoresVeiculo(Relatorio r) {
    final a = r.atual;
    final ref = r.referencia;
    final consumo = r.consumoExibido;
    final alternativa = r.ignoraAtipicos && a.temAtipicos;
    String km(int d) => '${formatarDecimal(d, 1)} km/L';
    final refConsumo = r.consumoReferenciaExibido;
    // O filtro vale para cada período por si: só a referência pode ter atípicos.
    final refSoAtipicos =
        r.ignoraAtipicos &&
        ref != null &&
        ref.temAtipicos &&
        refConsumo == null;
    final soReferenciaFiltrada =
        r.ignoraAtipicos &&
        !a.temAtipicos &&
        (ref?.temAtipicos ?? false) &&
        !refSoAtipicos;
    return [
      ParDeCartoes(
        primeiro: consumo == null
            ? IndicadorIndisponivel(
                titulo: 'Consumo médio',
                motivo: alternativa
                    ? 'Todos os intervalos do período são possíveis atípicos: sem média alternativa. Desative a opção para ver a média padrão.'
                    : a.motivoConsumoIndisponivel ?? 'Indisponível.',
              )
            : Indicador(
                titulo: alternativa
                    ? 'Consumo médio (sem atípicos)'
                    : 'Consumo médio',
                valor: km(consumo.kmPorLitroDecimos),
                cor: corConsumo,
                nota: alternativa
                    ? 'Alternativo: difere da média do Início.'
                    : (soReferenciaFiltrada
                          ? 'Sem atípicos no período; o anterior foi comparado sem os seus atípicos.'
                          : null),
                variacao: ref == null
                    ? null
                    : TextoVariacao(
                        variacao: Variacao(
                          consumo.kmPorLitroDecimos,
                          refConsumo?.kmPorLitroDecimos,
                        ),
                        formatar: km,
                        semBase: refSoAtipicos
                            ? 'Sem base: todos os intervalos do período anterior são possíveis atípicos'
                            : 'Sem base para comparar',
                      ),
              ),
        segundo: _cartaoDistancia(a, ref),
      ),
      _cartaoCusto(a, ref),
      if (a.temAtipicos || (ref?.temAtipicos ?? false))
        AvisoAtipicos(
          chave: chaveRelatoriosIgnorarAtipicos,
          quantidade: a.temAtipicos
              ? a.intervalos.where(r.analise.atipico).length
              : ref!.intervalos.where(r.analise.atipico).length,
          total: a.temAtipicos ? a.intervalos.length : ref!.intervalos.length,
          doPeriodoAnterior: !a.temAtipicos,
          ignorando: _ignorarAtipicos,
          aoAlternar: (v) => setState(() => _ignorarAtipicos = v),
        ),
    ];
  }

  Widget _cartaoDistancia(Indicadores a, Indicadores? ref) {
    final d = a.distancia;
    if (!d.disponivel) {
      return const IndicadorIndisponivel(
        titulo: 'Distância',
        motivo: 'São necessárias ao menos duas leituras de odômetro.',
      );
    }
    final comparavel =
        ref != null &&
        ref.distancia.disponivel &&
        !ref.distancia.estimada &&
        !d.estimada;
    return Indicador(
      titulo: d.estimada ? 'Distância (estimada)' : 'Distância',
      valor: formatarOdometro(d.km),
      cor: corDistancia,
      nota: d.estimada
          ? 'Há ajuste de odômetro no período; pode estar subestimada.'
          : null,
      variacao: ref == null
          ? null
          : TextoVariacao(
              variacao: Variacao(d.km, comparavel ? ref.distancia.km : null),
              formatar: formatarOdometro,
              semBase: d.estimada
                  ? 'Sem base: a distância deste período é estimada'
                  : ref.distancia.estimada
                  ? 'Sem base: a distância do período anterior é estimada'
                  : 'Sem base para comparar',
            ),
    );
  }

  Widget _cartaoCusto(Indicadores a, Indicadores? ref) {
    final c = a.custo;
    if (!c.exibivel) {
      return IndicadorIndisponivel(
        titulo: 'Custo por km',
        motivo: c.motivo ?? 'Indisponível.',
      );
    }
    String reais(int m) => 'R\$ ${formatarDecimal(m, 3)}/km';
    final comparavel =
        ref != null && ref.custo.estado == EstadoCusto.disponivel;
    return Indicador(
      titulo: 'Custo por km',
      valor: reais(c.totalMilesimos!),
      cor: corDistancia,
      nota: [
        'Só combustível: ${reais(c.combustivelMilesimos!)}',
        if (c.estado == EstadoCusto.amostraPequena)
          'Amostra pequena (menos de $minimoKmCustoConfiavel km): use com cautela.',
      ].join('\n'),
      variacao: ref == null
          ? null
          : TextoVariacao(
              variacao: Variacao(
                c.totalMilesimos,
                comparavel ? ref.custo.totalMilesimos : null,
              ),
              formatar: reais,
              semBase:
                  'Sem base: custo por km indisponível no período anterior',
            ),
    );
  }

  List<Widget> _graficos(Relatorio r) {
    final a = r.atual;
    final widgets = <Widget>[];
    final destaque = _tipo == TipoPeriodo.mensal
        ? (a.periodo.inicio.year, a.periodo.inicio.month)
        : null;
    final serieTemGasto = r.serie.any((s) => s.totalCentavos > 0);
    widgets.add(
      serieTemGasto
          ? CartaoGrafico(
              titulo: 'Gastos por mês',
              resumo:
                  'Gastos registrados de ${r.serie.length} meses, combustível e manutenção.',
              grafico: GraficoGastos(serie: r.serie, destaque: destaque),
              nota: r.serie.length > mesesSemRolagem
                  ? 'Deslize o gráfico para os lados para ver todos os ${r.serie.length} meses.'
                  : null,
              legenda: const Wrap(
                children: [
                  LegendaItem(corGasto, 'Combustível'),
                  LegendaItem(corManutencaoGrafico, 'Manutenção'),
                ],
              ),
              valores: [
                for (final s in r.serie)
                  (
                    '${mesAbreviado(s.mes)}/${s.ano}',
                    formatarReais(s.totalCentavos),
                  ),
              ],
            )
          : const IndicadorIndisponivel(
              titulo: 'Gastos por mês',
              motivo: 'Sem gastos registrados no intervalo.',
            ),
    );
    if (_ehTodos) return widgets;
    final pontos = r.consumoPontos;
    final temAtipico = pontos.any((p) => p.atipico);
    widgets.add(
      pontos.length >= 2
          ? CartaoGrafico(
              titulo: 'Evolução do consumo (km/L)',
              resumo:
                  '${pontos.length} intervalos entre tanques cheios, de ${formatarData(pontos.first.data)} a ${formatarData(pontos.last.data)}.',
              grafico: GraficoConsumo(pontos: pontos),
              legenda: Wrap(
                children: [
                  const LegendaItem(
                    corConsumo,
                    'Intervalo',
                    icone: Icons.circle,
                  ),
                  if (temAtipico)
                    const LegendaItem(
                      corAtipico,
                      'Possível consumo atípico',
                      icone: Icons.close,
                    ),
                ],
              ),
              nota: temAtipico
                  ? 'Fora de 50%–200% da mediana do veículo (${formatarDecimal(((r.analise.medianaKmPorLitro ?? 0) * 10).round(), 1)} km/L). Os registros não foram alterados.'
                  : null,
              valores: [
                for (final p in pontos)
                  (
                    '${formatarData(p.data)}${p.atipico ? ' · atípico' : ''}',
                    '${formatarDecimal((p.kmPorLitroValor * 10).round(), 1)} km/L',
                  ),
              ],
            )
          : const IndicadorIndisponivel(
              titulo: 'Evolução do consumo',
              motivo: 'São necessários ao menos dois intervalos válidos entre tanques cheios no período.',
            ),
    );
    final od = r.odometro;
    widgets.add(
      od.length >= 2
          ? CartaoGrafico(
              titulo: 'Evolução do odômetro',
              resumo:
                  '${od.length} leituras, de ${formatarOdometro(od.first.leitura.km)} a ${formatarOdometro(od.last.leitura.km)}.',
              grafico: GraficoOdometro(pontos: od),
              legenda: Wrap(
                children: [
                  const LegendaItem(
                    corDistancia,
                    'Leitura',
                    icone: Icons.circle,
                  ),
                  if (od.any((p) => p.correcao))
                    const LegendaItem(
                      Visual.texto,
                      'Correção',
                      icone: Icons.crop_square,
                    ),
                ],
              ),
              valores: [
                for (final p in od)
                  (
                    '${formatarData(p.leitura.dataHora)}${p.correcao ? ' · correção${p.leitura.motivoCorrecao!.trim().isEmpty ? '' : ': ${p.leitura.motivoCorrecao}'}' : ''}',
                    formatarOdometro(p.leitura.km),
                  ),
              ],
            )
          : const IndicadorIndisponivel(
              titulo: 'Evolução do odômetro',
              motivo: 'São necessárias ao menos duas leituras no período.',
            ),
    );
    return widgets;
  }

  List<Widget> _distribuicao(Gastos g) {
    if (g.totalCentavos == 0) return const [];
    final topo = [g.abastecimentosCentavos, g.manutencoesCentavos];
    final pTopo = percentuaisQueFecham(topo);
    final itens = <(String, int, Color)>[
      for (final e in g.porCombustivel.entries)
        (e.key.rotulo, e.value, corGasto),
      for (final e in g.porCategoria.entries)
        (e.key.rotulo, e.value, corManutencaoGrafico),
    ]..sort((a, b) => b.$2.compareTo(a.$2));
    final pItens = percentuaisQueFecham([for (final i in itens) i.$2]);
    return [
      CartaoGrafico(
        titulo: 'Distribuição dos gastos',
        resumo:
            'Combustível ${pTopo[0]}%, manutenção ${pTopo[1]}% do total registrado.',
        altura: null,
        grafico: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            BarraParticipacao(
              rotulo: 'Combustível',
              percentual: pTopo[0],
              valor: formatarReais(topo[0]),
              cor: corGasto,
            ),
            BarraParticipacao(
              rotulo: 'Manutenção',
              percentual: pTopo[1],
              valor: formatarReais(topo[1]),
              cor: corManutencaoGrafico,
            ),
          ],
        ),
        valores: [
          ('Combustível · ${pTopo[0]}%', formatarReais(topo[0])),
          ('Manutenção · ${pTopo[1]}%', formatarReais(topo[1])),
        ],
      ),
      CartaoGrafico(
        titulo: 'Por categoria',
        resumo: 'Participação de cada categoria no total registrado.',
        altura: null,
        grafico: Column(
          children: [
            for (var i = 0; i < itens.length && i < 7; i++)
              BarraParticipacao(
                rotulo: itens[i].$1,
                percentual: pItens[i],
                valor: formatarReais(itens[i].$2),
                cor: itens[i].$3,
              ),
          ],
        ),
        nota: itens.length > 7
            ? 'Mostrando as 7 maiores; veja todas em “Ver valores”.'
            : null,
        valores: [
          for (var i = 0; i < itens.length; i++)
            ('${itens[i].$1} · ${pItens[i]}%', formatarReais(itens[i].$2)),
        ],
      ),
    ];
  }
}

/// Intervalo inicial do seletor personalizado. "Tudo" (1900–9999) e qualquer
/// intervalo fora de [primeiraDataPermitida]–hoje são ajustados: o seletor
/// falha se o intervalo inicial sair dos limites.
DateTimeRange intervaloInicialSeletor(Periodo atual, DateTime agora) {
  final hoje = DateTime(agora.year, agora.month, agora.day);
  final tudo = atual.tipo == TipoPeriodo.tudo;
  final primeiro = primeiraDataPermitida;
  final inicio = tudo
      ? DateTime(hoje.year, hoje.month)
      : (atual.inicio.isBefore(primeiro)
            ? primeiro
            : (atual.inicio.isAfter(hoje) ? hoje : atual.inicio));
  final fimBruto = tudo || atual.fimExclusivo.isAfter(agora)
      ? hoje
      : atual.ultimoDia;
  return DateTimeRange(
    start: inicio,
    end: fimBruto.isBefore(inicio) ? inicio : fimBruto,
  );
}
