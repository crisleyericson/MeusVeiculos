import 'package:flutter/material.dart';

import '../../../nucleo/visual/tema.dart';
import '../../lembretes/apresentacao/lembretes_page.dart';
import '../../financeiro/apresentacao/fluxos_financeiros.dart';
import '../../financeiro/dados/financeiro_locais.dart';
import '../dados/registros_locais.dart';
import '../dominio/calculo_abastecimento.dart';
import '../dominio/registros.dart';
import '../dominio/veiculo.dart';
import '../dominio/veiculo_regras.dart';
import '../dominio/veiculo_repositorio.dart';
import 'abastecimento_page.dart';
import 'cadastro_veiculo_page.dart';
import 'componentes_veiculo.dart';
import 'formatadores_veiculo.dart';
import 'historico_page.dart';
import 'manutencao_page.dart';
import 'odometro_page.dart';

class DetalhesVeiculoPage extends StatefulWidget {
  const DetalhesVeiculoPage({
    required this.veiculo,
    this.repositorio,
    this.registros,
    super.key,
  });

  final Veiculo veiculo;
  final VeiculoRepositorio? repositorio;

  /// Nulo oculta odômetro e abastecimentos.
  final RegistrosLocais? registros;

  @override
  State<DetalhesVeiculoPage> createState() => _DetalhesVeiculoPageState();
}

class _DetalhesVeiculoPageState extends State<DetalhesVeiculoPage> {
  late Veiculo _veiculo = widget.veiculo;
  // D-20: após salvar a edição permanece-se nos detalhes; a garagem só
  // precisa recarregar quando o usuário voltar.
  bool _alterado = false;
  // WR-05: enquanto definirPrincipal escreve, o voltar é ignorado e a estrela
  // fica desabilitada, para a recarga da garagem não se perder.
  bool _processando = false;

  List<Leitura> _leituras = const [];
  List<Abastecimento> _abastecimentos = const [];

  @override
  void initState() {
    super.initState();
    _carregarRegistros();
  }

  Future<void> _carregarRegistros() async {
    final registros = widget.registros;
    if (registros == null) return;
    try {
      final leituras = await registros.listarLeituras(_veiculo.id);
      final abastecimentos = await registros.listarAbastecimentos(_veiculo.id);
      if (!mounted) return;
      setState(() {
        _leituras = leituras;
        _abastecimentos = abastecimentos;
      });
    } catch (_) {
      // O cadastro continua visível; as telas de registro informam a falha.
    }
  }

  /// Relê o veículo e os registros depois de uma tela que pode alterá-los.
  Future<void> _atualizar() async {
    final atual = (await widget.repositorio!.listarAtivos())
        .where((v) => v.id == _veiculo.id)
        .firstOrNull;
    if (!mounted) return;
    setState(() {
      _alterado = true;
      if (atual != null) _veiculo = atual;
    });
    await _carregarRegistros();
  }

  Future<void> _abrir(Widget tela) async {
    await Navigator.push<Object?>(
      context,
      MaterialPageRoute(builder: (_) => tela),
    );
    if (mounted) await _atualizar();
  }

  Future<void> _editar() async {
    final salvo = await Navigator.push<Object?>(
      context,
      MaterialPageRoute(
        builder: (_) => CadastroVeiculoPage(
          repositorio: widget.repositorio!,
          veiculo: _veiculo,
        ),
      ),
    );
    if (salvo is! CadastroVeiculo || !mounted) return;
    final informouTipo = salvo.tipo != null;
    setState(() {
      _alterado = true;
      _veiculo = Veiculo(
        id: _veiculo.id,
        ativo: _veiculo.ativo,
        principal: _veiculo.principal,
        apelido: salvo.apelido,
        marca: salvo.marca,
        modelo: salvo.modelo,
        ano: salvo.ano,
        odometroInicialKm:
            _veiculo.odometroInicialKm ?? salvo.odometroInicialKm,
        placaNormalizada: salvo.placaNormalizada,
        tipo: salvo.tipo ?? _veiculo.tipo,
        combustiveis: salvo.combustiveis.isEmpty
            ? _veiculo.combustiveis
            : salvo.combustiveis,
        capacidadeTanqueMl: informouTipo
            ? salvo.capacidadeTanqueMl
            : _veiculo.capacidadeTanqueMl,
        capacidadeGnvMilesimosM3: informouTipo
            ? salvo.capacidadeGnvMilesimosM3
            : _veiculo.capacidadeGnvMilesimosM3,
        odometroAtualKm: _veiculo.odometroAtualKm ?? salvo.odometroInicialKm,
      );
    });
    if (widget.registros != null) await _atualizar();
  }

  Future<void> _abastecer() async {
    await abrirAbastecimento(
      context,
      repositorio: widget.repositorio!,
      registros: widget.registros!,
      veiculo: _veiculo,
    );
    if (mounted) await _atualizar();
  }

  @override
  Widget build(BuildContext context) {
    final repositorio = widget.repositorio;
    final veiculo = _veiculo;
    return PopScope<Object?>(
      canPop: !_alterado && !_processando,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_processando) Navigator.pop(context, true);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(veiculo.apelido ?? 'Detalhes do veículo'),
          actions: [
            if (repositorio != null && veiculo.ativo && !veiculo.principal)
              IconButton(
                icon: const Icon(Icons.star_border),
                tooltip: 'Definir como principal',
                onPressed: _processando
                    ? null
                    : () async {
                        try {
                          final possuiPrincipal =
                              (await repositorio.listarAtivos()).any(
                                (outro) =>
                                    outro.principal && outro.id != veiculo.id,
                              );
                          if (!context.mounted) return;
                          final confirmar = await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: Text(
                                possuiPrincipal
                                    ? 'Substituir veículo principal?'
                                    : 'Definir este veículo como principal?',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context, false),
                                  child: const Text('Cancelar'),
                                ),
                                FilledButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  child: const Text('Definir como principal'),
                                ),
                              ],
                            ),
                          );
                          if (confirmar == true) {
                            setState(() => _processando = true);
                            await repositorio.definirPrincipal(veiculo.id);
                            if (!context.mounted) return;
                            // WR-07: reconcile by id only while the form owns the top route.
                            if (ModalRoute.of(context)?.isCurrent == false) {
                              final persistido =
                                  (await repositorio.listarAtivos())
                                      .where((item) => item.id == veiculo.id)
                                      .firstOrNull;
                              if (!context.mounted) return;
                              if (persistido == null) {
                                throw StateError('veículo não encontrado');
                              }
                              setState(() {
                                _veiculo = persistido;
                                _processando = false;
                                _alterado = true;
                              });
                            } else {
                              Navigator.pop(context, true);
                            }
                          }
                        } catch (_) {
                          if (!context.mounted) return;
                          setState(() => _processando = false);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Não foi possível definir o veículo como principal.',
                              ),
                            ),
                          );
                        }
                      },
              ),
            if (repositorio != null && veiculo.ativo)
              IconButton(
                icon: const Icon(Icons.archive_outlined),
                tooltip: 'Inativar veículo',
                onPressed: _processando
                    ? null
                    : () async {
                        final confirmar = await showDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('Inativar veículo?'),
                            content: const Text(
                              'O veículo sairá da garagem ativa, mas seus dados serão preservados e poderão ser recuperados.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context, false),
                                child: const Text('Cancelar'),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.pop(context, true),
                                child: const Text('Inativar'),
                              ),
                            ],
                          ),
                        );
                        if (confirmar != true || !context.mounted) return;
                        setState(() => _processando = true);
                        try {
                          await repositorio.inativar(veiculo.id);
                          if (context.mounted) Navigator.pop(context, true);
                        } catch (_) {
                          if (!context.mounted) return;
                          setState(() => _processando = false);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Não foi possível inativar o veículo.',
                              ),
                            ),
                          );
                        }
                      },
              ),
            if (repositorio != null)
              IconButton(
                icon: const Icon(Icons.edit),
                tooltip: 'Editar',
                onPressed: _editar,
              ),
          ],
        ),
        bottomNavigationBar:
            widget.registros == null || repositorio == null || !veiculo.ativo
            ? null
            : SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                  child: FilledButton.icon(
                    onPressed: _abastecer,
                    icon: const Icon(Icons.add),
                    label: const Text('Abastecer'),
                  ),
                ),
              ),
        body: ListView(
          padding: const EdgeInsets.all(24),
          children: _conteudo(veiculo),
        ),
      ),
    );
  }

  List<Widget> _conteudo(Veiculo veiculo) {
    final registros = widget.registros;
    final atual = _leituras.firstOrNull;
    final ultimo = _abastecimentos.firstOrNull;
    const secundario = TextStyle(color: Visual.secundario);
    final placa = veiculo.placaNormalizada;
    return [
      Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Row(
          children: [
            LogoMarca(veiculo.marca, tipo: veiculo.tipo, tamanho: 44),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                [
                  '${veiculo.marca ?? 'Não informado'} ${veiculo.modelo ?? ''}${veiculo.ano == null ? '' : ' · ${veiculo.ano}'}',
                  [
                    if (placa != null) VeiculoRegras.formatarPlaca(placa),
                    ?veiculo.tipo?.rotulo,
                  ].join(' · '),
                ].where((linha) => linha.isNotEmpty).join('\n'),
                style: secundario,
              ),
            ),
          ],
        ),
      ),
      Cartao(
        filhos: [
          const Text('Odômetro atual', style: secundario),
          Text(
            formatarOdometro(veiculo.odometroAtualKm),
            style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800),
          ),
          if (atual != null)
            Text(
              '${atual.origem.rotulo} em ${formatarData(atual.dataHora)}',
              style: secundario,
            ),
          if (registros != null && veiculo.ativo) ...[
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () =>
                  _abrir(OdometroPage(registros: registros, veiculo: veiculo)),
              child: const Text('Atualizar odômetro'),
            ),
          ],
        ],
      ),
      if (registros != null)
        Cartao(
          key: const Key('cartao_manutencoes'),
          aoTocar: () =>
              _abrir(ManutencoesPage(registros: registros, veiculo: veiculo)),
          filhos: [
            const Text('Manutenções', style: secundario),
            const Text('Histórico de serviços e custos'),
          ],
        ),
      if (registros != null)
        Cartao(
          key: const Key('cartao_lembretes'),
          aoTocar: () =>
              _abrir(LembretesPage(registros: registros, veiculo: veiculo)),
          filhos: [
            const Text('Lembretes', style: secundario),
            const Text('Vencimentos e próximos avisos'),
          ],
        ),
      if (registros != null && widget.repositorio != null)
        Cartao(
          aoTocar: () => _abrir(
            HistoricoPage(
              repositorio: widget.repositorio!,
              registros: registros,
              veiculo: veiculo,
            ),
          ),
          filhos: [
            const Text('Último abastecimento', style: secundario),
            if (ultimo == null)
              const Text('Nenhum ainda.')
            else ...[
              Text(
                formatarReais(ultimo.totalCentavos),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '${ultimo.combustivel.rotulo} · ${formatarDecimal(ultimo.quantidadeMilesimos, 3)} ${ultimo.combustivel.unidade} · ${formatarReais3(ultimo.precoMilesimos)}/${ultimo.combustivel.unidade}',
                style: secundario,
              ),
            ],
            const SizedBox(height: 8),
            const Text(
              'Ver histórico ›',
              style: TextStyle(
                color: Visual.azulClaro,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      if (registros != null && widget.repositorio != null)
        Cartao(
          key: const Key('cartao_financeiro'),
          aoTocar: () async {
            await abrirHistoricoFinanceiro(
              context,
              repositorio: widget.repositorio!,
              registros: registros,
              financeiro: FinanceiroLocais(registros),
              veiculos: [_veiculo],
              idVeiculoAtivo: _veiculo.id,
            );
            if (mounted) await _atualizar();
          },
          filhos: [
            const Text('Histórico financeiro', style: secundario),
            const Text('Despesas, receitas, combustível e manutenção'),
          ],
        ),
      Cartao(
        filhos: [
          const Text('Combustíveis', style: secundario),
          Text(
            veiculo.combustiveis.isEmpty
                ? 'Não informado'
                : veiculo.combustiveis.map((c) => c.rotulo).join(', '),
          ),
          if (veiculo.capacidadeTanqueMl != null)
            Text(
              'Tanque: ${_capacidade(veiculo.capacidadeTanqueMl!)} L',
              style: secundario,
            ),
          if (veiculo.capacidadeGnvMilesimosM3 != null)
            Text(
              'Cilindro GNV: ${_capacidade(veiculo.capacidadeGnvMilesimosM3!)} m³',
              style: secundario,
            ),
        ],
      ),
    ];
  }

  static String _capacidade(int milesimos) =>
      formatarDecimal(milesimos, 3).replaceFirst(RegExp(r',?0+$'), '');
}
