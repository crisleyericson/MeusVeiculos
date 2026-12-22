import 'package:flutter/material.dart';

import '../../../nucleo/formatacao/numeros.dart';
import '../../../nucleo/visual/tema.dart';
import '../../veiculos/apresentacao/campo_numero.dart';
import '../../veiculos/apresentacao/formatadores_veiculo.dart';
import '../../veiculos/dominio/calculo_abastecimento.dart';
import '../dominio/lembretes.dart';

class ResultadoDialogoConclusao {
  const ResultadoDialogoConclusao({
    required this.dados,
    this.registrarManutencao = false,
  });

  final DadosConclusaoLembrete dados;
  final bool registrarManutencao;
}

/// Solicita data e odômetro reais da conclusão de um lembrete (L2) e oferece
/// o atalho opcional para registrar a manutenção correspondente (L4).
Future<ResultadoDialogoConclusao?> mostrarDialogoConclusaoLembrete(
  BuildContext context, {
  required Lembrete lembrete,
  int? odometroAtualKm,
}) => showDialog<ResultadoDialogoConclusao>(
  context: context,
  builder: (_) => _ConclusaoLembreteDialog(
    lembrete: lembrete,
    odometroAtualKm: odometroAtualKm,
  ),
);

class _ConclusaoLembreteDialog extends StatefulWidget {
  const _ConclusaoLembreteDialog({
    required this.lembrete,
    this.odometroAtualKm,
  });

  final Lembrete lembrete;
  final int? odometroAtualKm;

  @override
  State<_ConclusaoLembreteDialog> createState() =>
      _ConclusaoLembreteDialogState();
}

class _ConclusaoLembreteDialogState extends State<_ConclusaoLembreteDialog> {
  late DateTime _dataConclusao = DateTime.now();
  final _odometro = TextEditingController();
  bool _registrarManutencao = false;
  String? _erro;

  bool get _exigeKm => widget.lembrete.recorrenciaKm != null;

  @override
  void initState() {
    super.initState();
    if (widget.odometroAtualKm != null) {
      _odometro.text = formatarDecimal(widget.odometroAtualKm!, 0);
    }
  }

  @override
  void dispose() {
    _odometro.dispose();
    super.dispose();
  }

  Future<void> _escolherData() async {
    final hoje = DateTime.now();
    final escolhida = await showDatePicker(
      context: context,
      initialDate: _dataConclusao,
      firstDate: DateTime(2000),
      lastDate: DateTime(hoje.year + 1),
    );
    if (escolhida != null && mounted) {
      setState(
        () => _dataConclusao = DateTime(
          escolhida.year,
          escolhida.month,
          escolhida.day,
        ),
      );
    }
  }

  void _confirmar() {
    final km = _odometro.text.trim().isEmpty
        ? null
        : lerInteiro(_odometro.text);
    if (_exigeKm && (km == null || km < 0)) {
      setState(
        () => _erro =
            'Informe o odômetro real para calcular o próximo vencimento.',
      );
      return;
    }
    if (km != null && km < 0) {
      setState(() => _erro = 'Informe um odômetro válido.');
      return;
    }
    Navigator.pop(
      context,
      ResultadoDialogoConclusao(
        dados: DadosConclusaoLembrete(
          dataConclusao: _dataConclusao,
          odometroConclusaoKm: km,
        ),
        registrarManutencao: _registrarManutencao,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lembrete = widget.lembrete;
    return AlertDialog(
      title: const Text('Concluir lembrete'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              lembrete.titulo,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            if (lembrete.recorrente) ...[
              const SizedBox(height: 6),
              const Text(
                'Este lembrete é recorrente: o próximo vencimento será calculado a partir da data e do odômetro reais informados abaixo.',
                style: TextStyle(color: Visual.secundario, fontSize: 13),
              ),
            ],
            if (_erro != null) ...[
              const SizedBox(height: 10),
              Text(_erro!, style: const TextStyle(color: Visual.erro)),
            ],
            const SizedBox(height: 14),
            InkWell(
              borderRadius: BorderRadius.circular(Visual.raio),
              onTap: _escolherData,
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Data da conclusão',
                ),
                child: Text(formatarData(_dataConclusao)),
              ),
            ),
            const SizedBox(height: 12),
            CampoNumero(
              key: const Key('campo_odometro_conclusao'),
              controller: _odometro,
              rotulo: _exigeKm
                  ? 'Odômetro na conclusão (obrigatório)'
                  : 'Odômetro na conclusão (opcional)',
              sufixo: 'km',
            ),
            const SizedBox(height: 8),
            CheckboxListTile(
              key: const Key('checkbox_registrar_manutencao_conclusao'),
              contentPadding: EdgeInsets.zero,
              value: _registrarManutencao,
              onChanged: (v) =>
                  setState(() => _registrarManutencao = v ?? false),
              title: const Text('Registrar manutenção após concluir'),
              subtitle: const Text(
                'Abre o formulário pré-preenchido com os dados conhecidos.',
                style: TextStyle(color: Visual.secundario, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          key: const Key('botao_confirmar_conclusao_lembrete'),
          onPressed: _confirmar,
          child: const Text('Concluir'),
        ),
      ],
    );
  }
}
