import 'package:flutter/material.dart';

import '../../../nucleo/visual/tema.dart';
import '../../veiculos/apresentacao/formatadores_veiculo.dart';
import '../dados/backup_local.dart';
import '../dados/seletor_arquivos.dart';

class BackupPage extends StatefulWidget {
  const BackupPage({
    super.key,
    required this.backup,
    this.seletor = const SeletorArquivosSistema(),
  });

  final BackupLocal backup;
  final SeletorArquivos seletor;

  @override
  State<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends State<BackupPage> {
  bool _ocupado = false;
  bool _confirmando = false;
  String? _mensagem;

  Future<void> _executar(String falha, Future<String?> Function() acao) async {
    setState(() {
      _ocupado = true;
      _mensagem = null;
    });
    String? mensagem;
    try {
      mensagem = await acao();
    } on BackupInvalido catch (e) {
      mensagem = e.mensagem;
    } on RestauracaoBloqueada catch (e) {
      mensagem = _bloqueio(e.recusados.length);
    } catch (_) {
      // Sem caminho, SQL ou conteúdo do arquivo na tela ou nos logs.
      mensagem = falha;
    }
    if (!mounted) return;
    setState(() {
      _ocupado = false;
      _mensagem = mensagem;
    });
  }

  Future<String?> _salvar() async {
    final arquivo = await widget.backup.exportar();
    final data = DateTime.now().toIso8601String().substring(0, 10);
    final salvo = await widget.seletor.salvar(
      'meusveiculos-backup-$data.json',
      arquivo.bytes,
    );
    return salvo ? 'Backup salvo com ${_veiculos(arquivo.total)}.' : null;
  }

  Future<String?> _restaurar() async {
    final bytes = await widget.seletor.abrir();
    if (bytes == null) return null;
    final conteudo = widget.backup.ler(bytes);
    final previa = await widget.backup.prever(conteudo);
    if (!mounted) return null;
    // Nada está em andamento enquanto a pessoa decide: sem indicador animado.
    setState(() => _confirmando = true);
    if (previa.bloqueada) {
      await showDialog<void>(
        context: context,
        builder: (_) => _RestauracaoBloqueadaDialog(previa: previa),
      );
      if (!mounted) return null;
      setState(() => _confirmando = false);
      return _bloqueio(previa.recusados.length);
    }
    final substituir = await showDialog<bool>(
      context: context,
      builder: (_) => _ConfirmacaoRestauracao(previa: previa),
    );
    if (!mounted) return null;
    setState(() => _confirmando = false);
    if (substituir == null) return null;
    if (substituir) {
      // Substituir muda as regras conferidas: mostra os motivos antes de gravar.
      final previaSubstituir = await widget.backup.prever(
        conteudo,
        substituir: true,
      );
      if (previaSubstituir.bloqueada) {
        if (!mounted) return null;
        await showDialog<void>(
          context: context,
          builder: (_) => _RestauracaoBloqueadaDialog(previa: previaSubstituir),
        );
        return _bloqueio(previaSubstituir.recusados.length);
      }
    }
    final feito = await widget.backup.restaurar(
      conteudo,
      substituir: substituir,
    );
    return [
      'Restauração concluída.',
      'Adicionados: ${feito.adicionados}.',
      if (feito.substituidos > 0) 'Substituídos: ${feito.substituidos}.',
      if (feito.mantidos > 0) 'Mantidos: ${feito.mantidos}.',
      if (feito.registrosNovos > 0)
        'Lançamentos acrescentados: ${feito.registrosNovos}.',
    ].join(' ');
  }

  static String _bloqueio(int recusados) =>
      'Restauração bloqueada: $recusados '
      '${recusados == 1 ? 'registro incompatível' : 'registros incompatíveis'}. '
      'Nada foi alterado.';

  static String _veiculos(int total) =>
      '$total ${total == 1 ? 'veículo' : 'veículos'}';

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Backup')),
    body: ListView(
      padding: const EdgeInsets.all(Visual.margem),
      children: [
        const Text(
          'Guarde uma cópia da sua garagem em um arquivo, fora do aplicativo. '
          'Sem ela, desinstalar o app ou trocar de aparelho apaga os dados.',
        ),
        const SizedBox(height: Visual.espaco),
        const Text(
          'O arquivo não é protegido por senha e contém as placas. '
          'O backup inclui somente os veículos visíveis nesta garagem.',
          style: TextStyle(color: Visual.secundario),
        ),
        const SizedBox(height: Visual.margem),
        FilledButton.icon(
          onPressed: _ocupado
              ? null
              : () => _executar('Não foi possível salvar o backup.', _salvar),
          icon: const Icon(Icons.save_alt),
          label: const Text('Salvar backup'),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _ocupado
              ? null
              : () => _executar(
                  'Não foi possível restaurar. Nada foi alterado.',
                  _restaurar,
                ),
          icon: const Icon(Icons.restore),
          label: const Text('Restaurar de um arquivo'),
        ),
        const SizedBox(height: Visual.margem),
        if (_ocupado && !_confirmando)
          const Center(child: CircularProgressIndicator()),
        if (_mensagem != null)
          Semantics(liveRegion: true, child: Text(_mensagem!)),
      ],
    ),
  );
}

/// Devolve nulo ao cancelar; caso contrário, se deve substituir os existentes.
class _ConfirmacaoRestauracao extends StatefulWidget {
  const _ConfirmacaoRestauracao({required this.previa});
  final ResumoRestauracao previa;

  @override
  State<_ConfirmacaoRestauracao> createState() =>
      _ConfirmacaoRestauracaoState();
}

class _ConfirmacaoRestauracaoState extends State<_ConfirmacaoRestauracao> {
  bool _substituir = false;

  @override
  Widget build(BuildContext context) {
    final previa = widget.previa;
    return AlertDialog(
      title: const Text('Restaurar backup?'),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Novos neste aparelho: ${previa.adicionados}'),
            Text('Já existentes: ${previa.mantidos}'),
            if (previa.registrosNovos > 0)
              Text('Lançamentos novos: ${previa.registrosNovos}'),
            const SizedBox(height: 12),
            const Text('Nenhum veículo será apagado.'),
            if (previa.mantidos > 0)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _substituir,
                onChanged: (v) => setState(() => _substituir = v ?? false),
                title: const Text(
                  'Substituir os existentes pelos dados do arquivo',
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
          style: FilledButton.styleFrom(minimumSize: const Size(120, 48)),
          onPressed: () => Navigator.pop(context, _substituir),
          child: const Text('Restaurar'),
        ),
      ],
    );
  }
}

/// Restauração impedida: lista cada registro recusado e o motivo. Não há
/// restauração parcial; o arquivo e o banco atual ficam como estavam.
class _RestauracaoBloqueadaDialog extends StatelessWidget {
  const _RestauracaoBloqueadaDialog({required this.previa});
  final ResumoRestauracao previa;

  static String _quando(DateTime? d) =>
      d == null ? 'sem data' : '${formatarData(d)} ${formatarHora(d)}';

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Restauração bloqueada'),
    content: SizedBox(
      width: double.maxFinite,
      child: ListView(
        shrinkWrap: true,
        children: [
          Text('Registros válidos: ${previa.validos}'),
          Text('Registros recusados: ${previa.recusados.length}'),
          const SizedBox(height: 8),
          const Text(
            'Nada foi restaurado e seus dados atuais não foram alterados. '
            'Corrija o arquivo de origem para restaurar.',
          ),
          const Divider(),
          for (final r in previa.recusados)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${r.veiculo} · ${r.origem}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    '${_quando(r.dataHora)}'
                    '${r.km == null ? '' : ' · ${formatarOdometro(r.km)}'}',
                  ),
                  Text(r.motivo),
                ],
              ),
            ),
        ],
      ),
    ),
    actions: [
      FilledButton(
        style: FilledButton.styleFrom(minimumSize: const Size(120, 48)),
        onPressed: () => Navigator.pop(context),
        child: const Text('Fechar'),
      ),
    ],
  );
}
