import 'dart:async';

import 'package:flutter/material.dart';

import 'funcionalidades/backup/apresentacao/backup_page.dart';
import 'funcionalidades/backup/dados/backup_local.dart';
import 'funcionalidades/lembretes/apresentacao/escopo_notificacoes.dart';
import 'funcionalidades/lembretes/dados/lembretes_locais.dart';
import 'funcionalidades/lembretes/dados/notificacoes_lembretes.dart';
import 'funcionalidades/veiculos/apresentacao/estado_garagem.dart';
import 'funcionalidades/inicio/apresentacao/inicio_shell.dart';
import 'funcionalidades/veiculos/dados/registros_locais.dart';
import 'funcionalidades/veiculos/dados/veiculo_repositorio_local.dart';
import 'nucleo/armazenamento/banco_local.dart';

/// Garagem deste aparelho: somente veículos sem proprietário. Funciona sem
/// conta e sem rede.
class AreaLocal extends StatefulWidget {
  const AreaLocal({
    super.key,
    required this.banco,
    this.aoAbrirConta,
    this.sessaoExpirada = false,
    this.agendadorNotificacoes,
    this.fusoHorario,
    this.coordenadorNotificacoes,
    this.gatilhoReconciliacao,
  });

  final BancoLocal banco;

  /// Nulo quando o ambiente não permite autenticação.
  final VoidCallback? aoAbrirConta;
  final bool sessaoExpirada;
  final AgendadorNotificacoes? agendadorNotificacoes;
  final ProvedorFusoHorario? fusoHorario;
  final CoordenadorSessaoNotificacoes? coordenadorNotificacoes;
  final Listenable? gatilhoReconciliacao;

  @override
  State<AreaLocal> createState() => _AreaLocalState();
}

class _AreaLocalState extends State<AreaLocal> {
  late final VeiculoRepositorioLocal _repositorio = VeiculoRepositorioLocal(
    widget.banco,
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

  void _aoDispararReconciliacao() {
    if (!mounted) return;
    unawaited(_notificacoes.reconciliarTodas());
  }

  @override
  void initState() {
    super.initState();
    _notificacoes.coordenador.ativarEscopo(_notificacoes.escopoConta);
    widget.gatilhoReconciliacao?.addListener(_aoDispararReconciliacao);
    unawaited(_notificacoes.reconciliarTodas());
  }

  @override
  void dispose() {
    widget.gatilhoReconciliacao?.removeListener(_aoDispararReconciliacao);
    _controlador.dispose();
    super.dispose();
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
      aoAbrirBackup: _abrirBackup,
      aoAbrirConta: widget.aoAbrirConta,
      avisos: [
        if (widget.sessaoExpirada)
          ListTile(
            leading: const Icon(Icons.lock_clock),
            title: const Text(
              'Sessão expirada. Entre novamente para ver os dados da conta.',
            ),
            trailing: TextButton(
              onPressed: () => Navigator.pushNamed(context, '/acesso'),
              child: const Text('Entrar'),
            ),
          ),
      ],
    ),
  );
}
