import 'package:flutter/material.dart';

import '../../../nucleo/visual/tema.dart';
import '../dados/registros_locais.dart';
import '../dominio/calculo_abastecimento.dart';
import '../dominio/registros.dart';
import '../dominio/veiculo.dart';
import '../dominio/veiculo_repositorio.dart';
import 'abastecimento_page.dart';
import 'componentes_veiculo.dart';
import 'formatadores_veiculo.dart';
import 'odometro_page.dart' show mensagemDesfazerRecusado;

/// Resumo de um lançamento, usado no histórico e nos detalhes.
String descreverAbastecimento(Abastecimento a) => [
  formatarDia(a.dataHora),
  formatarOdometro(a.km),
  '${formatarDecimal(a.quantidadeMilesimos, 3)} ${a.combustivel.unidade}',
  '${formatarReais3(a.precoMilesimos)}/${a.combustivel.unidade}',
  a.tanqueCheio ? 'cheio' : 'parcial',
].join(' · ');

String formatarReais3(int milesimos) => 'R\$ ${formatarDecimal(milesimos, 3)}';

/// Abastecimentos por data, com edição e exclusão reversível (ABA-02).
class HistoricoPage extends StatefulWidget {
  const HistoricoPage({
    required this.repositorio,
    required this.registros,
    required this.veiculo,
    super.key,
  });

  final VeiculoRepositorio repositorio;
  final RegistrosLocais registros;
  final Veiculo veiculo;

  @override
  State<HistoricoPage> createState() => _HistoricoPageState();
}

class _HistoricoPageState extends State<HistoricoPage> {
  List<Abastecimento>? _itens;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    try {
      final itens = await widget.registros.listarAbastecimentos(
        widget.veiculo.id,
      );
      if (mounted) {
        setState(() {
          _itens = itens;
          _erro = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _erro = 'Não foi possível carregar os abastecimentos.');
      }
    }
  }

  Future<void> _abrir([Abastecimento? item]) async {
    // Os combustíveis podem ter mudado desde a abertura desta tela.
    final veiculo = (await widget.repositorio.listarAtivos())
        .where((v) => v.id == widget.veiculo.id)
        .firstOrNull;
    if (!mounted) return;
    await abrirAbastecimento(
      context,
      repositorio: widget.repositorio,
      registros: widget.registros,
      veiculo: veiculo ?? widget.veiculo,
      abastecimento: item,
    );
    await _carregar();
  }

  Future<void> _excluir(Abastecimento item) async {
    final mensagens = ScaffoldMessenger.of(context);
    try {
      await widget.registros.excluirAbastecimento(item.id);
      await _carregar();
      mensagens.showSnackBar(
        SnackBar(
          content: const Text('Abastecimento excluído'),
          duration: const Duration(seconds: 8),
          persist: false,
          action: SnackBarAction(
            label: 'Desfazer',
            textColor: Visual.azulClaro,
            onPressed: () async {
              try {
                await widget.registros.desfazerExclusao(item.id);
              } on OdometroRecusado catch (e) {
                mensagens.showSnackBar(
                  SnackBar(content: Text(mensagemDesfazerRecusado(e))),
                );
                return;
              } catch (_) {
                mensagens.showSnackBar(
                  const SnackBar(content: Text('Não foi possível desfazer.')),
                );
                return;
              }
              if (mounted) await _carregar();
            },
          ),
        ),
      );
    } catch (_) {
      mensagens.showSnackBar(
        const SnackBar(content: Text('Não foi possível excluir.')),
      );
    }
  }

  Future<void> _opcoes(Abastecimento item) async {
    final editar = await showModalBottomSheet<bool>(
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
    if (editar == null || !mounted) return;
    await (editar ? _abrir(item) : _excluir(item));
  }

  List<Widget> _lista(List<Abastecimento> itens) {
    final meses = <String, List<Abastecimento>>{};
    for (final item in itens) {
      meses.putIfAbsent(formatarMes(item.dataHora), () => []).add(item);
    }
    return [
      for (final MapEntry(key: mes, value: doMes) in meses.entries) ...[
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  mes,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                formatarReais(
                  doMes.fold(0, (soma, a) => soma + a.totalCentavos),
                ),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
        for (final item in doMes)
          Cartao(
            aoTocar: () => _opcoes(item),
            filhos: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.combustivel.rotulo,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text(
                    formatarReais(item.totalCentavos),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              Text(
                [descreverAbastecimento(item), ?item.posto].join('\n'),
                style: const TextStyle(color: Visual.secundario, fontSize: 13),
              ),
            ],
          ),
      ],
      const Text(
        'Toque em um lançamento para editar ou excluir.',
        style: TextStyle(color: Visual.secundario),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final itens = _itens;
    return Scaffold(
      appBar: AppBar(title: const Text('Abastecimentos')),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
          child: FilledButton.icon(
            onPressed: _abrir,
            icon: const Icon(Icons.add),
            label: const Text('Abastecer'),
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
                  const Text('Nenhum abastecimento registrado.')
                else
                  ..._lista(itens),
              ],
            ),
    );
  }
}
