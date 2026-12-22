import 'package:flutter/material.dart';

import '../../../nucleo/formatacao/capitalizacao.dart';
import '../../../nucleo/formatacao/limites_data.dart';

import '../../../nucleo/visual/tema.dart';
import '../dados/registros_locais.dart';
import '../dominio/registros.dart';
import '../dominio/veiculo.dart';
import '../dominio/calculo_abastecimento.dart';
import 'campo_numero.dart';
import 'componentes_veiculo.dart';
import 'formatadores_veiculo.dart';

String _quando(DateTime d) => '${formatarData(d)} ${formatarHora(d)}';

String _descreverLeitura(Leitura l) =>
    '${formatarOdometro(l.km)} em ${_quando(l.dataHora)} (${l.origem.rotulo})';

/// Mensagem de uma leitura recusada, com as leituras que conflitam.
String mensagemOdometro(OdometroRecusado e) => [
  if (e.km != null && e.dataHora != null)
    'Você informou ${formatarOdometro(e.km)} em ${_quando(e.dataHora!)}.',
  if (e.anterior != null)
    'Leitura anterior: ${_descreverLeitura(e.anterior!)}.',
  if (e.maximo != null) 'Leitura seguinte: ${_descreverLeitura(e.posterior!)}.',
  'Para registrar outro valor, marque a correção e informe o motivo.',
].join(' ');

/// Desfazer exclusão recusada: o registro continua excluído e nada vira
/// correção de odômetro.
String mensagemDesfazerRecusado(OdometroRecusado e) => [
  'Não foi possível desfazer a exclusão: o registro continua excluído.',
  if (e.km != null && e.dataHora != null)
    'Odômetro ${formatarOdometro(e.km)} em ${_quando(e.dataHora!)}.',
  if (e.anterior != null)
    'Leitura anterior: ${_descreverLeitura(e.anterior!)}.',
  if (e.maximo != null) 'Leitura seguinte: ${_descreverLeitura(e.posterior!)}.',
].join(' ');

enum AcaoConflito { ajustarDataInicial, corrigir, revisar }

/// Diálogo de conflito de odômetro. Não altera nada: devolve a escolha, e o
/// formulário de quem chamou continua como estava.
Future<AcaoConflito?> mostrarConflitoOdometro(
  BuildContext context,
  OdometroRecusado e,
) {
  final sugestao = e.sugestaoDataInicial;
  final inicial = e.posterior?.origem == OrigemLeitura.inicial
      ? e.posterior
      : null;
  return showDialog<AcaoConflito>(
    context: context,
    builder: (contexto) => AlertDialog(
      title: const Text('Odômetro em conflito'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (e.km != null && e.dataHora != null)
              Text(
                'Informado: ${formatarOdometro(e.km)} em ${_quando(e.dataHora!)}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            const SizedBox(height: 12),
            if (e.anterior != null)
              Text('Leitura anterior\n${_descreverLeitura(e.anterior!)}'),
            if (e.posterior != null) ...[
              const SizedBox(height: 8),
              Text('Leitura seguinte\n${_descreverLeitura(e.posterior!)}'),
            ],
            const SizedBox(height: 12),
            Text(
              sugestao != null && inicial != null
                  ? 'O valor é coerente com a leitura inicial; só a data dela '
                        '(${formatarData(inicial.dataHora)}) vem depois do '
                        'lançamento. Você pode ajustar essa data sem alterar '
                        'os quilômetros.'
                  : 'Para registrar este valor, marque a correção e informe o '
                        'motivo, ou revise o odômetro e a data.',
            ),
          ],
        ),
      ),
      actions: [
        if (sugestao != null)
          FilledButton(
            key: const Key('ajustar_data_inicial'),
            onPressed: () =>
                Navigator.pop(contexto, AcaoConflito.ajustarDataInicial),
            child: Text(
              'Ajustar a data da leitura inicial para ${formatarData(sugestao)}',
            ),
          ),
        TextButton(
          key: const Key('registrar_correcao'),
          onPressed: () => Navigator.pop(contexto, AcaoConflito.corrigir),
          child: const Text('Registrar como correção'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(contexto, AcaoConflito.revisar),
          child: const Text('Revisar'),
        ),
      ],
    ),
  );
}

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
    final km = lerInteiro(_km.text);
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
    OdometroRecusado? conflito;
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
      conflito = e;
    } on RegistroInvalido catch (e) {
      _erro = e.mensagem;
    } catch (_) {
      _erro = 'Não foi possível salvar a leitura.';
    }
    if (mounted) setState(() => _salvando = false);
    if (conflito == null || !mounted) return;
    final acao = await mostrarConflitoOdometro(context, conflito);
    if (!mounted) return;
    if (acao == AcaoConflito.corrigir) {
      setState(() => _correcao = true);
    } else if (acao == AcaoConflito.ajustarDataInicial) {
      await _ajustarDataInicial(conflito.sugestaoDataInicial!);
      if (mounted) await _salvar();
    }
  }

  /// Altera só a data da leitura inicial; o formulário continua preenchido.
  Future<void> _ajustarDataInicial(DateTime data) async {
    try {
      await widget.registros.ajustarDataLeituraInicial(widget.veiculo.id, data);
      if (mounted) setState(() => _erro = null);
      await _carregar();
    } on OdometroRecusado catch (e) {
      if (mounted) setState(() => _erro = mensagemOdometro(e));
    } on RegistroInvalido catch (e) {
      if (mounted) setState(() => _erro = e.mensagem);
    }
  }

  Future<void> _editarDataInicial(Leitura leitura) async {
    final nova = await showDatePicker(
      context: context,
      initialDate: leitura.dataHora,
      firstDate: primeiraDataPermitida,
      lastDate: DateTime.now(),
    );
    if (nova == null) return;
    await _ajustarDataInicial(
      DateTime(
        nova.year,
        nova.month,
        nova.day,
        leitura.dataHora.hour,
        leitura.dataHora.minute,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Odômetro')),
    body: ListView(
      padding: const EdgeInsets.all(Visual.margem),
      children: [
        CampoNumero(
          key: const Key('campo_leitura'),
          controller: _km,
          rotulo: 'Nova leitura *',
          sufixo: 'km',
        ),
        const SizedBox(height: 12),
        CampoDataHora(valor: _data, aoMudar: (v) => setState(() => _data = v)),
        const SizedBox(height: 12),
        TextField(
          controller: _observacao,
          textCapitalization: TextCapitalization.sentences,
          inputFormatters: const [CapitalizarInicio()],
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
            textCapitalization: TextCapitalization.sentences,
            inputFormatters: const [CapitalizarInicio()],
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
                  Text(
                    '${formatarData(leitura.dataHora)} ${formatarHora(leitura.dataHora)}',
                  ),
                  if (leitura.origem == OrigemLeitura.inicial)
                    IconButton(
                      key: const Key('editar_data_inicial'),
                      tooltip: 'Editar a data da leitura inicial',
                      icon: const Icon(Icons.edit_calendar, size: 20),
                      onPressed: () => _editarDataInicial(leitura),
                    ),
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
