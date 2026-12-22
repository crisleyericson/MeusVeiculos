import 'package:flutter/material.dart';

import '../../../nucleo/formatacao/numeros.dart';
import '../../../nucleo/visual/tema.dart';
import '../../veiculos/apresentacao/componentes_veiculo.dart';
import '../../veiculos/apresentacao/formatadores_veiculo.dart';
import '../../veiculos/apresentacao/manutencao_page.dart';
import '../../veiculos/dados/registros_locais.dart';
import '../../veiculos/dominio/veiculo.dart';
import '../dados/lembretes_locais.dart';
import '../dados/notificacoes_lembretes.dart';
import '../dominio/lembretes.dart';
import '../dominio/lembretes_regras.dart';
import 'cadastro_lembrete_page.dart';
import 'conclusao_lembrete_dialog.dart';
import 'escopo_notificacoes.dart';

const corStatusProximo = Color(0xFFF59E0B);

/// Tela de gestão de lembretes e vencimentos de um veículo: aba "Ativos" com
/// status/critério e aba "Concluídos" separada.
class LembretesPage extends StatefulWidget {
  const LembretesPage({
    required this.registros,
    required this.veiculo,
    this.notificacoes,
    this.agora,
    super.key,
  });

  final RegistrosLocais registros;
  final Veiculo veiculo;
  final ServicoNotificacoesLembretes? notificacoes;
  final DateTime Function()? agora;

  @override
  State<LembretesPage> createState() => _LembretesPageState();
}

class _LembretesPageState extends State<LembretesPage> {
  late final LembretesLocais _locais = LembretesLocais(widget.registros);
  ServicoNotificacoesLembretes? _notificacoesFallback;
  ServicoNotificacoesLembretes get _notificacoes =>
      widget.notificacoes ??
      EscopoNotificacoesLembretes.talvezDe(context) ??
      (_notificacoesFallback ??= ServicoNotificacoesLembretes(
        _locais,
        AgendadorNotificacoesAndroid(),
      ));

  bool _carregando = true;
  bool _verConcluidos = false;
  StatusLembrete? _filtroStatus;
  int? _odometroAtual;
  List<AvaliacaoLembrete> _ativos = const [];
  List<Lembrete> _concluidos = const [];
  String? _erro;

  String? get _nomeVeiculo =>
      widget.veiculo.apelido ??
      widget.veiculo.modelo ??
      widget.veiculo.placaNormalizada;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    try {
      final odometro =
          await widget.registros.odometroAtual(widget.veiculo.id) ??
          widget.veiculo.odometroAtualKm;
      final ativos = await _locais.listarAtivos(widget.veiculo.id);
      final concluidos = await _locais.listarConcluidos(widget.veiculo.id);
      final hoje = (widget.agora ?? DateTime.now)();
      final ordenados = ordenarLembretesPrioritarios(
        ativos.map(
          (l) => avaliarLembrete(l, hoje: hoje, odometroAtualKm: odometro),
        ),
      );
      if (!mounted) return;
      setState(() {
        _odometroAtual = odometro;
        _ativos = ordenados;
        _concluidos = concluidos;
        _carregando = false;
        _erro = null;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _carregando = false;
          _erro = 'Não foi possível carregar os lembretes.';
        });
      }
    }
  }

  Future<void> _abrirCadastro([Lembrete? lembrete]) async {
    final salvo = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => CadastroLembretePage(
          registros: widget.registros,
          veiculo: widget.veiculo,
          lembrete: lembrete,
          notificacoes: _notificacoes,
        ),
      ),
    );
    if (salvo == true && mounted) await _carregar();
  }

  Future<void> _concluir(Lembrete lembrete) async {
    final escolha = await mostrarDialogoConclusaoLembrete(
      context,
      lembrete: lembrete,
      odometroAtualKm: _odometroAtual,
    );
    if (escolha == null || !mounted) return;
    final mensagens = ScaffoldMessenger.of(context);
    try {
      final resultado = await _locais.concluir(lembrete.id, escolha.dados);
      await _notificacoes.cancelarParaLembrete(lembrete.id);
      if (resultado.proximo != null) {
        await _notificacoes.agendarParaLembrete(
          resultado.proximo!,
          nomeVeiculo: _nomeVeiculo,
        );
      }
      if (!mounted) return;
      await _carregar();
      if (!mounted) return;
      mensagens.clearSnackBars();
      mensagens.showSnackBar(
        SnackBar(
          content: Text(
            resultado.proximo != null
                ? 'Lembrete concluído e próximo vencimento criado.'
                : 'Lembrete concluído.',
          ),
        ),
      );
      if (escolha.registrarManutencao) {
        await abrirManutencao(
          context,
          registros: widget.registros,
          veiculo: widget.veiculo,
          categoriaInicial: lembrete.categoriaManutencao,
          descricaoInicial: lembrete.titulo,
          kmInicial: escolha.dados.odometroConclusaoKm ?? _odometroAtual,
        );
        if (mounted) await _carregar();
      }
    } catch (_) {
      mensagens.showSnackBar(
        const SnackBar(content: Text('Não foi possível concluir o lembrete.')),
      );
    }
  }

  Future<void> _excluir(Lembrete lembrete) async {
    final mensagens = ScaffoldMessenger.of(context);
    try {
      await _locais.excluir(lembrete.id);
      await _notificacoes.cancelarParaLembrete(lembrete.id);
      await _carregar();
    } catch (_) {
      mensagens.showSnackBar(
        const SnackBar(content: Text('Não foi possível excluir o lembrete.')),
      );
      return;
    }
    if (!mounted) return;
    mensagens.clearSnackBars();
    mensagens.showSnackBar(
      SnackBar(
        content: const Text('Lembrete excluído'),
        duration: const Duration(seconds: 8),
        persist: false,
        action: SnackBarAction(
          label: 'Desfazer',
          textColor: Visual.azulClaro,
          onPressed: () async {
            try {
              await _locais.desfazerExclusao(lembrete.id);
              final restaurado = await _locais.buscarPorId(lembrete.id);
              if (restaurado != null && !restaurado.concluido) {
                await _notificacoes.agendarParaLembrete(
                  restaurado,
                  nomeVeiculo: _nomeVeiculo,
                );
              }
              if (mounted) await _carregar();
            } catch (_) {
              mensagens.showSnackBar(
                const SnackBar(content: Text('Não foi possível desfazer.')),
              );
            }
          },
        ),
      ),
    );
  }

  Color _corStatus(StatusLembrete status) => switch (status) {
    StatusLembrete.vencido => Visual.erro,
    StatusLembrete.proximo => corStatusProximo,
    StatusLembrete.emDia => Visual.sucesso,
    StatusLembrete.concluido => Visual.secundario,
  };

  String _resumoCriterios(AvaliacaoLembrete a) {
    final partes = <String>[];
    final l = a.lembrete;
    if (l.dataAlvo != null) {
      final d = a.diasRestantes;
      final dataFmt = formatarData(l.dataAlvo!);
      if (d == null) {
        partes.add(dataFmt);
      } else if (d < 0) {
        final atraso = -d;
        partes.add(
          '$dataFmt (vencido há $atraso ${atraso == 1 ? 'dia' : 'dias'})',
        );
      } else if (d == 0) {
        partes.add('$dataFmt (vence hoje)');
      } else {
        partes.add('$dataFmt (em $d ${d == 1 ? 'dia' : 'dias'})');
      }
    }
    if (l.odometroAlvoKm != null) {
      final alvoFmt = '${formatarDecimal(l.odometroAlvoKm!, 0)} km';
      final km = a.kmRestantes;
      if (km == null) {
        partes.add(alvoFmt);
      } else if (km <= 0) {
        final exc = -km;
        partes.add(
          exc == 0
              ? '$alvoFmt (atingido)'
              : '$alvoFmt (+${formatarDecimal(exc, 0)} km)',
        );
      } else {
        partes.add('$alvoFmt (faltam ${formatarDecimal(km, 0)} km)');
      }
    }
    return partes.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final filtrados = _filtroStatus == null
        ? _ativos
        : _ativos.where((a) => a.status == _filtroStatus).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text('Lembretes · ${_nomeVeiculo ?? 'Veículo'}'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('fab_novo_lembrete'),
        onPressed: () => _abrirCadastro(),
        icon: const Icon(Icons.add),
        label: const Text('Novo lembrete'),
      ),
      body: _carregando
          ? const Center(child: CircularProgressIndicator())
          : _erro != null
          ? Center(child: Text(_erro!))
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: SegmentedButton<bool>(
                    segments: [
                      ButtonSegment(
                        value: false,
                        label: Text('Ativos (${_ativos.length})'),
                      ),
                      ButtonSegment(
                        value: true,
                        label: Text('Concluídos (${_concluidos.length})'),
                      ),
                    ],
                    selected: {_verConcluidos},
                    onSelectionChanged: (s) =>
                        setState(() => _verConcluidos = s.first),
                  ),
                ),
                if (!_verConcluidos && _ativos.isNotEmpty)
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    child: Row(
                      children: [
                        ChoiceChip(
                          label: const Text('Todos'),
                          selected: _filtroStatus == null,
                          onSelected: (_) =>
                              setState(() => _filtroStatus = null),
                        ),
                        const SizedBox(width: 8),
                        for (final s in [
                          StatusLembrete.vencido,
                          StatusLembrete.proximo,
                          StatusLembrete.emDia,
                        ]) ...[
                          ChoiceChip(
                            label: Text(s.rotulo),
                            selected: _filtroStatus == s,
                            onSelected: (_) => setState(
                              () => _filtroStatus = _filtroStatus == s
                                  ? null
                                  : s,
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ],
                    ),
                  ),
                Expanded(
                  child: _verConcluidos
                      ? _listaConcluidos()
                      : _listaAtivos(filtrados),
                ),
              ],
            ),
    );
  }

  Widget _listaAtivos(List<AvaliacaoLembrete> itens) {
    if (itens.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(Visual.margem),
          child: Text(
            _ativos.isEmpty
                ? 'Nenhum lembrete ativo para este veículo.\nToque em "Novo lembrete" para cadastrar.'
                : 'Nenhum lembrete com este status.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Visual.secundario),
          ),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
      itemCount: itens.length,
      itemBuilder: (context, i) {
        final a = itens[i];
        final l = a.lembrete;
        final cor = _corStatus(a.status);
        return Cartao(
          aoTocar: () => _abrirCadastro(l),
          filhos: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: cor.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: cor.withValues(alpha: 0.5)),
                  ),
                  child: Text(
                    a.status.rotulo,
                    style: TextStyle(
                      color: cor,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
                if (l.recorrente) ...[
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.repeat,
                    size: 16,
                    color: Visual.secundario,
                  ),
                ],
                const Spacer(),
                IconButton(
                  tooltip: 'Concluir',
                  icon: const Icon(Icons.check_circle_outline),
                  onPressed: () => _concluir(l),
                ),
                IconButton(
                  tooltip: 'Excluir',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _excluir(l),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              l.titulo,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              _resumoCriterios(a),
              style: const TextStyle(color: Visual.secundario, fontSize: 13),
            ),
            if (l.observacao != null && l.observacao!.trim().isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                l.observacao!,
                style: const TextStyle(color: Visual.secundario, fontSize: 12),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _listaConcluidos() {
    if (_concluidos.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(Visual.margem),
          child: Text(
            'Nenhum lembrete concluído ainda.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Visual.secundario),
          ),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
      itemCount: _concluidos.length,
      itemBuilder: (context, i) {
        final l = _concluidos[i];
        final detalhes = <String>[
          if (l.concluidoEm != null)
            'Concluído em ${formatarData(l.concluidoEm!)}',
          if (l.odometroConclusaoKm != null)
            '${formatarDecimal(l.odometroConclusaoKm!, 0)} km',
        ].join(' · ');
        return Cartao(
          filhos: [
            Row(
              children: [
                const Icon(
                  Icons.check_circle,
                  size: 18,
                  color: Visual.sucesso,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l.titulo,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Excluir',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _excluir(l),
                ),
              ],
            ),
            if (detalhes.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  detalhes,
                  style: const TextStyle(
                    color: Visual.secundario,
                    fontSize: 13,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
