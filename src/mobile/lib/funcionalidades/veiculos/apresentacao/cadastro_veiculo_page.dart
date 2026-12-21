import 'package:flutter/material.dart';

import '../dominio/veiculo.dart';
import '../dominio/veiculo_repositorio.dart';
import '../dominio/veiculo_regras.dart';

class CadastroVeiculoPage extends StatefulWidget {
  const CadastroVeiculoPage({
    required this.repositorio,
    this.veiculo,
    super.key,
  });
  final VeiculoRepositorio repositorio;
  final Veiculo? veiculo;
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
    text: widget.veiculo?.odometroInicialKm?.toString() ?? '',
  );
  late final _placa = TextEditingController(
    text: widget.veiculo?.placaNormalizada ?? '',
  );
  late final _controles = [_apelido, _marca, _modelo, _ano, _odometro, _placa];
  late final _iniciais = _controles.map(_normalizar).toList();
  bool _salvando = false;
  String? _erro;
  bool get _alterado => _controles.asMap().entries.any(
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
  String? _odometroValidator(String? v) =>
      VeiculoRegras.odometroEdicao(v ?? '', widget.veiculo?.odometroInicialKm);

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
    if (!_formKey.currentState!.validate()) return;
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
        odometroInicialKm: int.parse(_odometro.text.trim()),
        placaNormalizada: _placa.text,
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
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            TextFormField(
              controller: _apelido,
              decoration: const InputDecoration(labelText: 'Apelido *'),
              validator: (v) => _obrigatorio(v, 'o apelido'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _marca,
              decoration: const InputDecoration(labelText: 'Marca *'),
              validator: (v) => _obrigatorio(v, 'a marca'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _modelo,
              decoration: const InputDecoration(labelText: 'Modelo *'),
              validator: (v) => _obrigatorio(v, 'o modelo'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _ano,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Ano *'),
              validator: (v) => VeiculoRegras.ano(v ?? ''),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _placa,
              decoration: const InputDecoration(labelText: 'Placa'),
              validator: (v) => VeiculoRegras.placa(v ?? ''),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _odometro,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Odômetro inicial (km) *',
              ),
              validator: _odometroValidator,
            ),
            if (_erro != null)
              Text(
                _erro!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _salvando || (widget.editando && !_alterado)
                  ? null
                  : _salvar,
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
          ],
        ),
      ),
    ),
  );
}
