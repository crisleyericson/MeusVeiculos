import 'package:flutter/material.dart';

import '../../../nucleo/formatacao/numeros.dart';
import '../../../nucleo/visual/tema.dart';
import '../../relatorios/apresentacao/cartoes.dart' show FiltroPeriodo;
import '../../relatorios/dominio/periodo.dart';
import '../../veiculos/apresentacao/formatadores_veiculo.dart';
import '../../veiculos/dominio/veiculo.dart';
import '../dominio/extrato.dart';

/// Cores só reforçam o que o sinal, o ícone e o rótulo já dizem.
const _corSaida = Color(0xFFFBBF24);
const _corEntrada = Visual.sucesso;

IconData iconeDoTipo(TipoExtrato t) => switch (t) {
  TipoExtrato.combustivel => Icons.local_gas_station,
  TipoExtrato.manutencao => Icons.build,
  TipoExtrato.despesa => Icons.receipt_long,
  TipoExtrato.receita => Icons.payments_outlined,
};

String _quando(DateTime d) => '${formatarData(d)} ${formatarHora(d)}';

String valorComSinal(ItemExtrato i) =>
    '${i.sinal} ${formatarReais(i.valorCentavos)}';

/// Linha do extrato: ícone, rótulo do tipo, título, categoria e valor com
/// sinal. Nunca depende só da cor.
class ItemExtratoTile extends StatelessWidget {
  const ItemExtratoTile({required this.item, this.aoTocar, super.key});

  final ItemExtrato item;
  final VoidCallback? aoTocar;

  @override
  Widget build(BuildContext context) {
    final cor = item.tipo.saida ? _corSaida : _corEntrada;
    final natureza = item.tipo.saida ? 'saída' : 'entrada';
    return Semantics(
      button: aoTocar != null,
      label:
          '${item.tipo.rotulo}, $natureza de ${formatarReais(item.valorCentavos)}, '
          '${item.titulo}, ${item.categoriaRotulo}, ${formatarData(item.dataHora)}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Material(
          color: Visual.superficie,
          borderRadius: BorderRadius.circular(Visual.raio),
          child: InkWell(
            borderRadius: BorderRadius.circular(Visual.raio),
            onTap: aoTocar,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(iconeDoTipo(item.tipo), color: cor),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.titulo,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            [
                              item.tipo.rotulo,
                              if (item.categoriaRotulo != item.titulo)
                                item.categoriaRotulo,
                              if (item.reembolso) 'reembolso',
                              _quando(item.dataHora),
                            ].join(' · '),
                            style: const TextStyle(
                              color: Visual.secundario,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      valorComSinal(item),
                      key: Key('valor_${item.tipo.name}_${item.id}'),
                      style: TextStyle(color: cor, fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Histórico financeiro unificado (decisão F7): combustível, manutenção,
/// despesas e receitas, com filtros por veículo, período, tipo e categoria,
/// busca e totais. Só lê: abrir/editar fica a cargo de [aoAbrir] (Etapa C).
class ExtratoFinanceiroPage extends StatefulWidget {
  const ExtratoFinanceiroPage({
    required this.carregar,
    required this.veiculos,
    this.idVeiculoInicial,
    this.aoAbrir,
    this.recarregarQuando,
    this.aoGerenciarCategorias,
    this.agora = DateTime.now,
    super.key,
  });

  /// Todos os lançamentos financeiros disponíveis; o filtro é local.
  final Future<List<ItemExtrato>> Function() carregar;
  final List<Veiculo> veiculos;
  final String? idVeiculoInicial;
  final Future<void> Function(ItemExtrato item)? aoAbrir;

  /// Recarrega a lista quando notificado (ex.: desfazer uma exclusão).
  final Listenable? recarregarQuando;

  /// Mostra o atalho "Gerenciar categorias" na barra, se informado.
  final VoidCallback? aoGerenciarCategorias;
  final DateTime Function() agora;

  @override
  State<ExtratoFinanceiroPage> createState() => _ExtratoFinanceiroPageState();
}

class _ExtratoFinanceiroPageState extends State<ExtratoFinanceiroPage> {
  List<ItemExtrato>? _itens;
  String? _erro;
  String? _veiculoId;
  late Periodo _periodo = Periodo.mensal(
    widget.agora().year,
    widget.agora().month,
  );
  TipoExtrato? _tipo;
  String? _categoria;
  final _busca = TextEditingController();

  @override
  void initState() {
    super.initState();
    _veiculoId = widget.idVeiculoInicial;
    widget.recarregarQuando?.addListener(_carregar);
    _carregar();
  }

  @override
  void dispose() {
    widget.recarregarQuando?.removeListener(_carregar);
    _busca.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    try {
      final itens = await widget.carregar();
      if (mounted) {
        setState(() {
          _itens = itens;
          _erro = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _erro = 'Não foi possível carregar o histórico.');
      }
    }
  }

  FiltroExtrato _filtro({bool comCategoria = true}) => FiltroExtrato(
    veiculoId: _veiculoId,
    periodo: _periodo.tipo == TipoPeriodo.tudo ? null : _periodo,
    tipo: _tipo,
    categoriaChave: comCategoria ? _categoria : null,
    busca: _busca.text,
  );

  Future<void> _escolherTipoPeriodo(TipoPeriodo t) async {
    final hoje = widget.agora();
    switch (t) {
      case TipoPeriodo.mensal:
        setState(() => _periodo = Periodo.mensal(hoje.year, hoje.month));
      case TipoPeriodo.anual:
        setState(() => _periodo = Periodo.anual(hoje.year));
      case TipoPeriodo.tudo:
        setState(() => _periodo = Periodo.tudo());
      case TipoPeriodo.personalizado:
        final r = await showDateRangePicker(
          context: context,
          firstDate: DateTime(2000),
          lastDate: hoje,
        );
        if (r != null && mounted) {
          setState(() => _periodo = Periodo.personalizado(r.start, r.end));
        }
    }
  }

  void _navegar(int passo) {
    final p = _periodo;
    setState(() {
      if (p.tipo == TipoPeriodo.mensal) {
        final d = DateTime(p.inicio.year, p.inicio.month + passo);
        _periodo = Periodo.mensal(d.year, d.month);
      } else if (p.tipo == TipoPeriodo.anual) {
        _periodo = Periodo.anual(p.inicio.year + passo);
      }
    });
  }

  String get _rotuloPeriodo => switch (_periodo.tipo) {
    TipoPeriodo.mensal => formatarMes(_periodo.inicio),
    TipoPeriodo.anual => '${_periodo.inicio.year}',
    TipoPeriodo.personalizado =>
      '${formatarData(_periodo.inicio)} a ${formatarData(_periodo.ultimoDia)}',
    TipoPeriodo.tudo => 'Todo o histórico',
  };

  @override
  Widget build(BuildContext context) {
    final todos = _itens;
    final base = todos == null
        ? <ItemExtrato>[]
        : filtrarExtrato(todos, _filtro(comCategoria: false));
    final visiveis = _categoria == null
        ? base
        : [
            for (final i in base)
              if (i.categoriaChave == _categoria) i,
          ];
    final categorias = categoriasDoExtrato(base);
    // Categoria que saiu do recorte atual deixa de filtrar.
    final categoriaValida = categorias.any((c) => c.chave == _categoria)
        ? _categoria
        : null;
    final totais = totaisDoExtrato(visiveis);
    final navega =
        _periodo.tipo == TipoPeriodo.mensal ||
        _periodo.tipo == TipoPeriodo.anual;
    final ativos = widget.veiculos.where((v) => v.ativo).toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Histórico financeiro'),
        actions: [
          if (widget.aoGerenciarCategorias != null)
            IconButton(
              key: const Key('extrato_gerenciar_categorias'),
              tooltip: 'Gerenciar categorias',
              onPressed: widget.aoGerenciarCategorias,
              icon: const Icon(Icons.category_outlined),
            ),
        ],
      ),
      body: _erro != null
          ? Center(child: Text(_erro!))
          : todos == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(Visual.margem),
              children: [
                if (ativos.length > 1)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: DropdownButtonFormField<String?>(
                      key: const Key('filtro_veiculo'),
                      initialValue: _veiculoId,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Veículo'),
                      items: [
                        const DropdownMenuItem(
                          value: null,
                          child: Text('Todos os veículos'),
                        ),
                        for (final v in ativos)
                          DropdownMenuItem(
                            value: v.id,
                            child: Text(v.apelido ?? 'Veículo'),
                          ),
                      ],
                      onChanged: (id) => setState(() => _veiculoId = id),
                    ),
                  ),
                FiltroPeriodo(
                  tipo: _periodo.tipo,
                  aoEscolher: _escolherTipoPeriodo,
                ),
                Row(
                  children: [
                    if (navega)
                      IconButton(
                        key: const Key('periodo_anterior'),
                        tooltip: 'Período anterior',
                        onPressed: () => _navegar(-1),
                        icon: const Icon(Icons.chevron_left),
                      ),
                    Expanded(
                      child: Text(
                        _rotuloPeriodo,
                        key: const Key('rotulo_periodo'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (navega)
                      IconButton(
                        key: const Key('periodo_seguinte'),
                        tooltip: 'Próximo período',
                        onPressed: () => _navegar(1),
                        icon: const Icon(Icons.chevron_right),
                      ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    ChoiceChip(
                      key: const Key('tipo_todos'),
                      label: const Text('Todos'),
                      selected: _tipo == null,
                      onSelected: (_) => setState(() => _tipo = null),
                    ),
                    for (final t in TipoExtrato.values)
                      ChoiceChip(
                        key: Key('tipo_${t.name}'),
                        avatar: Icon(iconeDoTipo(t), size: 18),
                        label: Text(switch (t) {
                          TipoExtrato.despesa => 'Despesas',
                          TipoExtrato.receita => 'Receitas',
                          _ => t.rotulo,
                        }),
                        selected: _tipo == t,
                        onSelected: (_) => setState(() => _tipo = t),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String?>(
                  key: const Key('filtro_categoria'),
                  initialValue: categoriaValida,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Categoria'),
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('Todas as categorias'),
                    ),
                    for (final c in categorias)
                      DropdownMenuItem(value: c.chave, child: Text(c.rotulo)),
                  ],
                  onChanged: (c) => setState(() => _categoria = c),
                ),
                const SizedBox(height: 8),
                TextField(
                  key: const Key('busca_extrato'),
                  controller: _busca,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Buscar',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
                const SizedBox(height: 12),
                _Totais(totais: totais),
                const SizedBox(height: 12),
                if (visiveis.isEmpty)
                  _Vazio(
                    semLancamentos: todos.isEmpty,
                    comFiltro:
                        _busca.text.trim().isNotEmpty ||
                        _tipo != null ||
                        _categoria != null,
                  )
                else
                  for (final i in visiveis)
                    ItemExtratoTile(
                      key: Key('extrato_${i.tipo.name}_${i.id}'),
                      item: i,
                      aoTocar: widget.aoAbrir == null
                          ? null
                          : () async {
                              await widget.aoAbrir!(i);
                              if (mounted) await _carregar();
                            },
                    ),
              ],
            ),
    );
  }
}

class _Totais extends StatelessWidget {
  const _Totais({required this.totais});
  final TotaisExtrato totais;

  Widget _item(String rotulo, String valor, {Color? cor, Key? chave}) =>
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              rotulo,
              style: const TextStyle(color: Visual.secundario, fontSize: 12),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                valor,
                key: chave,
                style: TextStyle(fontWeight: FontWeight.w800, color: cor),
              ),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final s = totais.saldoCentavos;
    return Container(
      key: const Key('totais_extrato'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Visual.superficie,
        borderRadius: BorderRadius.circular(Visual.raio),
      ),
      child: Row(
        children: [
          _item(
            'Despesas',
            '− ${formatarReais(totais.despesasCentavos)}',
            cor: _corSaida,
            chave: const Key('total_despesas'),
          ),
          _item(
            'Receitas',
            '+ ${formatarReais(totais.receitasCentavos)}',
            cor: _corEntrada,
            chave: const Key('total_receitas'),
          ),
          _item(
            s < 0 ? 'Saldo (negativo)' : 'Saldo',
            '${s < 0
                ? '− '
                : s > 0
                ? '+ '
                : ''}${formatarReais(s.abs())}',
            chave: const Key('total_saldo'),
          ),
        ],
      ),
    );
  }
}

class _Vazio extends StatelessWidget {
  const _Vazio({required this.semLancamentos, required this.comFiltro});
  final bool semLancamentos;
  final bool comFiltro;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 24),
    child: Text(
      semLancamentos
          ? 'Nenhum lançamento financeiro. Registre uma despesa ou uma '
                'receita para acompanhar o saldo.'
          : comFiltro
          ? 'Nada encontrado para estes filtros.'
          : 'Sem lançamentos neste período.',
      key: const Key('extrato_vazio'),
      textAlign: TextAlign.center,
      style: const TextStyle(color: Visual.secundario),
    ),
  );
}
