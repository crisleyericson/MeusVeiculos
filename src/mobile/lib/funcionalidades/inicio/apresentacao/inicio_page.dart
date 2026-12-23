import 'package:flutter/material.dart';

import '../../../nucleo/visual/tema.dart';
import '../../financeiro/apresentacao/fluxos_financeiros.dart';
import '../../financeiro/dados/financeiro_locais.dart';
import '../../financeiro/dominio/categorias.dart';
import '../../financeiro/dominio/lancamentos.dart';
import '../../financeiro/dominio/repositorio.dart';
import '../../lembretes/apresentacao/cadastro_lembrete_page.dart';
import '../../lembretes/apresentacao/card_proximos_lembretes.dart';
import '../../lembretes/apresentacao/lembretes_page.dart';
import '../../lembretes/dados/lembretes_locais.dart';
import '../../lembretes/dominio/lembretes.dart';
import '../../lembretes/dominio/lembretes_regras.dart';
import '../../veiculos/apresentacao/abastecimento_page.dart';
import '../../veiculos/apresentacao/cadastro_veiculo_page.dart';
import '../../veiculos/apresentacao/componentes_veiculo.dart';
import '../../veiculos/apresentacao/estado_garagem.dart';
import '../../veiculos/apresentacao/formatadores_veiculo.dart';
import '../../veiculos/apresentacao/manutencao_page.dart';
import '../../veiculos/apresentacao/odometro_page.dart';
import '../../veiculos/dados/manutencoes_locais.dart';
import '../../veiculos/dados/registros_locais.dart';
import '../../veiculos/dominio/manutencoes.dart';
import '../../veiculos/dominio/registros.dart';
import '../../veiculos/dominio/veiculo.dart';
import '../../veiculos/dominio/veiculo_repositorio.dart';
import '../dominio/historico.dart';
import '../../relatorios/apresentacao/relatorios_page.dart';
import 'categorias.dart';
import 'linha_do_tempo.dart';

const chaveInicioPage = Key('inicio_page');
const chaveInicioSeletor = Key('inicio_seletor_veiculo');
const chaveInicioBuscar = Key('inicio_buscar');
const chaveInicioRelatorios = Key('inicio_relatorios');
const chaveInicioFiltros = Key('inicio_filtros');
const chaveInicioHistoricoFinanceiro = Key('inicio_historico_financeiro');
const chaveInicioCampoBusca = Key('inicio_campo_busca');
const chaveInicioSemLancamentos = Key('inicio_sem_lancamentos');
const chaveInicioSemVeiculo = Key('inicio_sem_veiculo');

/// Tela principal: veículo selecionado, indicadores do mês e histórico.
class InicioPage extends StatefulWidget {
  const InicioPage({
    required this.controlador,
    required this.repositorio,
    required this.registros,
    required this.aoAbrirGaragem,
    this.financeiro,
    super.key = chaveInicioPage,
  });

  final ControladorGaragem controlador;
  final VeiculoRepositorio repositorio;
  final RegistrosLocais registros;
  final VoidCallback aoAbrirGaragem;

  /// Persistência financeira; por padrão a local, sobre os mesmos registros.
  final FinanceiroRepositorio? financeiro;

  @override
  State<InicioPage> createState() => InicioPageState();
}

class InicioPageState extends State<InicioPage> {
  List<Veiculo> _veiculos = const [];
  String? _escolhido;
  List<Abastecimento> _abastecimentos = const [];
  List<Leitura> _leituras = const [];
  List<Manutencao> _manutencoes = const [];
  List<Despesa> _despesas = const [];
  List<Receita> _receitas = const [];
  List<Lembrete> _lembretesAtivos = const [];
  bool _carregando = true;
  String? _erro;
  CategoriaHistorico? _categoria;
  bool _buscando = false;
  final _busca = TextEditingController();
  String? _carregadoPara;

  late final FinanceiroRepositorio _financeiro =
      widget.financeiro ?? FinanceiroLocais(widget.registros);

  @override
  void initState() {
    super.initState();
    widget.controlador.addListener(_aoMudarGaragem);
    _aoMudarGaragem();
  }

  @override
  void dispose() {
    widget.controlador.removeListener(_aoMudarGaragem);
    _busca.dispose();
    super.dispose();
  }

  /// Veículo exibido: o escolhido nesta sessão ou, na falta, o principal.
  Veiculo? get veiculo {
    if (_veiculos.isEmpty) return null;
    return _veiculos.where((v) => v.id == _escolhido).firstOrNull ??
        _veiculos.where((v) => v.principal).firstOrNull ??
        _veiculos.first;
  }

  void _aoMudarGaragem() {
    final estado = widget.controlador.estado;
    if (estado is GaragemComDados) {
      _veiculos = estado.veiculos;
      _recarregar();
    } else if (estado is GaragemVazia) {
      setState(() {
        _veiculos = const [];
        _carregando = false;
      });
    }
  }

  /// Recarrega os lançamentos do veículo exibido.
  Future<void> _recarregar() async {
    final v = veiculo;
    if (v == null) return;
    try {
      final abastecimentos = await widget.registros.listarAbastecimentos(v.id);
      final leituras = await widget.registros.listarLeituras(v.id);
      final manutencoes = await ManutencoesLocais(widget.registros)
          .listar(v.id);
      final despesas = await _financeiro.listarDespesas(v.id);
      final receitas = await _financeiro.listarReceitas(v.id);
      final lembretes = await LembretesLocais(widget.registros)
          .listarAtivos(v.id);
      if (!mounted || veiculo?.id != v.id) return;
      setState(() {
        _abastecimentos = abastecimentos;
        _leituras = leituras;
        _manutencoes = manutencoes;
        _despesas = despesas;
        _receitas = receitas;
        _lembretesAtivos = lembretes;
        _carregadoPara = v.id;
        _carregando = false;
        _erro = null;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _carregando = false;
          _erro = 'Não foi possível carregar o histórico.';
        });
      }
    }
  }

  /// Atualiza veículos (odômetro atual) e lançamentos depois de uma inclusão.
  Future<void> atualizar() async {
    await widget.controlador.carregar();
  }

  Future<void> _escolherVeiculo() async {
    final id = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final v in _veiculos)
              ListTile(
                leading: LogoMarca(v.marca, tipo: v.tipo, tamanho: 40),
                title: Text(v.apelido ?? 'Veículo com cadastro incompleto'),
                subtitle: Text(formatarOdometro(v.odometroAtualKm)),
                trailing: v.id == veiculo?.id
                    ? const Icon(Icons.check, color: Visual.azulClaro)
                    : null,
                onTap: () => Navigator.pop(context, v.id),
              ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.garage_outlined),
              title: const Text('Gerenciar garagem'),
              onTap: () => Navigator.pop(context, ''),
            ),
          ],
        ),
      ),
    );
    if (id == null || !mounted) return;
    if (id.isEmpty) {
      widget.aoAbrirGaragem();
      return;
    }
    setState(() {
      _escolhido = id;
      _carregando = true;
      _categoria = null;
      _busca.clear();
    });
    await _recarregar();
  }

  Future<void> _abrirAbastecimento([Abastecimento? item]) async {
    final v = veiculo;
    if (v == null) return;
    await abrirAbastecimento(
      context,
      repositorio: widget.repositorio,
      registros: widget.registros,
      veiculo: v,
      abastecimento: item,
    );
    if (mounted) await atualizar();
  }

  Future<void> _abrirManutencao([Manutencao? item]) async {
    final v = veiculo;
    if (v == null) return;
    await abrirManutencao(
      context,
      registros: widget.registros,
      veiculo: v,
      manutencao: item,
    );
    if (mounted) await atualizar();
  }

  Future<void> _abrirFinanceiro(
    TipoLancamento tipo, {
    Despesa? despesa,
    Receita? receita,
  }) async {
    final v = veiculo;
    if (v == null) return;
    await abrirFormularioFinanceiro(
      context,
      financeiro: _financeiro,
      tipo: tipo,
      veiculos: _veiculos,
      idVeiculoAtivo: v.id,
      despesa: despesa,
      receita: receita,
    );
    if (mounted) await atualizar();
  }

  Future<void> _abrirHistoricoFinanceiro() async {
    final v = veiculo;
    if (v == null) return;
    await abrirHistoricoFinanceiro(
      context,
      repositorio: widget.repositorio,
      registros: widget.registros,
      financeiro: _financeiro,
      veiculos: _veiculos,
      idVeiculoAtivo: v.id,
    );
    if (mounted) await atualizar();
  }

  Future<void> _excluir(Abastecimento item) async {
    final mensagens = ScaffoldMessenger.of(context);
    try {
      await widget.registros.excluirAbastecimento(item.id);
    } catch (_) {
      mensagens.showSnackBar(
        const SnackBar(content: Text('Não foi possível excluir.')),
      );
      return;
    }
    await _recarregarSemErro();
    mensagens.showSnackBar(
      SnackBar(
        content: const Text('Abastecimento excluído'),
        duration: const Duration(seconds: 8),
        persist: false,
        action: SnackBarAction(
          label: 'Desfazer',
          textColor: Visual.azulClaro,
          onPressed: () => _desfazer(item, mensagens),
        ),
      ),
    );
  }

  Future<void> _desfazer(
    Abastecimento item,
    ScaffoldMessengerState mensagens,
  ) async {
    try {
      await widget.registros.desfazerExclusao(item.id);
    } on OdometroRecusado catch (e) {
      mensagens.showSnackBar(
        SnackBar(content: Text(mensagemDesfazerRecusado(e))),
      );
      return;
    } catch (_) {
      mensagens.showSnackBar(
        const SnackBar(content: Text('Não foi possível desfazer.')),
      );
      return;
    }
    await _recarregarSemErro();
  }

  /// A gravação já aconteceu: falha ao recarregar não vira erro de gravação.
  Future<void> _recarregarSemErro() async {
    try {
      if (mounted) await atualizar();
    } catch (_) {}
  }

  Future<void> _opcoes(EventoHistorico evento) async {
    if (evento is EventoLeitura) return;
    final editar = await opcoesLancamento(context);
    if (editar == null || !mounted) return;
    if (evento is EventoDespesa) {
      if (editar) {
        await _abrirFinanceiro(TipoLancamento.despesa, despesa: evento.despesa);
      } else {
        await excluirDespesaComDesfazer(
          context,
          financeiro: _financeiro,
          despesa: evento.despesa,
          aoMudar: atualizar,
        );
      }
      return;
    }
    if (evento is EventoReceita) {
      if (editar) {
        await _abrirFinanceiro(TipoLancamento.receita, receita: evento.receita);
      } else {
        await excluirReceitaComDesfazer(
          context,
          financeiro: _financeiro,
          receita: evento.receita,
          aoMudar: atualizar,
        );
      }
      return;
    }
    if (evento is EventoManutencao) {
      if (editar) {
        await _abrirManutencao(evento.manutencao);
      } else {
        await excluirManutencao(
          context,
          registros: widget.registros,
          item: evento.manutencao,
          aoMudar: atualizar,
        );
      }
      return;
    }
    final abastecimento = (evento as EventoAbastecimento).abastecimento;
    await (editar
        ? _abrirAbastecimento(abastecimento)
        : _excluir(abastecimento));
  }

  /// Ações do botão central.
  Future<void> abrirInclusao() async {
    final v = veiculo;
    if (v == null) {
      widget.aoAbrirGaragem();
      return;
    }
    final acao = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      // Com seis ações e fonte ampliada a folha precisa rolar.
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.local_gas_station),
                title: const Text('Abastecer'),
                onTap: () => Navigator.pop(context, 'abastecer'),
              ),
              ListTile(
                leading: const Icon(Icons.build),
                title: const Text('Registrar manutenção'),
                onTap: () => Navigator.pop(context, 'manutencao'),
              ),
              ListTile(
                leading: const Icon(Icons.payments_outlined),
                title: const Text('Registrar despesa'),
                onTap: () => Navigator.pop(context, 'despesa'),
              ),
              ListTile(
                leading: const Icon(Icons.savings_outlined),
                title: const Text('Registrar receita'),
                onTap: () => Navigator.pop(context, 'receita'),
              ),
              ListTile(
                leading: const Icon(Icons.speed),
                title: const Text('Atualizar odômetro'),
                onTap: () => Navigator.pop(context, 'odometro'),
              ),
              ListTile(
                leading: const Icon(Icons.notifications_active_outlined),
                title: const Text('Criar lembrete'),
                onTap: () => Navigator.pop(context, 'lembrete'),
              ),
            ],
          ),
        ),
      ),
    );
    if (acao == null || !mounted) return;
    if (acao == 'abastecer') {
      await _abrirAbastecimento();
    } else if (acao == 'manutencao') {
      await _abrirManutencao();
    } else if (acao == 'despesa') {
      await _abrirFinanceiro(TipoLancamento.despesa);
    } else if (acao == 'receita') {
      await _abrirFinanceiro(TipoLancamento.receita);
    } else if (acao == 'lembrete') {
      await _abrirCadastroLembrete(v);
    } else {
      await Navigator.push<Object?>(
        context,
        MaterialPageRoute(
          builder: (_) => OdometroPage(registros: widget.registros, veiculo: v),
        ),
      );
      if (mounted) await atualizar();
    }
  }

  Future<void> _abrirLembretes(Veiculo v) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => LembretesPage(registros: widget.registros, veiculo: v),
      ),
    );
    if (mounted) await atualizar();
  }

  Future<void> _abrirCadastroLembrete(Veiculo v, [Lembrete? lembrete]) async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => CadastroLembretePage(
          registros: widget.registros,
          veiculo: v,
          lembrete: lembrete,
        ),
      ),
    );
    if (mounted) await atualizar();
  }

  @override
  Widget build(BuildContext context) {
    final v = veiculo;
    return Scaffold(
      body: Column(
        children: [
          _Cabecalho(
            veiculo: v,
            buscando: _buscando,
            controladorBusca: _busca,
            aoEscolher: v == null || _veiculos.isEmpty
                ? null
                : _escolherVeiculo,
            aoBuscar: () => setState(() {
              _buscando = !_buscando;
              if (!_buscando) _busca.clear();
            }),
            aoDigitar: () => setState(() {}),
            aoAbrirHistoricoFinanceiro: v == null
                ? null
                : _abrirHistoricoFinanceiro,
            aoAbrirRelatorios: v == null
                ? null
                : () => Navigator.push<void>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => RelatoriosPage(
                        controlador: widget.controlador,
                        registros: widget.registros,
                        veiculoInicialId: v.id,
                      ),
                    ),
                  ),
          ),
          Expanded(child: _corpo(v)),
        ],
      ),
    );
  }

  Widget _corpo(Veiculo? v) {
    final estado = widget.controlador.estado;
    if (v == null) {
      if (estado is GaragemCarregando || _carregando) {
        return const Center(child: CircularProgressIndicator());
      }
      if (estado is GaragemComErro) {
        return Center(child: Text(estado.mensagem));
      }
      return _SemVeiculo(
        aoCadastrar: () async {
          final salvo = await Navigator.push<bool>(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  CadastroVeiculoPage(repositorio: widget.repositorio),
            ),
          );
          if (salvo == true && mounted) await atualizar();
        },
      );
    }
    if (_erro != null) return Center(child: Text(_erro!));
    if (_carregando || _carregadoPara != v.id) {
      return const Center(child: CircularProgressIndicator());
    }
    final eventos = montarHistorico(
      _abastecimentos,
      _leituras,
      _manutencoes,
      _despesas,
      _receitas,
    );
    final filtrados = filtrarHistorico(
      eventos,
      categoria: _categoria,
      busca: _busca.text,
    );
    final resumos = {
      for (final r in resumosMensais(_abastecimentos, _leituras))
        (r.ano, r.mes): r,
    };
    final hoje = DateTime.now();
    final odometroAtual = _leituras.firstOrNull?.km ?? v.odometroAtualKm;
    final avaliacoesLembretes = ordenarLembretesPrioritarios(
      _lembretesAtivos.map(
        (l) => avaliarLembrete(l, hoje: hoje, odometroAtualKm: odometroAtual),
      ),
    );
    return Column(
      children: [
        _Filtros(
          atual: _categoria,
          aoEscolher: (c) => setState(() => _categoria = c),
        ),
        const Divider(height: 1),
        if (avaliacoesLembretes.isNotEmpty)
          CardProximosLembretes(
            avaliacoes: avaliacoesLembretes,
            aoVerTodos: () => _abrirLembretes(v),
            aoNovo: () => _abrirCadastroLembrete(v),
            aoTocar: (l) => _abrirCadastroLembrete(v, l),
          ),
        Expanded(
          child: filtrados.isEmpty
              ? Center(
                  key: chaveInicioSemLancamentos,
                  child: Padding(
                    padding: const EdgeInsets.all(Visual.margem),
                    child: Text(
                      eventos.isEmpty
                          ? 'Nenhum lançamento ainda. Toque em + para abastecer, registrar manutenção, despesa ou receita, ou atualizar o odômetro.'
                          : 'Nada encontrado com este filtro.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Visual.secundario,
                        fontSize: 15,
                      ),
                    ),
                  ),
                )
              : _lista(filtrados, resumos, v),
        ),
      ],
    );
  }

  Widget _lista(
    List<EventoHistorico> eventos,
    Map<(int, int), ResumoMensal> resumos,
    Veiculo v,
  ) {
    final itens = <Widget>[];
    (int, int)? mesAtual;
    for (final e in eventos) {
      final mes = (e.dataHora.year, e.dataHora.month);
      if (mes != mesAtual) {
        mesAtual = mes;
        itens.add(
          CabecalhoMes(
            resumo: resumos[mes] ?? ResumoMensal(ano: mes.$1, mes: mes.$2),
            capacidadeMl: v.capacidadeTanqueMl,
          ),
        );
      }
      itens.add(LinhaLancamento(evento: e, aoTocar: () => _opcoes(e)));
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(Visual.espaco, 0, 0, 24),
      children: itens,
    );
  }
}

class _Cabecalho extends StatelessWidget {
  const _Cabecalho({
    required this.veiculo,
    required this.buscando,
    required this.controladorBusca,
    required this.aoEscolher,
    required this.aoBuscar,
    required this.aoDigitar,
    required this.aoAbrirRelatorios,
    required this.aoAbrirHistoricoFinanceiro,
  });

  final Veiculo? veiculo;
  final bool buscando;
  final TextEditingController controladorBusca;
  final VoidCallback? aoEscolher;
  final VoidCallback aoBuscar;
  final VoidCallback aoDigitar;
  final VoidCallback? aoAbrirRelatorios;
  final VoidCallback? aoAbrirHistoricoFinanceiro;

  String get _subtitulo {
    final v = veiculo;
    if (v == null) return '';
    return [
      if (v.marca != null)
        v.tipo == TipoVeiculo.motocicleta
            ? '${v.marca} Moto'
            : v.tipo == TipoVeiculo.carro
            ? '${v.marca} Carro'
            : v.marca!,
      formatarOdometro(v.odometroAtualKm),
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final v = veiculo;
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0B2A66), Visual.fundo],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Visual.espaco,
            10,
            Visual.espaco,
            12,
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      button: true,
                      label: 'Escolher veículo',
                      child: InkWell(
                        key: chaveInicioSeletor,
                        borderRadius: BorderRadius.circular(18),
                        onTap: aoEscolher,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0x14FFFFFF),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: const Color(0x22FFFFFF)),
                          ),
                          child: Row(
                            children: [
                              if (v != null) ...[
                                LogoMarca(v.marca, tipo: v.tipo, tamanho: 42),
                                const SizedBox(width: 10),
                              ],
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      v == null
                                          ? 'Meus Veículos'
                                          : (v.apelido ?? 'Veículo'),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    if (_subtitulo.isNotEmpty)
                                      Text(
                                        _subtitulo,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Color(0xFFB8C7E6),
                                          fontSize: 13.5,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              if (aoEscolher != null)
                                const Icon(Icons.arrow_drop_down, size: 28),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton.filledTonal(
                    key: chaveInicioHistoricoFinanceiro,
                    tooltip: 'Histórico financeiro',
                    onPressed: aoAbrirHistoricoFinanceiro,
                    icon: const Icon(Icons.receipt_long_outlined),
                  ),
                  const SizedBox(width: 4),
                  IconButton.filledTonal(
                    key: chaveInicioRelatorios,
                    tooltip: 'Relatórios',
                    onPressed: aoAbrirRelatorios,
                    icon: const Icon(Icons.bar_chart),
                  ),
                  const SizedBox(width: 4),
                  IconButton.filledTonal(
                    key: chaveInicioBuscar,
                    tooltip: buscando ? 'Fechar busca' : 'Buscar no histórico',
                    onPressed: v == null ? null : aoBuscar,
                    icon: Icon(buscando ? Icons.close : Icons.search),
                  ),
                ],
              ),
              if (buscando) ...[
                const SizedBox(height: 10),
                TextField(
                  key: chaveInicioCampoBusca,
                  controller: controladorBusca,
                  autofocus: true,
                  onChanged: (_) => aoDigitar(),
                  decoration: const InputDecoration(
                    hintText:
                        'Buscar posto, categoria, descrição, observação ou km',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Filtros extends StatelessWidget {
  const _Filtros({required this.atual, required this.aoEscolher});

  final CategoriaHistorico? atual;
  final void Function(CategoriaHistorico?) aoEscolher;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 52,
    child: ListView(
      key: chaveInicioFiltros,
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(
        horizontal: Visual.espaco,
        vertical: 8,
      ),
      children: [
        ChoiceChip(
          label: const Text('Tudo'),
          selected: atual == null,
          onSelected: (_) => aoEscolher(null),
        ),
        for (final c in CategoriaHistorico.values) ...[
          const SizedBox(width: 8),
          ChoiceChip(
            avatar: Icon(estiloDe(c).icone, size: 18, color: estiloDe(c).cor),
            label: Text(c.rotulo),
            selected: atual == c,
            onSelected: (_) => aoEscolher(atual == c ? null : c),
          ),
        ],
      ],
    ),
  );
}

class _SemVeiculo extends StatelessWidget {
  const _SemVeiculo({required this.aoCadastrar});
  final VoidCallback aoCadastrar;

  @override
  Widget build(BuildContext context) => Center(
    key: chaveInicioSemVeiculo,
    child: Padding(
      padding: const EdgeInsets.all(Visual.margem),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Cadastre seu primeiro veículo',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          const Text(
            'Depois dele, o histórico e os indicadores aparecem aqui.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Visual.secundario),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: aoCadastrar,
            child: const Text('Cadastrar veículo'),
          ),
        ],
      ),
    ),
  );
}
