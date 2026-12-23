import 'package:flutter/material.dart';

import '../../../nucleo/formatacao/capitalizacao.dart';
import '../../../nucleo/formatacao/limites_data.dart';
import '../../../nucleo/formatacao/numeros.dart';
import '../../../nucleo/visual/tema.dart';
import '../../veiculos/apresentacao/campo_numero.dart';
import '../../veiculos/apresentacao/componentes_veiculo.dart';
import '../../veiculos/apresentacao/formatadores_veiculo.dart';
import '../../veiculos/apresentacao/odometro_page.dart'
    show AcaoConflito, mensagemOdometro, mostrarConflitoOdometro;
import '../../veiculos/dominio/registros.dart';
import '../../veiculos/dominio/veiculo.dart';
import '../dominio/categorias.dart';
import '../dominio/lancamentos.dart';
import '../dominio/repositorio.dart';
import 'categorias_ui.dart';

/// Registro e edição de despesa ou receita. Isolado: só conhece o
/// [FinanceiroRepositorio]; a ligação com a persistência real é da Etapa B e a
/// navegação a partir do Início, da Etapa C. Devolve verdadeiro se gravou.
class FormularioFinanceiroPage extends StatefulWidget {
  const FormularioFinanceiroPage({
    required this.repositorio,
    required this.tipo,
    required this.veiculos,
    this.idVeiculoAtivo,
    this.despesa,
    this.receita,
    this.agora = DateTime.now,
    super.key,
  }) : assert(
         (despesa == null && receita == null) ||
             (despesa != null && tipo == TipoLancamento.despesa) ||
             (receita != null && tipo == TipoLancamento.receita),
       );

  final FinanceiroRepositorio repositorio;
  final TipoLancamento tipo;
  final List<Veiculo> veiculos;

  /// Veículo selecionado no Início; vira o preenchimento automático.
  final String? idVeiculoAtivo;

  /// Lançamento em edição (um dos dois, conforme o [tipo]).
  final Despesa? despesa;
  final Receita? receita;
  final DateTime Function() agora;

  @override
  State<FormularioFinanceiroPage> createState() =>
      _FormularioFinanceiroPageState();
}

class _FormularioFinanceiroPageState extends State<FormularioFinanceiroPage> {
  bool get _ehDespesa => widget.tipo == TipoLancamento.despesa;
  bool get _edicao => widget.despesa != null || widget.receita != null;

  late final CategoriaFinanceira? _categoriaAnterior =
      widget.despesa?.categoria ?? widget.receita?.categoria;
  late Veiculo? _veiculo = _veiculoInicial();
  late DateTime _data =
      widget.despesa?.dataHora ?? widget.receita?.dataHora ?? widget.agora();
  late CategoriaFinanceira? _categoria = _categoriaAnterior;
  late FormaPagamento? _forma = widget.despesa?.forma ?? widget.receita?.forma;
  late bool _correcao = widget.despesa?.motivoCorrecao != null;

  late final _valor = TextEditingController(
    text: _edicao
        ? formatarDecimal(
            widget.despesa?.valorCentavos ?? widget.receita!.valorCentavos,
            2,
          )
        : '',
  );
  late final _descricao = TextEditingController(
    text: widget.despesa?.descricao ?? widget.receita?.descricao,
  );
  late final _km = TextEditingController(
    text: widget.despesa?.km == null
        ? ''
        : formatarDecimal(widget.despesa!.km!, 0),
  );
  late final _lugar = TextEditingController(
    text: widget.despesa?.estabelecimento ?? widget.receita?.origem,
  );
  late final _observacao = TextEditingController(
    text: widget.despesa?.observacao ?? widget.receita?.observacao,
  );
  late final _motivo = TextEditingController(
    text: widget.despesa?.motivoCorrecao,
  );

  late final _categoriaTexto = TextEditingController(
    text: _rotuloCategoria(_categoriaAnterior),
  );
  late final _categoriaFoco = FocusNode()
    ..addListener(_restaurarTextoCategoria);
  List<CategoriaPersonalizada> _personalizadas = const [];
  int? _ultimoKm;
  bool _salvando = false;
  bool _alterado = false;
  String? _erro;

  Veiculo? _veiculoInicial() {
    final id = widget.despesa?.veiculoId ?? widget.receita?.veiculoId;
    if (id != null) {
      return widget.veiculos.where((v) => v.id == id).firstOrNull;
    }
    return veiculoPadrao(widget.veiculos, idAtivo: widget.idVeiculoAtivo);
  }

  @override
  void initState() {
    super.initState();
    _carregarApoio();
  }

  @override
  void dispose() {
    for (final c in [
      _valor,
      _descricao,
      _km,
      _lugar,
      _observacao,
      _motivo,
      _categoriaTexto,
    ]) {
      c.dispose();
    }
    _categoriaFoco.dispose();
    super.dispose();
  }

  Future<void> _carregarApoio() async {
    try {
      final categorias = await widget.repositorio.listarCategorias();
      if (mounted) setState(() => _personalizadas = categorias);
    } catch (_) {
      // Sem as personalizadas, só as iniciais ficam disponíveis.
    }
    await _carregarUltimoKm();
  }

  Future<void> _carregarUltimoKm() async {
    final v = _veiculo;
    if (!_ehDespesa || v == null) return;
    try {
      final km = await widget.repositorio.ultimoKm(v.id);
      if (mounted) setState(() => _ultimoKm = km);
    } catch (_) {
      // Só a dica do campo fica ausente.
    }
  }

  void _mudar(VoidCallback mudanca) => setState(() {
    mudanca();
    _alterado = true;
  });

  List<CategoriaFinanceira> get _opcoes => categoriasSelecionaveis(
    widget.tipo,
    _personalizadas,
    mantida: _categoriaAnterior,
  );

  void _escolherCategoria(String? chave) {
    // Enter sem opção realçada chega como nulo: mantém a escolha anterior.
    if (chave == null) return;
    _mudar(
      () => _categoria = _opcoes.where((c) => c.chave == chave).firstOrNull,
    );
  }

  /// Ao sair do campo, o texto volta a mostrar a categoria realmente
  /// escolhida (nunca fica um texto digitado sem correspondência).
  void _restaurarTextoCategoria() {
    if (_categoriaFoco.hasFocus) return;
    final rotulo = _rotuloCategoria(_categoria);
    if (_categoriaTexto.text != rotulo) _categoriaTexto.text = rotulo;
  }

  /// Só é acionada pelo botão próprio: nunca por setas/Enter na lista.
  Future<void> _novaCategoriaDialogo() async {
    final criada = await mostrarNovaCategoria(
      context,
      repositorio: widget.repositorio,
      tipo: widget.tipo,
      existentes: _personalizadas,
    );
    if (!mounted) return;
    if (criada != null) {
      _mudar(() {
        _personalizadas = [..._personalizadas, criada];
        _categoria = criada;
      });
    }
    // Cancelar a criação volta ao que estava escolhido.
    _categoriaTexto.text = _rotuloCategoria(_categoria);
  }

  String _rotuloCategoria(CategoriaFinanceira? c) => c == null
      ? ''
      : c.arquivada
      ? '${c.rotulo} (arquivada)'
      : c.rotulo;

  /// Lista pesquisável (sem diferença de caixa nem de acento). "Nova
  /// categoria" é um botão fora da lista, sempre visível, para que setas e
  /// Enter nunca a acionem por engano; categorias arquivadas só aparecem para
  /// o lançamento que já as usa.
  Widget _campoCategoria() => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownMenu<String>(
          key: const Key('campo_categoria'),
          controller: _categoriaTexto,
          focusNode: _categoriaFoco,
          initialSelection: _categoria?.chave,
          expandedInsets: EdgeInsets.zero,
          menuHeight: 320,
          label: const Text('Categoria *'),
          hintText: 'Toque para buscar',
          enableFilter: true,
          requestFocusOnTap: true,
          filterCallback: (entradas, texto) {
            final alvo = normalizarNomeCategoria(texto);
            return [
              for (final e in entradas)
                if (alvo.isEmpty ||
                    normalizarNomeCategoria(e.label).contains(alvo))
                  e,
            ];
          },
          dropdownMenuEntries: [
            for (final c in _opcoes)
              DropdownMenuEntry(value: c.chave, label: _rotuloCategoria(c)),
          ],
          onSelected: _escolherCategoria,
        ),
        TextButton.icon(
          style: acaoTexto,
          key: const Key('nova_categoria'),
          onPressed: _novaCategoriaDialogo,
          icon: const Icon(Icons.add),
          label: const Text('Nova categoria'),
        ),
      ],
    ),
  );

  /// Fonte ampliada ou largura estreita: o formulário empilha o que não cabe
  /// lado a lado e encurta rótulos (sem perder o "*" dos obrigatórios).
  bool _ampliada(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(16) / 16 > 1.3;

  String _opc(BuildContext context, String rotulo) =>
      _ampliada(context) ? rotulo : '$rotulo (opcional)';

  Future<void> _escolherData() async {
    final data = await showDatePicker(
      context: context,
      initialDate: _data,
      firstDate: primeiraDataPermitida,
      lastDate: widget.agora(),
    );
    if (data == null) return;
    _mudar(
      () => _data = DateTime(
        data.year,
        data.month,
        data.day,
        _data.hour,
        _data.minute,
      ),
    );
  }

  Future<void> _escolherHora() async {
    final hora = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_data),
    );
    if (hora == null) return;
    _mudar(
      () => _data = DateTime(
        _data.year,
        _data.month,
        _data.day,
        hora.hour,
        hora.minute,
      ),
    );
  }

  Widget _campoToque(String rotulo, String texto, VoidCallback aoTocar) =>
      InkWell(
        borderRadius: BorderRadius.circular(Visual.raio),
        onTap: aoTocar,
        child: InputDecorator(
          decoration: InputDecoration(labelText: rotulo),
          child: Text(texto),
        ),
      );

  /// Data e hora lado a lado; empilhadas quando não há largura legível.
  Widget _dataHora() => LayoutBuilder(
    builder: (context, caixa) {
      final data = _campoToque('Data *', formatarData(_data), _escolherData);
      final hora = _campoToque('Hora *', formatarHora(_data), _escolherHora);
      if (_ampliada(context) || caixa.maxWidth < 300) {
        return Column(
          key: const Key('data_hora_empilhadas'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [data, const SizedBox(height: 12), hora],
        );
      }
      return Row(
        key: const Key('data_hora_lado_a_lado'),
        children: [
          Expanded(child: data),
          const SizedBox(width: 12),
          Expanded(child: hora),
        ],
      );
    },
  );

  Future<void> _confirmarDescarte() async {
    final descartar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Descartar alterações?'),
        content: const Text('Os dados preenchidos serão perdidos.'),
        actions: [
          TextButton(
            style: acaoTexto,
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Continuar editando'),
          ),
          TextButton(
            style: acaoTexto,
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Descartar'),
          ),
        ],
      ),
    );
    if (descartar == true && mounted) Navigator.pop(context);
  }

  Future<void> _salvar() async {
    final veiculo = _veiculo;
    final categoria = _categoria;
    final valor = lerDecimal(_valor.text, 2);
    final kmTexto = _km.text.trim();
    final km = kmTexto.isEmpty ? null : lerInteiro(kmTexto);
    final falta = veiculo == null
        ? 'Escolha o veículo.'
        : categoria == null
        ? 'Escolha a categoria.'
        : valor == null
        ? 'Informe o valor.'
        : _ehDespesa && kmTexto.isNotEmpty && km == null
        ? 'Odômetro inválido.'
        : _correcao && km != null && _motivo.text.trim().isEmpty
        ? 'Informe o motivo da correção.'
        : null;
    if (falta != null) {
      setState(() => _erro = falta);
      return;
    }
    final String? invalido;
    final Future<String> Function() gravar;
    if (_ehDespesa) {
      final dados = DadosDespesa(
        dataHora: _data,
        categoria: categoria!,
        valorCentavos: valor!,
        descricao: _descricao.text,
        km: km,
        forma: _forma,
        estabelecimento: _lugar.text,
        observacao: _observacao.text,
        motivoCorrecao: _correcao && km != null ? _motivo.text : null,
      ).normalizada();
      invalido = validarDespesa(
        dados,
        anterior: _categoriaAnterior,
        agora: widget.agora(),
      );
      gravar = () => widget.repositorio.salvarDespesa(
        veiculo!.id,
        dados,
        id: widget.despesa?.id,
      );
    } else {
      final dados = DadosReceita(
        dataHora: _data,
        categoria: categoria!,
        valorCentavos: valor!,
        descricao: _descricao.text,
        forma: _forma,
        origem: _lugar.text,
        observacao: _observacao.text,
      ).normalizada();
      invalido = validarReceita(
        dados,
        anterior: _categoriaAnterior,
        agora: widget.agora(),
      );
      gravar = () => widget.repositorio.salvarReceita(
        veiculo!.id,
        dados,
        id: widget.receita?.id,
      );
    }
    if (invalido != null) {
      setState(() => _erro = invalido);
      return;
    }
    setState(() {
      _salvando = true;
      _erro = null;
    });
    OdometroRecusado? conflito;
    try {
      await gravar();
      if (mounted) Navigator.pop(context, true);
      return;
    } on OdometroRecusado catch (e) {
      _erro = mensagemOdometro(e);
      conflito = e;
    } on RegistroInvalido catch (e) {
      _erro = e.mensagem;
    } catch (_) {
      _erro = 'Não foi possível salvar.';
    }
    if (mounted) setState(() => _salvando = false);
    if (conflito != null && mounted) await _resolverConflito(conflito);
  }

  /// O formulário continua preenchido; nada muda sem a escolha da pessoa.
  Future<void> _resolverConflito(OdometroRecusado conflito) async {
    final acao = await mostrarConflitoOdometro(context, conflito);
    if (!mounted) return;
    if (acao == AcaoConflito.corrigir) {
      setState(() => _correcao = true);
    } else if (acao == AcaoConflito.ajustarDataInicial) {
      try {
        await widget.repositorio.ajustarDataLeituraInicial(
          _veiculo!.id,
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

  Widget _campoVeiculo() {
    final ativos = widget.veiculos.where((v) => v.ativo).toList();
    if (_edicao || ativos.length <= 1) {
      return Cartao(
        key: const Key('campo_veiculo'),
        filhos: [
          Semantics(
            label: 'Veículo',
            child: Text(
              _veiculo?.apelido ?? 'Veículo',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        key: const Key('campo_veiculo'),
        initialValue: _veiculo?.id,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Veículo *'),
        items: [
          for (final v in ativos)
            DropdownMenuItem(value: v.id, child: Text(v.apelido ?? 'Veículo')),
        ],
        onChanged: (id) {
          _mudar(() => _veiculo = ativos.where((v) => v.id == id).firstOrNull);
          _carregarUltimoKm();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final nome = _ehDespesa ? 'despesa' : 'receita';
    final exigeDescricao = _categoria?.exigeDescricao ?? false;
    return PopScope(
      canPop: !_alterado,
      onPopInvokedWithResult: (saiu, _) {
        if (!saiu && !_salvando) _confirmarDescarte();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_edicao ? 'Editar $nome' : 'Registrar $nome'),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(Visual.margem),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_ampliada(context))
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Text(
                    'Campos sem * são opcionais.',
                    key: Key('nota_opcionais'),
                    style: TextStyle(color: Visual.secundario, fontSize: 12),
                  ),
                ),
              _campoVeiculo(),
              _campoCategoria(),
              const SizedBox(height: 12),
              CampoTexto(
                key: const Key('campo_descricao'),
                controller: _descricao,
                rotulo: exigeDescricao ? 'Descrição *' : 'Descrição',
                maxLength: descricaoMaxima,
                aoMudar: (_) => _mudar(() {}),
              ),
              const SizedBox(height: 12),
              _dataHora(),
              const SizedBox(height: 12),
              CampoNumero(
                key: const Key('campo_valor'),
                controller: _valor,
                rotulo: 'Valor *',
                casas: 2,
                mascara: true,
                prefixo: 'R\$ ',
                aoMudar: (_) => _mudar(() {}),
              ),
              if (_ehDespesa) ...[
                const SizedBox(height: 12),
                CampoNumero(
                  key: const Key('campo_km'),
                  controller: _km,
                  rotulo: _opc(context, 'Odômetro'),
                  sufixo: 'km',
                  aoMudar: (_) => _mudar(() {}),
                  // Ampliada: a dica sai do campo (que a trunca em uma linha).
                  ajuda: _ultimoKm == null || _ampliada(context)
                      ? null
                      : 'Última leitura: ${formatarOdometro(_ultimoKm)}',
                ),
                if (_ultimoKm != null && _ampliada(context))
                  Padding(
                    padding: const EdgeInsets.only(top: 4, left: 4),
                    child: Text(
                      'Última leitura: ${formatarOdometro(_ultimoKm)}',
                      key: const Key('ultima_leitura'),
                      style: const TextStyle(
                        color: Visual.secundario,
                        fontSize: 12,
                      ),
                    ),
                  ),
              ],
              const SizedBox(height: 12),
              DropdownButtonFormField<FormaPagamento?>(
                key: const Key('campo_forma'),
                initialValue: _forma,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: _opc(
                    context,
                    _ehDespesa ? 'Forma de pagamento' : 'Forma de recebimento',
                  ),
                ),
                items: [
                  const DropdownMenuItem(
                    value: null,
                    child: Text('Não informada'),
                  ),
                  for (final f in FormaPagamento.values)
                    DropdownMenuItem(value: f, child: Text(f.rotulo)),
                ],
                onChanged: (f) => _mudar(() => _forma = f),
              ),
              const SizedBox(height: 12),
              CampoTexto(
                key: const Key('campo_lugar'),
                controller: _lugar,
                rotulo: _opc(
                  context,
                  _ehDespesa ? 'Estabelecimento' : 'Origem, quem pagou',
                ),
                maxLength: textoCurtoMaximo,
                aoMudar: (_) => _mudar(() {}),
              ),
              const SizedBox(height: 12),
              CampoTexto(
                key: const Key('campo_observacao'),
                controller: _observacao,
                rotulo: _opc(context, 'Observações'),
                maxLinhas: 3,
                maxLength: observacaoMaxima,
                aoMudar: (_) => _mudar(() {}),
              ),
              if (_ehDespesa && _correcao) ...[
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
              if (_ehDespesa)
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Text(
                    'Serviços mecânicos e revisões: use Registrar manutenção.',
                    key: Key('dica_manutencao'),
                    style: TextStyle(color: Visual.secundario, fontSize: 12.5),
                  ),
                ),
              if (_erro != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      _erro!,
                      key: const Key('erro_formulario'),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('salvar_lancamento'),
                onPressed: _salvando ? null : _salvar,
                child: Text('Salvar $nome'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
