import 'dart:async';

import 'package:flutter/material.dart';

import 'funcionalidades/backup/apresentacao/backup_page.dart';
import 'funcionalidades/backup/dados/backup_local.dart';
import 'funcionalidades/lembretes/apresentacao/escopo_notificacoes.dart';
import 'funcionalidades/lembretes/dados/lembretes_locais.dart';
import 'funcionalidades/lembretes/dados/notificacoes_lembretes.dart';
import 'funcionalidades/identidade/apresentacao/tela_alterar_senha.dart';
import 'funcionalidades/identidade/apresentacao/tela_perfil.dart';
import 'funcionalidades/veiculos/apresentacao/estado_garagem.dart';
import 'funcionalidades/inicio/apresentacao/inicio_shell.dart';
import 'funcionalidades/veiculos/dados/registros_locais.dart';
import 'funcionalidades/veiculos/dados/veiculo_repositorio_local.dart';
import 'nucleo/armazenamento/banco_local.dart';
import 'nucleo/identidade/conta_servico.dart';
import 'nucleo/identidade/identidade.dart';
import 'nucleo/identidade/perfil_servico.dart';
import 'nucleo/identidade/servico_sessao.dart';

/// Garagem de uma única identidade validada. Deve ser recriada (por chave)
/// sempre que a identidade mudar.
class AreaAutenticada extends StatefulWidget {
  const AreaAutenticada({
    super.key,
    required this.identidade,
    required this.banco,
    required this.sessao,
    required this.conta,
    required this.perfil,
    required this.aoAlterarSenhaConcluida,
    this.agendadorNotificacoes,
    this.fusoHorario,
    this.coordenadorNotificacoes,
    this.gatilhoReconciliacao,
  });

  final Identidade identidade;
  final BancoLocal banco;
  final ServicoSessao sessao;
  final ContaServico conta;
  final PerfilServico perfil;
  final Future<void> Function() aoAlterarSenhaConcluida;
  final AgendadorNotificacoes? agendadorNotificacoes;
  final ProvedorFusoHorario? fusoHorario;
  final CoordenadorSessaoNotificacoes? coordenadorNotificacoes;
  final Listenable? gatilhoReconciliacao;

  @override
  State<AreaAutenticada> createState() => _AreaAutenticadaState();
}

class _AreaAutenticadaState extends State<AreaAutenticada> {
  late final VeiculoRepositorioLocal _repositorio = VeiculoRepositorioLocal(
    widget.banco,
    issuer: widget.identidade.issuer,
    subject: widget.identidade.subject,
  );
  late final ControladorGaragem _controlador = ControladorGaragem(_repositorio);
  late final RegistrosLocais _registros = RegistrosLocais(
    _repositorio,
    aoMudarOdometro: (veiculoId) =>
        _notificacoes.reavaliarPorOdometro(veiculoId),
  );
  late final ServicoNotificacoesLembretes _notificacoes =
      ServicoNotificacoesLembretes(
        LembretesLocais(_registros),
        widget.agendadorNotificacoes ?? AgendadorNotificacoesAndroid(),
        fusoHorario: widget.fusoHorario,
        coordenador: widget.coordenadorNotificacoes,
      );
  int _legados = 0;

  void _aoDispararReconciliacao() {
    if (!mounted) return;
    unawaited(_notificacoes.reconciliarTodas());
  }

  @override
  void initState() {
    super.initState();
    _notificacoes.coordenador.ativarEscopo(_notificacoes.escopoConta);
    widget.gatilhoReconciliacao?.addListener(_aoDispararReconciliacao);
    unawaited(_verificarLegados());
    unawaited(_notificacoes.reconciliarTodas());
  }

  @override
  void dispose() {
    widget.gatilhoReconciliacao?.removeListener(_aoDispararReconciliacao);
    _controlador.dispose();
    super.dispose();
  }

  Future<void> _verificarLegados() async {
    try {
      final total = await _repositorio.contarLegados();
      if (!mounted || total == 0) return;
      final adiado = await widget.sessao.vinculoAdiado(widget.identidade);
      if (!mounted) return;
      setState(() => _legados = total);
      if (!adiado) await _confirmarVinculo();
    } catch (_) {
      // Os dados legados permanecem intactos e sem proprietário.
    }
  }

  Future<void> _confirmarVinculo() async {
    final confirmado = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Vincular dados deste aparelho?'),
        content: Text(
          'Há $_legados ${_legados == 1 ? 'veículo salvo' : 'veículos salvos'} '
          'sem conta. A vinculação torna esses dados visíveis somente nesta '
          'conta.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Decidir depois'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Vincular'),
          ),
        ],
      ),
    );
    // Nulo significa que a sessão mudou e o diálogo foi descartado.
    if (!mounted || confirmado == null) return;
    try {
      if (!confirmado) {
        await widget.sessao.adiarVinculo(widget.identidade);
        return;
      }
      await _repositorio.vincularLegados(confirmado: true);
      unawaited(_notificacoes.reconciliarTodas());
      if (!mounted) return;
      setState(() => _legados = 0);
      await _controlador.carregar();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Não foi possível vincular agora. Os dados foram preservados.',
          ),
        ),
      );
    }
  }

  void _abrirPerfil() {
    Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (context) => TelaPerfil(
          servico: widget.perfil,
          aoSair: () async {
            try {
              await _notificacoes.encerrarSessao(proximoEscopo: null);
            } catch (_) {
              // Falha na limpeza de notificações nunca mantém a sessão autenticada.
            }
            await widget.sessao.sair();
          },
          aoAlterarSenha: () => Navigator.push<void>(
            context,
            MaterialPageRoute(
              builder: (_) => TelaAlterarSenha(
                servico: widget.conta,
                obterToken: widget.sessao.obterAccessTokenValido,
                aoConcluir: widget.aoAlterarSenhaConcluida,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _abrirBackup() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => BackupPage(
          backup: BackupLocal(
            _repositorio,
            aoRestaurar: _notificacoes.reconstruirAposRestauracao,
          ),
        ),
      ),
    );
    if (mounted) await _controlador.carregar();
  }

  @override
  Widget build(BuildContext context) => EscopoNotificacoesLembretes(
    servico: _notificacoes,
    child: InicioShell(
      controlador: _controlador,
      repositorio: _repositorio,
      registros: _registros,
      aoAbrirPerfil: _abrirPerfil,
      aoAbrirBackup: _abrirBackup,
      avisos: [
        if (widget.sessao.estado == EstadoSessao.offline)
          const ListTile(
            leading: Icon(Icons.cloud_off_outlined),
            title: Text('Sem conexão. Exibindo os dados deste aparelho.'),
          ),
        if (_legados > 0)
          ListTile(
            leading: const Icon(Icons.link),
            title: const Text('Há veículos sem conta neste aparelho.'),
            trailing: TextButton(
              onPressed: _confirmarVinculo,
              child: const Text('Revisar'),
            ),
          ),
      ],
    ),
  );
}
