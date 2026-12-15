import 'package:flutter/material.dart';

import '../dominio/veiculo_repositorio.dart';
import '../dominio/veiculo_regras.dart';

class CadastroVeiculoPage extends StatefulWidget {
  const CadastroVeiculoPage({required this.repositorio, super.key});

  final VeiculoRepositorio repositorio;

  @override
  State<CadastroVeiculoPage> createState() => _CadastroVeiculoPageState();
}

class _CadastroVeiculoPageState extends State<CadastroVeiculoPage> {
  final _formKey = GlobalKey<FormState>();
  final _apelido = TextEditingController();
  final _marca = TextEditingController();
  final _modelo = TextEditingController();
  final _ano = TextEditingController();
  final _odometro = TextEditingController();
  final _placa = TextEditingController();
  bool _salvando = false;
  String? _erro;
  late final Map<TextEditingController, String> _iniciais = {
    _apelido: '', _marca: '', _modelo: '', _ano: '', _odometro: '', _placa: '',
  };

  @override
  void dispose() {
    for (final controller in [_apelido, _marca, _modelo, _ano, _placa, _odometro]) {
      controller.dispose();
    }
    super.dispose();
  }

  String? _texto(String? value, String campo) =>
      value == null || value.trim().isEmpty ? 'Informe $campo.' : null;

  Future<void> _cancelar() async {
    final alterado = _iniciais.entries.any((e) => e.key.text != e.value);
    if (!alterado || !mounted) {
      if (mounted) Navigator.pop(context);
      return;
    }
    final descartar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Descartar alterações?'),
        content: const Text('Os dados preenchidos serão perdidos.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Continuar editando')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Descartar')),
        ],
      ),
    );
    if (descartar == true && mounted) Navigator.pop(context);
  }

  Future<void> _salvar() async {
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
        ano: int.tryParse(_ano.text.trim()) ?? 0,
        odometroInicialKm: int.tryParse(_odometro.text.trim()) ?? -1,
        placaNormalizada: _placa.text,
      );
      await widget.repositorio.cadastrar(cadastro);
      if (mounted) Navigator.pop(context, true);
    } on CadastroVeiculoInvalido catch (e) {
      setState(() => _erro = e.erros.values.first);
    } on PlacaDuplicada {
      setState(() => _erro = 'Já existe um veículo cadastrado com esta placa.');
    } catch (_) {
      setState(() => _erro = 'Não foi possível salvar o veículo. Tente novamente.');
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Cadastrar veículo')),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              TextFormField(controller: _apelido, decoration: const InputDecoration(labelText: 'Apelido *'), validator: (v) => _texto(v, 'o apelido')),
              TextFormField(controller: _marca, decoration: const InputDecoration(labelText: 'Marca *'), validator: (v) => _texto(v, 'a marca')),
              TextFormField(controller: _modelo, decoration: const InputDecoration(labelText: 'Modelo *'), validator: (v) => _texto(v, 'o modelo')),
              TextFormField(controller: _ano, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Ano *'), validator: (v) => v == null || int.tryParse(v.trim()) == null || int.parse(v.trim()) < 1886 || int.parse(v.trim()) > DateTime.now().year + 1 ? 'Informe um ano válido.' : null),
              TextFormField(controller: _placa, decoration: const InputDecoration(labelText: 'Placa'), validator: (v) => VeiculoRegras.placa(v ?? '')),
              TextFormField(controller: _odometro, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Odômetro inicial (km) *'), validator: (v) => v == null || int.tryParse(v.trim()) == null || int.parse(v.trim()) < 0 ? 'Informe um odômetro válido.' : null),
              if (_erro != null) ...[const SizedBox(height: 16), Text(_erro!, style: TextStyle(color: Theme.of(context).colorScheme.error))],
              const SizedBox(height: 24),
              FilledButton(onPressed: _salvando ? null : _salvar, child: Text(_salvando ? 'Salvando...' : 'Salvar veículo')),
              TextButton(onPressed: _salvando ? null : _cancelar, child: const Text('Cancelar')),
            ],
          ),
        ),
      );
}
