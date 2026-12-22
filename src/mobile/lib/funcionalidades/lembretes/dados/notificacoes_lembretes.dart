import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../../nucleo/formatacao/numeros.dart';
import '../dominio/lembretes.dart';
import 'lembretes_locais.dart';

/// Porta abstrata para agendamento e exibição de notificações locais.
/// Permite testes determinísticos sem plugin nativo (RNF-08).
abstract interface class AgendadorNotificacoes {
  Future<void> inicializar();

  Future<bool> solicitarPermissao();

  Future<void> agendar({
    required int id,
    required String titulo,
    required String corpo,
    required DateTime quando,
    String? payload,
  });

  Future<void> exibirAgora({
    required int id,
    required String titulo,
    required String corpo,
    String? payload,
  });

  Future<void> cancelar(int id);

  Future<void> cancelarTodas();
}

/// Gera ID positivo determinístico de 31 bits para o Android, separando os
/// avisos de antecedência (`:proximo`) e de vencimento (`:vencido`).
int idNotificacaoLembrete(String lembreteId, {required bool vencido}) {
  final chave = '$lembreteId:${vencido ? 'vencido' : 'proximo'}';
  var hash = 0x811c9dc5;
  for (final code in chave.codeUnits) {
    hash ^= code;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  final positivo = hash & 0x7fffffff;
  return positivo == 0 ? 1 : positivo;
}

/// Adaptador Android usando `flutter_local_notifications` com agendamento
/// inexato (`AndroidScheduleMode.inexactAllowWhileIdle`, sem
/// `SCHEDULE_EXACT_ALARM`).
class AgendadorNotificacoesAndroid implements AgendadorNotificacoes {
  AgendadorNotificacoesAndroid([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const _canalId = 'lembretes_veiculos';
  static const _canalNome = 'Lembretes e vencimentos';
  static const _canalDescricao =
      'Avisos locais de lembretes e vencimentos dos seus veículos';

  final FlutterLocalNotificationsPlugin _plugin;
  bool _inicializado = false;
  static bool _tzInicializado = false;

  bool get _suportado => !kIsWeb && Platform.isAndroid;

  NotificationDetails get _detalhes => const NotificationDetails(
    android: AndroidNotificationDetails(
      _canalId,
      _canalNome,
      channelDescription: _canalDescricao,
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    ),
  );

  void _garantirTimezone() {
    if (_tzInicializado) return;
    tzdata.initializeTimeZones();
    final offsetAtual = DateTime.now().timeZoneOffset;
    tz.Location? escolhida;
    if (offsetAtual == const Duration(hours: -3)) {
      escolhida = tz.getLocation('America/Sao_Paulo');
    } else {
      for (final loc in tz.timeZoneDatabase.locations.values) {
        if (loc.currentTimeZone.offset == offsetAtual.inMilliseconds) {
          escolhida = loc;
          break;
        }
      }
      escolhida ??= tz.getLocation('America/Sao_Paulo');
    }
    tz.setLocalLocation(escolhida);
    _tzInicializado = true;
  }

  @override
  Future<void> inicializar() async {
    if (!_suportado || _inicializado) return;
    _garantirTimezone();
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    await _plugin.initialize(settings);
    _inicializado = true;
  }

  @override
  Future<bool> solicitarPermissao() async {
    if (!_suportado) return false;
    await inicializar();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    return (await android?.requestNotificationsPermission()) ?? true;
  }

  @override
  Future<void> agendar({
    required int id,
    required String titulo,
    required String corpo,
    required DateTime quando,
    String? payload,
  }) async {
    if (!_suportado) return;
    await inicializar();
    final tzQuando = tz.TZDateTime(
      tz.local,
      quando.year,
      quando.month,
      quando.day,
      quando.hour,
      quando.minute,
      quando.second,
    );
    await _plugin.zonedSchedule(
      id,
      titulo,
      corpo,
      tzQuando,
      _detalhes,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: payload,
    );
  }

  @override
  Future<void> exibirAgora({
    required int id,
    required String titulo,
    required String corpo,
    String? payload,
  }) async {
    if (!_suportado) return;
    await inicializar();
    await _plugin.show(
      id,
      titulo,
      corpo,
      _detalhes,
      payload: payload,
    );
  }

  @override
  Future<void> cancelar(int id) async {
    if (!_suportado) return;
    await inicializar();
    await _plugin.cancel(id);
  }

  @override
  Future<void> cancelarTodas() async {
    if (!_suportado) return;
    await inicializar();
    await _plugin.cancelAll();
  }
}

/// Coordenador de notificações locais de lembretes (L3).
/// Todas as chamadas ao agendador são tolerantes a permissão negada ou falhas
/// de plataforma para nunca interromper persistência ou navegação.
class ServicoNotificacoesLembretes {
  ServicoNotificacoesLembretes(
    this._lembretes,
    this._agendador, {
    DateTime Function()? agora,
  }) : _agora = agora ?? DateTime.now;

  final LembretesLocais _lembretes;
  final AgendadorNotificacoes _agendador;
  final DateTime Function() _agora;

  Future<bool> inicializar({bool solicitarPermissao = false}) async {
    try {
      await _agendador.inicializar();
      if (solicitarPermissao) {
        return await _agendador.solicitarPermissao();
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> cancelarParaLembrete(String lembreteId) async {
    try {
      await _agendador.cancelar(
        idNotificacaoLembrete(lembreteId, vencido: false),
      );
      await _agendador.cancelar(
        idNotificacaoLembrete(lembreteId, vencido: true),
      );
    } catch (_) {
      // Tolerante a falhas de plataforma.
    }
  }

  /// Reagenda as notificações por data (antecedência e vencimento) de um
  /// lembrete no horário editável (`horaNotificacaoMinutos`).
  Future<void> agendarParaLembrete(
    Lembrete lembrete, {
    String? nomeVeiculo,
  }) async {
    await cancelarParaLembrete(lembrete.id);
    if (lembrete.concluido || lembrete.dataAlvo == null) return;
    final agora = _agora();
    final alvo = lembrete.dataAlvo!;
    final hora = lembrete.horaNotificacaoMinutos ~/ 60;
    final minuto = lembrete.horaNotificacaoMinutos % 60;
    final prefixo = nomeVeiculo != null && nomeVeiculo.trim().isNotEmpty
        ? '${nomeVeiculo.trim()}: '
        : '';

    final quandoVencimento = DateTime(
      alvo.year,
      alvo.month,
      alvo.day,
      hora,
      minuto,
    );
    if (quandoVencimento.isAfter(agora)) {
      try {
        await _agendador.agendar(
          id: idNotificacaoLembrete(lembrete.id, vencido: true),
          titulo: '$prefixo${lembrete.titulo}',
          corpo: 'Lembrete vence hoje.',
          quando: quandoVencimento,
          payload: lembrete.id,
        );
      } catch (_) {}
    }

    final antecedencia = lembrete.antecedenciaDias;
    if (antecedencia != null) {
      final dataAntecedencia = DateTime(
        alvo.year,
        alvo.month,
        alvo.day - antecedencia,
        hora,
        minuto,
      );
      if (dataAntecedencia.isAfter(agora)) {
        try {
          final diasTexto = antecedencia == 1
              ? '1 dia'
              : '$antecedencia dias';
          await _agendador.agendar(
            id: idNotificacaoLembrete(lembrete.id, vencido: false),
            titulo: '$prefixo${lembrete.titulo}',
            corpo: 'Vence em $diasTexto.',
            quando: dataAntecedencia,
            payload: lembrete.id,
          );
        } catch (_) {}
      }
    }
  }

  /// Reavalia os lembretes por odômetro de um veículo após atualização de
  /// leituras (avulsa, abastecimento, manutenção ou desfazer), disparando
  /// notificação imediata sem duplicidade.
  Future<void> reavaliarPorOdometro(
    String veiculoId, {
    String? nomeVeiculo,
  }) async {
    try {
      final leituras = await _lembretes.registros.listarLeituras(veiculoId);
      final odometroAtual = leituras.firstOrNull?.km;
      if (odometroAtual == null) return;
      final ativos = await _lembretes.listarAtivos(veiculoId);
      if (ativos.isEmpty) return;

      final agora = _agora();
      final prefixo = nomeVeiculo != null && nomeVeiculo.trim().isNotEmpty
          ? '${nomeVeiculo.trim()}: '
          : '';

      for (final lembrete in ativos) {
        final alvoKm = lembrete.odometroAlvoKm;
        if (alvoKm == null) continue;
        final kmRestantes = alvoKm - odometroAtual;

        if (kmRestantes <= 0) {
          if (lembrete.notificadoVencidoEm == null) {
            final corpo = kmRestantes == 0
                ? 'Odômetro atingiu ${formatarDecimal(alvoKm, 0)} km.'
                : 'Ultrapassou ${formatarDecimal(alvoKm, 0)} km '
                      '(atual: ${formatarDecimal(odometroAtual, 0)} km).';
            await _agendador.exibirAgora(
              id: idNotificacaoLembrete(lembrete.id, vencido: true),
              titulo: '$prefixo${lembrete.titulo}',
              corpo: corpo,
              payload: lembrete.id,
            );
            await _lembretes.marcarNotificado(lembrete.id, vencidoEm: agora);
          }
        } else if (lembrete.antecedenciaKm != null &&
            kmRestantes <= lembrete.antecedenciaKm! &&
            lembrete.notificadoProximoEm == null &&
            lembrete.notificadoVencidoEm == null) {
          await _agendador.exibirAgora(
            id: idNotificacaoLembrete(lembrete.id, vencido: false),
            titulo: '$prefixo${lembrete.titulo}',
            corpo:
                'Faltam ${formatarDecimal(kmRestantes, 0)} km '
                '(meta: ${formatarDecimal(alvoKm, 0)} km).',
            payload: lembrete.id,
          );
          await _lembretes.marcarNotificado(lembrete.id, proximoEm: agora);
        }
      }
    } catch (_) {
      // Tolerante a falhas de plataforma ou permissão negada.
    }
  }

  /// Reconcilia todos os lembretes ativos do escopo (inicialização do app e
  /// pós-restauração de backup).
  Future<void> reconciliarTodas() async {
    try {
      await _agendador.cancelarTodas();
      final veiculos = await _lembretes.registros.veiculos.listarAtivos();
      final nomes = {
        for (final v in veiculos)
          v.id: (v.apelido ?? v.modelo ?? v.placaNormalizada ?? '').trim(),
      };
      final ativos = await _lembretes.listarTodosAtivos();
      final veiculosComKm = <String>{};
      for (final l in ativos) {
        await agendarParaLembrete(l, nomeVeiculo: nomes[l.veiculoId]);
        if (l.odometroAlvoKm != null) veiculosComKm.add(l.veiculoId);
      }
      for (final veiculoId in veiculosComKm) {
        await reavaliarPorOdometro(veiculoId, nomeVeiculo: nomes[veiculoId]);
      }
    } catch (_) {
      // Tolerante a falhas de plataforma.
    }
  }
}
