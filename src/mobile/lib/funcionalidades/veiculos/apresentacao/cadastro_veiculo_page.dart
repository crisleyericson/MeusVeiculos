import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter/material.dart';

import '../../../nucleo/formatacao/capitalizacao.dart';

import '../../../nucleo/visual/tema.dart';
import '../dominio/calculo_abastecimento.dart';
import '../dominio/registros.dart';
import '../dominio/veiculo.dart';
import '../dominio/veiculo_repositorio.dart';
import '../dominio/veiculo_regras.dart';
import 'campo_numero.dart';
import 'componentes_veiculo.dart';
import 'mascara_placa.dart';
import 'seletor_marcas.dart';

class CadastroVeiculoPage extends StatefulWidget {
  const CadastroVeiculoPage({
    required this.repositorio,
    this.veiculo,
    this.exigirCombustiveis = false,
    super.key,
  });
  final VeiculoRepositorio repositorio;
  final Veiculo? veiculo;

  /// Pede tipo e combustíveis de um veículo anterior (primeiro abastecimento).
  final bool exigirCombustiveis;
  bool get editando => veiculo != null;
  @override
  State<CadastroVeiculoPage> createState() => _CadastroVeiculoPageState();
}

class _CadastroVeiculoPageState extends State<CadastroVeiculoPage> {
  final _formKey = GlobalKey<FormState>();
  late final _apelido = TextEditingController(
    text: widget.veiculo?.apelido ?? '',
  );
  late final _marca = TextEditingController(text: widget.veiculo?.marca ?? '');
  late final _modelo = TextEditingController(
    text: widget.veiculo?.modelo ?? '',
  );
  late final _ano = TextEditingController(
    text: widget.veiculo?.ano?.toString() ?? '',
  );
  late final _odometro = TextEditingController(
    text: widget.veiculo?.odometroInicialKm == null
        ? ''
        : formatarDecimal(widget.veiculo!.odometroInicialKm!, 0),
  );
  late final _placa = TextEditingController(
    text: MascaraPlaca.exibir(widget.veiculo?.placaNormalizada ?? ''),
  );
  late final _tanque = TextEditingController(
    text: _litros(widget.veiculo?.capacidadeTanqueMl),
  );
  late final _cilindro = TextEditingController(
    text: _litros(widget.veiculo?.capacidadeGnvMilesimosM3),
  );
  late final _controles = [
    _apelido,
    _marca,
    _modelo,
    _ano,
    _odometro,
    _placa,
    _tanque,
    _cilindro,
  ];
  late TipoVeiculo? _tipo = widget.veiculo?.tipo;
  late final _combustiveis = {...?widget.veiculo?.combustiveis};
  late DateTime _dataInicial =
      widget.veiculo?.dataLeituraInicial ?? DateTime.now();
  bool _dataMudou = false;
  String? _erroTipo;
  String? _erroCombustiveis;

  /// Obrigatórios no cadastro novo; em veículo anterior, nada é presumido.
  bool get _exigeTipo =>
      !widget.editando ||
      widget.exigirCombustiveis ||
      widget.veiculo!.tipo != null;
  bool get _odometroFixo => widget.veiculo?.odometroInicialKm != null;

  static String _litros(int? milesimos) => milesimos == null
      ? ''
      : formatarDecimal(milesimos, 3).replaceFirst(RegExp(r',?0+$'), '');
  late final _iniciais = _controles.map(_normalizar).toList();
  bool _salvando = false;
  String? _erro;
  bool get _alterado =>
      _dataMudou ||
      _tipo != widget.veiculo?.tipo ||
      !setEquals(_combustiveis, widget.veiculo?.combustiveis ?? const {}) ||
      _controles.asMap().entries.any(
        (e) => _normalizar(e.value) != _iniciais[e.key],
      );

  String _normalizar(TextEditingController controller) {
    final valor = controller.text.trim();
    return controller == _placa
        ? (VeiculoRegras.normalizarPlaca(valor) ?? '')
        : valor;
  }

  @override
  void initState() {
    super.initState();
    for (final controller in _controles) {
      controller.addListener(_formularioAlterado);
    }
  }

  void _formularioAlterado() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    for (final c in _controles) {
      c.removeListener(_formularioAlterado);
      c.dispose();
    }
    super.dispose();
  }

  String? _obrigatorio(String? v, String campo) =>
      VeiculoRegras.textoObrigatorio(v ?? '', campo);
  String? _capacidade(String? v) {
    if ((v ?? '').trim().isEmpty) return null;
    final valor = lerDecimal(v!, 3);
    return valor == null || valor == 0
        ? 'Informe uma capacidade válida.'
        : null;
  }

  Future<void> _escolherMarca() async {
    final nome = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => SeletorMarcasPage(tipo: _tipo, atual: _marca.text),
      ),
    );
    if (nome != null) _marca.text = nome;
  }

  Future<bool> _voltar() async {
    if (!_alterado) return true;
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Descartar alterações?'),
            content: const Text('Os dados preenchidos serão perdidos.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Continuar editando'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Descartar'),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _salvar() async {
    if (!_alterado && widget.editando) return;
    final camposValidos = _formKey.currentState!.validate();
    setState(() {
      _erroTipo = _exigeTipo && _tipo == null ? 'Escolha o tipo.' : null;
      _erroCombustiveis = _exigeTipo && _combustiveis.isEmpty
          ? 'Escolha ao menos um combustível.'
          : null;
    });
    if (!camposValidos || _erroTipo != null || _erroCombustiveis != null) {
      return;
    }
    setState(() {
      _salvando = true;
      _erro = null;
    });
    try {
      final cadastro = CadastroVeiculo(
        apelido: _apelido.text,
        marca: _marca.text,
        modelo: _modelo.text,
        ano: int.parse(_ano.text.trim()),
        odometroInicialKm: lerInteiro(_odometro.text)!,
        dataLeituraInicial: _dataMudou ? _dataInicial : null,
        placaNormalizada: _placa.text,
        tipo: _tipo,
        combustiveis: {..._combustiveis},
        capacidadeTanqueMl: lerDecimal(_tanque.text, 3),
        capacidadeGnvMilesimosM3: _combustiveis.contains(Combustivel.gnv)
            ? lerDecimal(_cilindro.text, 3)
            : null,
      );
      if (widget.veiculo == null) {
        await widget.repositorio.cadastrar(cadastro);
      } else {
        await widget.repositorio.atualizar(widget.veiculo!.id, cadastro);
      }
      if (mounted) {
        Navigator.pop(context, widget.veiculo == null ? true : cadastro);
      }
    } on CadastroVeiculoInvalido catch (e) {
      setState(() => _erro = e.erros.values.first);
    } on PlacaDuplicada {
      setState(() => _erro = 'Já existe um veículo cadastrado com esta placa.');
    } catch (_) {
      setState(
        () => _erro = 'Não foi possível salvar o veículo. Tente novamente.',
      );
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_alterado && !_salvando,
    onPopInvokedWithResult: (didPop, _) async {
      if (!didPop && !_salvando) {
        final deveVoltar = await _voltar();
        if (!context.mounted || !deveVoltar) return;
        Navigator.pop(context);
      }
    },
    child: Scaffold(
      appBar: AppBar(
        title: Text(widget.editando ? 'Editar veículo' : 'Cadastrar veículo'),
      ),
      body: Form(
        key: _formKey,
        // Todos os campos permanecem montados para serem validados.
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: _campos(context),
          ),
        ),
      ),
    ),
  );

  Widget _erroDe(String texto) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Text(
      texto,
      style: TextStyle(color: Theme.of(context).colorScheme.error),
    ),
  );

  List<Widget> _campos(BuildContext context) => [
    Text(_exigeTipo ? 'Tipo *' : 'Tipo'),
    const SizedBox(height: 8),
    Wrap(
      spacing: 8,
      children: [
        for (final tipo in TipoVeiculo.values)
          ChoiceChip(
            label: Text(tipo.rotulo),
            selected: _tipo == tipo,
            // Trocar o tipo não apaga a marca escolhida.
            onSelected: (_) => setState(() => _tipo = tipo),
          ),
      ],
    ),
    if (_erroTipo != null) _erroDe(_erroTipo!),
    const SizedBox(height: 16),
    TextFormField(
      key: const Key('campo_apelido'),
      controller: _apelido,
      textCapitalization: TextCapitalization.sentences,
      inputFormatters: const [CapitalizarInicio()],
      decoration: const InputDecoration(labelText: 'Apelido *'),
      validator: (v) => _obrigatorio(v, 'o apelido'),
    ),
    const SizedBox(height: 16),
    TextFormField(
      key: const Key('campo_marca'),
      controller: _marca,
      readOnly: true,
      onTap: _escolherMarca,
      decoration: InputDecoration(
        labelText: 'Marca *',
        prefixIcon: _marca.text.isEmpty
            ? null
            : Padding(
                padding: const EdgeInsets.all(8),
                child: LogoMarca(_marca.text, tipo: _tipo, tamanho: 32),
              ),
        suffixIcon: const Icon(Icons.chevron_right),
      ),
      validator: (v) => _obrigatorio(v, 'a marca'),
    ),
    const SizedBox(height: 16),
    TextFormField(
      key: const Key('campo_modelo'),
      controller: _modelo,
      textCapitalization: TextCapitalization.sentences,
      inputFormatters: const [CapitalizarInicio()],
      decoration: const InputDecoration(labelText: 'Modelo *'),
      validator: (v) => _obrigatorio(v, 'o modelo'),
    ),
    const SizedBox(height: 16),
    TextFormField(
      key: const Key('campo_ano'),
      controller: _ano,
      keyboardType: TextInputType.number,
      decoration: const InputDecoration(labelText: 'Ano *'),
      validator: (v) => VeiculoRegras.ano(v ?? ''),
    ),
    const SizedBox(height: 16),
    TextFormField(
      key: const Key('campo_placa'),
      controller: _placa,
      inputFormatters: const [MascaraPlaca()],
      textCapitalization: TextCapitalization.characters,
      decoration: const InputDecoration(labelText: 'Placa (opcional)'),
      validator: (v) => VeiculoRegras.placa(v ?? ''),
    ),
    const SizedBox(height: 16),
    CampoNumero(
      key: const Key('campo_odometro'),
      controller: _odometro,
      readOnly: _odometroFixo,
      rotulo: 'Odômetro inicial *',
      sufixo: 'km',
      ajuda: _odometroFixo ? 'Somente leitura. Corrija em Odômetro.' : null,
      validator: (v) => VeiculoRegras.odometro(v ?? ''),
    ),
    const SizedBox(height: 16),
    const Text('Data da leitura inicial'),
    const SizedBox(height: 8),
    CampoDataHora(
      key: const Key('campo_data_leitura_inicial'),
      valor: _dataInicial,
      aoMudar: (v) => setState(() {
        _dataInicial = v;
        _dataMudou = true;
      }),
    ),
    const SizedBox(height: 16),
    Text(_exigeTipo ? 'Combustíveis compatíveis *' : 'Combustíveis'),
    const SizedBox(height: 8),
    Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        for (final combustivel in Combustivel.values)
          FilterChip(
            label: Text(combustivel.rotulo),
            selected: _combustiveis.contains(combustivel),
            onSelected: (marcado) => setState(
              () => marcado
                  ? _combustiveis.add(combustivel)
                  : _combustiveis.remove(combustivel),
            ),
          ),
      ],
    ),
    if (_erroCombustiveis != null) _erroDe(_erroCombustiveis!),
    const SizedBox(height: 16),
    CampoNumero(
      key: const Key('campo_tanque'),
      controller: _tanque,
      casas: 3,
      mascara: true,
      rotulo: 'Capacidade do tanque',
      sufixo: 'L',
      validator: _capacidade,
    ),
    if (_combustiveis.contains(Combustivel.gnv)) ...[
      const SizedBox(height: 16),
      CampoNumero(
        key: const Key('campo_cilindro'),
        controller: _cilindro,
        casas: 3,
        mascara: true,
        rotulo: 'Capacidade do cilindro GNV',
        sufixo: 'm³',
        validator: _capacidade,
      ),
    ],
    if (_erro != null) _erroDe(_erro!),
    const SizedBox(height: Visual.margem),
    FilledButton(
      onPressed: _salvando || (widget.editando && !_alterado) ? null : _salvar,
      child: Text(_salvando ? 'Salvando...' : 'Salvar veículo'),
    ),
    TextButton(
      onPressed: _salvando
          ? null
          : () async {
              if (await _voltar()) {
                if (!context.mounted) return;
                Navigator.pop(context);
              }
            },
      child: const Text('Cancelar'),
    ),
  ];
}
