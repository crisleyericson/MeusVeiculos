import 'package:flutter/material.dart';

import '../../../nucleo/visual/tema.dart';
import '../dados/registros_locais.dart';
import '../dominio/registros.dart';
import '../dominio/veiculo.dart';
import 'componentes_veiculo.dart';
import 'formatadores_veiculo.dart';

/// Mensagem de uma leitura recusada, com os limites aceitos.
String mensagemOdometro(OdometroRecusado e) => [
  if (e.minimo != null) 'A leitura anterior é ${formatarOdometro(e.minimo)}.',
  if (e.maximo != null) 'A leitura seguinte é ${formatarOdometro(e.maximo)}.',
  'Para registrar outro valor, marque a correção e informe o motivo.',
].join(' ');

/// Nova leitura e histórico do odômetro (GAR-05).
class OdometroPage extends StatefulWidget {
  const OdometroPage({
    required this.registros,
    required this.veiculo,
    super.key,
  });

  final RegistrosLocais registros;
  final Veiculo veiculo;

  @override
  State<OdometroPage> createState() => _OdometroPageState();
}

class _OdometroPageState extends State<OdometroPage> {
  final _km = TextEditingController();
  final _observacao = TextEditingController();
  final _motivo = TextEditingController();
  DateTime _data = DateTime.now();
  bool _correcao = false;
  bool _salvando = false;
  String? _erro;
  List<Leitura> _leituras = const [];

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  @override
  void dispose() {
    _km.dispose();
    _observacao.dispose();
    _motivo.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    try {
      final leituras = await widget.registros.listarLeituras(widget.veiculo.id);
      if (mounted) setState(() => _leituras = leituras);
    } catch (_) {
      if (mounted) {
        setState(() => _erro = 'Não foi possível carregar o histórico.');
      }
    }
  }

  Future<void> _salvar() async {
    final km = int.tryParse(_km.text.trim());
    final falta = km == null || km < 0
        ? 'Informe um odômetro válido.'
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
    try {
      await widget.registros.registrarLeitura(
        widget.veiculo.id,
        km: km!,
        dataHora: _data,
        motivoCorrecao: _correcao ? _motivo.text : null,
        observacao: _observacao.text,
      );
      _km.clear();
      _observacao.clear();
      _motivo.clear();
      _correcao = false;
      _data = DateTime.now();
      await _carregar();
    } on OdometroRecusado catch (e) {
      _erro = mensagemOdometro(e);
    } on RegistroInvalido catch (e) {
      _erro = e.mensagem;
    } catch (_) {
      _erro = 'Não foi possível salvar a leitura.';
    }
    if (mounted) setState(() => _salvando = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Odômetro')),
    body: ListView(
      padding: const EdgeInsets.all(Visual.margem),
      children: [
        TextField(
          key: const Key('campo_leitura'),
          controller: _km,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Nova leitura (km) *'),
        ),
        const SizedBox(height: 12),
        CampoDataHora(valor: _data, aoMudar: (v) => setState(() => _data = v)),
        const SizedBox(height: 12),
        TextField(
          controller: _observacao,
          decoration: const InputDecoration(labelText: 'Observação'),
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: _correcao,
          onChanged: (v) => setState(() => _correcao = v ?? false),
          title: const Text(
            'É uma correção (permite valor menor, exige motivo)',
          ),
        ),
        if (_correcao) ...[
          TextField(
            key: const Key('campo_motivo'),
            controller: _motivo,
            decoration: const InputDecoration(labelText: 'Motivo *'),
          ),
          const SizedBox(height: 12),
        ],
        if (_erro != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Semantics(
              liveRegion: true,
              child: Text(
                _erro!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          ),
        FilledButton(
          onPressed: _salvando ? null : _salvar,
          child: const Text('Salvar leitura'),
        ),
        const SizedBox(height: Visual.margem),
        const Text('Histórico', style: TextStyle(color: Visual.secundario)),
        const SizedBox(height: 8),
        for (final leitura in _leituras)
          Cartao(
            filhos: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      formatarOdometro(leitura.km),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text(formatarData(leitura.dataHora)),
                ],
              ),
              Text(
                [
                  if (leitura.motivoCorrecao != null)
                    'Correção · motivo: ${leitura.motivoCorrecao}'
                  else
                    leitura.origem.rotulo,
                  ?leitura.observacao,
                ].join('\n'),
                style: const TextStyle(color: Visual.secundario, fontSize: 13),
              ),
            ],
          ),
      ],
    ),
  );
}
