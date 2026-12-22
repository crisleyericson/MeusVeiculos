import 'package:flutter/material.dart';

import '../../../nucleo/formatacao/capitalizacao.dart';
import '../../../nucleo/visual/tema.dart';
import '../../lembretes/apresentacao/cadastro_lembrete_page.dart';
import '../dados/manutencoes_locais.dart';
import '../dados/registros_locais.dart';
import '../dominio/calculo_abastecimento.dart';
import '../dominio/manutencoes.dart';
import '../dominio/registros.dart';
import '../dominio/veiculo.dart';
import 'campo_numero.dart';
import 'componentes_veiculo.dart';
import 'formatadores_veiculo.dart';
import 'odometro_page.dart'
    show
        AcaoConflito,
        mensagemDesfazerRecusado,
        mensagemOdometro,
        mostrarConflitoOdometro;

/// Abre o registro ou a edição de uma manutenção. Devolve verdadeiro se gravou.
Future<bool> abrirManutencao(
  BuildContext context, {
  required RegistrosLocais registros,
  required Veiculo veiculo,
  Manutencao? manutencao,
  CategoriaManutencao? categoriaInicial,
  String? descricaoInicial,
  int? kmInicial,
}) async =>
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ManutencaoPage(
          registros: registros,
          veiculo: veiculo,
          manutencao: manutencao,
          categoriaInicial: categoriaInicial,
          descricaoInicial: descricaoInicial,
          kmInicial: kmInicial,
        ),
      ),
    ) ??
    false;

/// Exclui com opção de desfazer, no mesmo padrão dos abastecimentos.
Future<void> excluirManutencao(
  BuildContext context, {
  required RegistrosLocais registros,
  required Manutencao item,
  required Future<void> Function() aoMudar,
}) async {
  final mensagens = ScaffoldMessenger.of(context);
  final locais = ManutencoesLocais(registros);
  try {
    await locais.excluir(item.id);
  } catch (_) {
    mensagens.showSnackBar(
      const SnackBar(content: Text('Não foi possível excluir.')),
    );
    return;
  }
  try {
    await aoMudar();
  } catch (_) {}
  mensagens.clearSnackBars();
  mensagens.showSnackBar(
    SnackBar(
      content: const Text('Manutenção excluída'),
      duration: const Duration(seconds: 8),
      persist: false,
      action: SnackBarAction(
        label: 'Desfazer',
        textColor: Visual.azulClaro,
        onPressed: () async {
          try {
            await locais.desfazerExclusao(item.id);
            await aoMudar();
          } on OdometroRecusado catch (e) {
            mensagens.showSnackBar(
              SnackBar(content: Text(mensagemDesfazerRecusado(e))),
            );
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

/// Opções de uma manutenção: devolve `true` para editar, `false` para excluir.
Future<bool?> opcoesManutencao(BuildContext context) =>
    showModalBottomSheet<bool>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Editar'),
              onTap: () => Navigator.pop(context, true),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('Excluir'),
              onTap: () => Navigator.pop(context, false),
            ),
          ],
        ),
      ),
    );

/// Registro e edição de uma manutenção (MAN-01, MAN-03).
class ManutencaoPage extends StatefulWidget {
  const ManutencaoPage({
    required this.registros,
    required this.veiculo,
    this.manutencao,
    this.categoriaInicial,
    this.descricaoInicial,
    this.kmInicial,
    super.key,
  });

  final RegistrosLocais registros;
  final Veiculo veiculo;

  /// Nulo para uma manutenção nova.
  final Manutencao? manutencao;
  final CategoriaManutencao? categoriaInicial;
  final String? descricaoInicial;
  final int? kmInicial;

  @override
  State<ManutencaoPage> createState() => _ManutencaoPageState();
}

class _ManutencaoPageState extends State<ManutencaoPage> {
  late final _anterior = widget.manutencao;
  late DateTime _data = _anterior?.dataHora ?? DateTime.now();
  late TipoManutencao _tipo = _anterior?.tipo ?? TipoManutencao.preventiva;
  late CategoriaManutencao? _categoria =
      _anterior?.categoria ?? widget.categoriaInicial;
  late bool _correcao = _anterior?.motivoCorrecao != null;

  /// Total digitado pela pessoa: deixa de acompanhar a soma automática.
  late bool _totalManual = _anterior != null;
  late final _km = TextEditingController(
    text: _anterior != null
        ? formatarDecimal(_anterior.km, 0)
        : widget.kmInicial != null
        ? formatarDecimal(widget.kmInicial!, 0)
        : '',
  );
  late final _descricao = TextEditingController(
    text: _anterior?.descricao ?? widget.descricaoInicial,
  );
  late final _pecas = TextEditingController(
    text: _reais(_anterior?.pecasCentavos),
  );
  late final _maoDeObra = TextEditingController(
    text: _reais(_anterior?.maoDeObraCentavos),
  );
  late final _total = TextEditingController(
    text: _anterior == null ? '' : formatarDecimal(_anterior.totalCentavos, 2),
  );
  late final _oficina = TextEditingController(text: _anterior?.oficina);
  late final _observacao = TextEditingController(text: _anterior?.observacao);
  late final _motivo = TextEditingController(text: _anterior?.motivoCorrecao);
  int? _ultimoKm;
  bool _salvando = false;
  bool _alterado = false;
  String? _erro;

  static String _reais(int? centavos) =>
      centavos == null ? '' : formatarDecimal(centavos, 2);

  int? get _valorPecas => lerDecimal(_pecas.text, 2);
  int? get _valorMaoDeObra => lerDecimal(_maoDeObra.text, 2);
  int? get _valorTotal => lerDecimal(_total.text, 2);

  @override
  void initState() {
    super.initState();
    _carregarUltimaLeitura();
  }

  @override
  void dispose() {
    for (final c in [
      _km,
      _descricao,
      _pecas,
      _maoDeObra,
      _total,
      _oficina,
      _observacao,
      _motivo,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _carregarUltimaLeitura() async {
    try {
      final leituras = await widget.registros.listarLeituras(widget.veiculo.id);
      if (mounted) setState(() => _ultimoKm = leituras.firstOrNull?.km);
    } catch (_) {
      // Só a dica do campo fica ausente; a validação acontece ao salvar.
    }
  }

  void _mudar(VoidCallback mudanca) => setState(() {
    mudanca();
    _alterado = true;
  });

  /// Sem total digitado, o total acompanha peças + mão de obra.
  void _somar() {
    if (_totalManual) return;
    final pecas = _valorPecas;
    final maoDeObra = _valorMaoDeObra;
    _total.text = pecas == null && maoDeObra == null
        ? ''
        : formatarDecimal((pecas ?? 0) + (maoDeObra ?? 0), 2);
  }

  Future<void> _confirmarDescarte() async {
    final descartar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Descartar alterações?'),
        content: const Text('Os dados preenchidos serão perdidos.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Continuar editando'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Descartar'),
          ),
        ],
      ),
    );
    if (descartar == true && mounted) Navigator.pop(context);
  }

  Future<void> _salvar() async {
    final km = lerInteiro(_km.text);
    final total = _valorTotal;
    final falta = km == null || km < 0
        ? 'Informe o odômetro.'
        : _categoria == null
        ? 'Escolha a categoria.'
        : total == null
        ? 'Informe o total (use 0,00 para serviço sem custo).'
        : _correcao && _motivo.text.trim().isEmpty
        ? 'Informe o motivo da correção.'
        : null;
    if (falta != null) {
      setState(() => _erro = falta);
      return;
    }
    setState(() {
      _salvando = true;
      _erro = null;
    });
    OdometroRecusado? conflito;
    try {
      final idSalvo = await ManutencoesLocais(widget.registros).salvar(
        widget.veiculo.id,
        DadosManutencao(
          dataHora: _data,
          km: km!,
          tipo: _tipo,
          categoria: _categoria!,
          totalCentavos: total!,
          descricao: _descricao.text,
          pecasCentavos: _valorPecas,
          maoDeObraCentavos: _valorMaoDeObra,
          oficina: _oficina.text,
          observacao: _observacao.text,
          motivoCorrecao: _correcao ? _motivo.text : null,
        ),
        id: _anterior?.id,
      );
      if (!mounted) return;
      final mensagens = ScaffoldMessenger.maybeOf(context);
      final navegador = Navigator.of(context);
      final tituloSugerido = _descricao.text.trim().isNotEmpty
          ? _descricao.text.trim()
          : _categoria!.rotulo;
      final categoriaSalva = _categoria;
      navegador.pop(true);
      if (_anterior == null && mensagens != null) {
        mensagens.clearSnackBars();
        mensagens.showSnackBar(
          SnackBar(
            content: const Text('Criar lembrete para a próxima manutenção?'),
            duration: const Duration(seconds: 8),
            persist: false,
            action: SnackBarAction(
              label: 'Criar lembrete',
              textColor: Visual.azulClaro,
              onPressed: () {
                navegador.push<bool>(
                  MaterialPageRoute(
                    builder: (_) => CadastroLembretePage(
                      registros: widget.registros,
                      veiculo: widget.veiculo,
                      tituloInicial: tituloSugerido,
                      categoriaInicial: categoriaSalva,
                      manutencaoOrigemIdInicial: idSalvo,
                    ),
                  ),
                );
              },
            ),
          ),
        );
      }
      return;
    } on OdometroRecusado catch (e) {
      _erro = mensagemOdometro(e);
      conflito = e;
    } on RegistroInvalido catch (e) {
      _erro = e.mensagem;
    } catch (_) {
      _erro = 'Não foi possível salvar a manutenção.';
    }
    if (mounted) setState(() => _salvando = false);
    if (conflito != null && mounted) await _resolverConflito(conflito);
  }

  /// O formulário continua preenchido; nada é alterado sem a escolha.
  Future<void> _resolverConflito(OdometroRecusado conflito) async {
    final acao = await mostrarConflitoOdometro(context, conflito);
    if (!mounted) return;
    if (acao == AcaoConflito.corrigir) {
      setState(() => _correcao = true);
    } else if (acao == AcaoConflito.ajustarDataInicial) {
      try {
        await widget.registros.ajustarDataLeituraInicial(
          widget.veiculo.id,
          conflito.sugestaoDataInicial!,
        );
      } on OdometroRecusado catch (e) {
        if (mounted) setState(() => _erro = mensagemOdometro(e));
        return;
      } on RegistroInvalido catch (e) {
        if (mounted) setState(() => _erro = e.mensagem);
        return;
      }
      if (mounted) await _salvar();
    }
  }

  @override
  Widget build(BuildContext context) {
    final divergente = totalDivergente(
      _valorPecas,
      _valorMaoDeObra,
      _valorTotal,
    );
    return PopScope(
      canPop: !_alterado,
      onPopInvokedWithResult: (saiu, _) {
        if (!saiu && !_salvando) _confirmarDescarte();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            _anterior == null ? 'Nova manutenção' : 'Editar manutenção',
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(Visual.margem),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Cartao(
                filhos: [
                  Row(
                    children: [
                      LogoMarca(
                        widget.veiculo.marca,
                        tipo: widget.veiculo.tipo,
                        tamanho: 32,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(widget.veiculo.apelido ?? 'Veículo'),
                      ),
                    ],
                  ),
                ],
              ),
              CampoDataHora(
                valor: _data,
                aoMudar: (v) => _mudar(() => _data = v),
              ),
              const SizedBox(height: 12),
              CampoNumero(
                key: const Key('campo_km'),
                controller: _km,
                rotulo: 'Odômetro *',
                sufixo: 'km',
                aoMudar: (_) => _mudar(() {}),
                ajuda: _ultimoKm == null
                    ? null
                    : 'Última leitura: ${formatarOdometro(_ultimoKm)}',
              ),
              const SizedBox(height: 12),
              SegmentedButton<TipoManutencao>(
                key: const Key('campo_tipo'),
                segments: [
                  for (final t in TipoManutencao.values)
                    ButtonSegment(value: t, label: Text(t.rotulo)),
                ],
                selected: {_tipo},
                onSelectionChanged: (s) => _mudar(() => _tipo = s.single),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<CategoriaManutencao>(
                key: const Key('campo_categoria'),
                initialValue: _categoria,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Categoria *'),
                items: [
                  for (final c in CategoriaManutencao.values)
                    DropdownMenuItem(value: c, child: Text(c.rotulo)),
                ],
                onChanged: (c) => _mudar(() => _categoria = c),
              ),
              const SizedBox(height: 12),
              CampoTexto(
                key: const Key('campo_descricao'),
                controller: _descricao,
                rotulo: _categoria == CategoriaManutencao.outros
                    ? 'Descrição do serviço *'
                    : 'Descrição do serviço',
                aoMudar: (_) => _mudar(() {}),
              ),
              const SizedBox(height: 12),
              CampoNumero(
                key: const Key('campo_pecas'),
                controller: _pecas,
                rotulo: 'Peças',
                casas: 2,
                mascara: true,
                prefixo: 'R\$ ',
                aoMudar: (_) => _mudar(_somar),
              ),
              const SizedBox(height: 12),
              CampoNumero(
                key: const Key('campo_mao_de_obra'),
                controller: _maoDeObra,
                rotulo: 'Mão de obra',
                casas: 2,
                mascara: true,
                prefixo: 'R\$ ',
                aoMudar: (_) => _mudar(_somar),
              ),
              const SizedBox(height: 12),
              CampoNumero(
                key: const Key('campo_total'),
                controller: _total,
                rotulo: 'Total *',
                casas: 2,
                mascara: true,
                zeroVisivel: true,
                selecionarAoFocar: () => !_totalManual,
                prefixo: 'R\$ ',
                aoMudar: (v) => _mudar(() => _totalManual = v.isNotEmpty),
                ajuda: 'Use 0,00 para serviço sem custo',
              ),
              if (divergente)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    key: const Key('aviso_divergencia'),
                    children: [
                      const Icon(
                        Icons.warning_amber,
                        color: Visual.azulClaro,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Peças + mão de obra somam '
                          '${formatarReais((_valorPecas ?? 0) + (_valorMaoDeObra ?? 0))}, '
                          'diferente do total. Você pode salvar mesmo assim.',
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              CampoTexto(
                key: const Key('campo_oficina'),
                controller: _oficina,
                rotulo: 'Oficina ou prestador',
                aoMudar: (_) => _mudar(() {}),
              ),
              const SizedBox(height: 12),
              CampoTexto(
                key: const Key('campo_observacao'),
                controller: _observacao,
                rotulo: 'Observação',
                aoMudar: (_) => _mudar(() {}),
              ),
              if (_correcao) ...[
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: _correcao,
                  onChanged: (v) => _mudar(() => _correcao = v ?? false),
                  title: const Text('É uma correção do odômetro'),
                ),
                CampoTexto(
                  key: const Key('campo_motivo'),
                  controller: _motivo,
                  rotulo: 'Motivo *',
                  aoMudar: (_) => _mudar(() {}),
                ),
              ],
              if (_erro != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      _erro!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('salvar_manutencao'),
                onPressed: _salvando ? null : _salvar,
                child: const Text('Salvar manutenção'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Manutenções de um veículo, com inclusão, edição e exclusão (MAN-02).
class ManutencoesPage extends StatefulWidget {
  const ManutencoesPage({
    required this.registros,
    required this.veiculo,
    super.key,
  });

  final RegistrosLocais registros;
  final Veiculo veiculo;

  @override
  State<ManutencoesPage> createState() => _ManutencoesPageState();
}

class _ManutencoesPageState extends State<ManutencoesPage> {
  List<Manutencao>? _itens;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    try {
      final itens = await ManutencoesLocais(widget.registros)
          .listar(widget.veiculo.id);
      if (mounted) {
        setState(() {
          _itens = itens;
          _erro = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _erro = 'Não foi possível carregar as manutenções.');
      }
    }
  }

  Future<void> _abrir([Manutencao? item]) async {
    await abrirManutencao(
      context,
      registros: widget.registros,
      veiculo: widget.veiculo,
      manutencao: item,
    );
    if (mounted) await _carregar();
  }

  Future<void> _opcoes(Manutencao item) async {
    final editar = await opcoesManutencao(context);
    if (editar == null || !mounted) return;
    if (editar) {
      await _abrir(item);
    } else {
      await excluirManutencao(
        context,
        registros: widget.registros,
        item: item,
        aoMudar: () async {
          if (mounted) await _carregar();
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final itens = _itens;
    return Scaffold(
      appBar: AppBar(title: const Text('Manutenções')),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
          child: FilledButton.icon(
            key: const Key('nova_manutencao'),
            onPressed: _abrir,
            icon: const Icon(Icons.add),
            label: const Text('Nova manutenção'),
          ),
        ),
      ),
      body: _erro != null
          ? Center(child: Text(_erro!))
          : itens == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(Visual.margem),
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    widget.veiculo.apelido ?? 'Veículo',
                    style: const TextStyle(color: Visual.secundario),
                  ),
                ),
                if (itens.isEmpty)
                  const Text('Nenhuma manutenção registrada.')
                else ...[
                  for (final item in itens)
                    Cartao(
                      aoTocar: () => _opcoes(item),
                      filhos: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                item.titulo,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Text(
                              formatarReais(item.totalCentavos),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          [
                            item.tipo.rotulo,
                            item.categoria.rotulo,
                            formatarOdometro(item.km),
                            '${formatarData(item.dataHora)} ${formatarHora(item.dataHora)}',
                            ?item.oficina,
                          ].join(' · '),
                          style: const TextStyle(
                            color: Visual.secundario,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  const Text(
                    'Toque em uma manutenção para editar ou excluir.',
                    style: TextStyle(color: Visual.secundario),
                  ),
                ],
              ],
            ),
    );
  }
}
