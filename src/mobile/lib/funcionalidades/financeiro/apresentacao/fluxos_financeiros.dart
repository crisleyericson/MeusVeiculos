import 'package:flutter/material.dart';

import '../../../nucleo/visual/tema.dart';
import '../../veiculos/apresentacao/abastecimento_page.dart';
import '../../veiculos/apresentacao/manutencao_page.dart';
import '../../veiculos/apresentacao/odometro_page.dart'
    show mensagemDesfazerRecusado;
import '../../veiculos/dados/manutencoes_locais.dart';
import '../../veiculos/dados/registros_locais.dart';
import '../../veiculos/dominio/manutencoes.dart';
import '../../veiculos/dominio/registros.dart';
import '../../veiculos/dominio/veiculo.dart';
import '../../veiculos/dominio/veiculo_repositorio.dart';
import '../dominio/categorias.dart';
import '../dominio/extrato.dart';
import '../dominio/lancamentos.dart';
import '../dominio/repositorio.dart';
import 'categorias_ui.dart';
import 'extrato_page.dart';
import 'formulario_financeiro_page.dart';

/// Fluxos de navegação do módulo financeiro contra o repositório real
/// (`FinanceiroLocais`): formulários, exclusão com desfazer, histórico e
/// gerenciamento de categorias.

/// Abre o formulário de despesa ou receita. Devolve verdadeiro se gravou.
Future<bool> abrirFormularioFinanceiro(
  BuildContext context, {
  required FinanceiroRepositorio financeiro,
  required TipoLancamento tipo,
  required List<Veiculo> veiculos,
  String? idVeiculoAtivo,
  Despesa? despesa,
  Receita? receita,
}) async =>
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => FormularioFinanceiroPage(
          repositorio: financeiro,
          tipo: tipo,
          veiculos: veiculos,
          idVeiculoAtivo: idVeiculoAtivo,
          despesa: despesa,
          receita: receita,
        ),
      ),
    ) ??
    false;

Future<void> abrirGerenciarCategorias(
  BuildContext context, {
  required FinanceiroRepositorio financeiro,
  TipoLancamento tipo = TipoLancamento.despesa,
}) => Navigator.push<void>(
  context,
  MaterialPageRoute(
    builder: (_) =>
        GerenciarCategoriasPage(repositorio: financeiro, tipoInicial: tipo),
  ),
);

/// Editar (`true`) ou excluir (`false`); nulo se dispensado.
Future<bool?> opcoesLancamento(BuildContext context) =>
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

/// Exclusão reversível com "Desfazer" enquanto a confirmação estiver visível.
/// [aoMudar] recarrega a tela de origem depois de excluir e de desfazer.
Future<void> _excluirComDesfazer(
  BuildContext context, {
  required String mensagem,
  required Future<void> Function() excluir,
  required Future<void> Function() desfazer,
  required Future<void> Function() aoMudar,
}) async {
  final mensagens = ScaffoldMessenger.of(context);
  try {
    await excluir();
  } catch (_) {
    mensagens.showSnackBar(
      const SnackBar(content: Text('Não foi possível excluir.')),
    );
    return;
  }
  // A gravação já aconteceu: falha ao recarregar não vira erro de exclusão.
  try {
    await aoMudar();
  } catch (_) {}
  mensagens.clearSnackBars();
  mensagens.showSnackBar(
    SnackBar(
      content: Text(mensagem),
      duration: const Duration(seconds: 8),
      persist: false,
      action: SnackBarAction(
        label: 'Desfazer',
        textColor: Visual.azulClaro,
        onPressed: () async {
          try {
            await desfazer();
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

Future<void> excluirDespesaComDesfazer(
  BuildContext context, {
  required FinanceiroRepositorio financeiro,
  required Despesa despesa,
  required Future<void> Function() aoMudar,
}) => _excluirComDesfazer(
  context,
  mensagem: 'Despesa excluída',
  excluir: () => financeiro.excluirDespesa(despesa.id),
  desfazer: () => financeiro.desfazerExclusaoDespesa(despesa.id),
  aoMudar: aoMudar,
);

Future<void> excluirReceitaComDesfazer(
  BuildContext context, {
  required FinanceiroRepositorio financeiro,
  required Receita receita,
  required Future<void> Function() aoMudar,
}) => _excluirComDesfazer(
  context,
  mensagem: 'Receita excluída',
  excluir: () => financeiro.excluirReceita(receita.id),
  desfazer: () => financeiro.desfazerExclusaoReceita(receita.id),
  aoMudar: aoMudar,
);

/// Todos os lançamentos financeiros dos [veiculos], para o histórico.
Future<List<ItemExtrato>> carregarExtratoFinanceiro({
  required RegistrosLocais registros,
  required FinanceiroRepositorio financeiro,
  required Iterable<Veiculo> veiculos,
}) async {
  final manutencoes = ManutencoesLocais(registros);
  final abastecimentos = <Abastecimento>[];
  final listaManutencoes = <Manutencao>[];
  final despesas = <Despesa>[];
  final receitas = <Receita>[];
  for (final v in veiculos) {
    abastecimentos.addAll(await registros.listarAbastecimentos(v.id));
    listaManutencoes.addAll(await manutencoes.listar(v.id));
    despesas.addAll(await financeiro.listarDespesas(v.id));
    receitas.addAll(await financeiro.listarReceitas(v.id));
  }
  return montarExtrato(
    abastecimentos: abastecimentos,
    manutencoes: listaManutencoes,
    despesas: despesas,
    receitas: receitas,
  );
}

/// Histórico financeiro unificado; cada item abre o formulário do seu tipo.
Future<void> abrirHistoricoFinanceiro(
  BuildContext context, {
  required VeiculoRepositorio repositorio,
  required RegistrosLocais registros,
  required FinanceiroRepositorio financeiro,
  required List<Veiculo> veiculos,
  String? idVeiculoAtivo,
}) {
  final recarregar = _Recarga();
  Veiculo? veiculoDe(String id) =>
      veiculos.where((v) => v.id == id).firstOrNull;

  Future<void> abrir(BuildContext ctx, ItemExtrato item) async {
    final v = veiculoDe(item.veiculoId);
    if (v == null) return;
    switch (item) {
      case ItemAbastecimento(:final abastecimento):
        await abrirAbastecimento(
          ctx,
          repositorio: repositorio,
          registros: registros,
          veiculo: v,
          abastecimento: abastecimento,
        );
      case ItemManutencao(:final manutencao):
        await abrirManutencao(
          ctx,
          registros: registros,
          veiculo: v,
          manutencao: manutencao,
        );
      case ItemDespesa(:final despesa):
        final editar = await opcoesLancamento(ctx);
        if (editar == null || !ctx.mounted) return;
        if (editar) {
          await abrirFormularioFinanceiro(
            ctx,
            financeiro: financeiro,
            tipo: TipoLancamento.despesa,
            veiculos: veiculos,
            idVeiculoAtivo: v.id,
            despesa: despesa,
          );
        } else {
          await excluirDespesaComDesfazer(
            ctx,
            financeiro: financeiro,
            despesa: despesa,
            aoMudar: () async => recarregar.notificar(),
          );
        }
      case ItemReceita(:final receita):
        final editar = await opcoesLancamento(ctx);
        if (editar == null || !ctx.mounted) return;
        if (editar) {
          await abrirFormularioFinanceiro(
            ctx,
            financeiro: financeiro,
            tipo: TipoLancamento.receita,
            veiculos: veiculos,
            idVeiculoAtivo: v.id,
            receita: receita,
          );
        } else {
          await excluirReceitaComDesfazer(
            ctx,
            financeiro: financeiro,
            receita: receita,
            aoMudar: () async => recarregar.notificar(),
          );
        }
    }
  }

  return Navigator.push<void>(
    context,
    MaterialPageRoute(
      builder: (ctx) => ExtratoFinanceiroPage(
        carregar: () => carregarExtratoFinanceiro(
          registros: registros,
          financeiro: financeiro,
          veiculos: veiculos,
        ),
        veiculos: veiculos,
        idVeiculoInicial: idVeiculoAtivo,
        aoAbrir: (item) => abrir(ctx, item),
        recarregarQuando: recarregar,
        aoGerenciarCategorias: () =>
            abrirGerenciarCategorias(ctx, financeiro: financeiro),
      ),
    ),
  );
}

class _Recarga extends ChangeNotifier {
  void notificar() => notifyListeners();
}
