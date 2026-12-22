import 'dart:async';
import 'dart:io' show Platform;

import 'package:drift/drift.dart' show BooleanExpressionOperators, Value;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../../nucleo/armazenamento/banco_local.dart';
import '../../../nucleo/formatacao/numeros.dart';
import '../dominio/lembretes.dart';
import '../dominio/lembretes_regras.dart';
import 'lembretes_locais.dart';

/// Critério que originou uma notificação de lembrete.
enum CriterioNotificacao { data, odometro }

/// Estágio de aviso de um lembrete (antecedência ou vencimento).
enum EstagioNotificacao { proximo, vencido }

/// Resultado da limpeza de notificações ao encerrar ou trocar de sessão.
enum ResultadoLimpezaNotificacoes {
  limpo,
  limpoPorFallback,
  falhaPendente,
}

/// Chave determinística de isolamento de conta na tabela local de notificações.
/// Garagem local (sem conta) usa `''`; contas autenticadas usam `issuer\u001fsubject`.
String escopoContaNotificacao(String? issuer, String? subject) {
  if (issuer == null || subject == null) return '';
  return '$issuer\u001f$subject';
}

/// Provedor do identificador IANA real do dispositivo (ex.: `America/Sao_Paulo`).
abstract interface class ProvedorFusoHorario {
  Future<String?> obterFusoIana();

  /// Registra um listener para mudanças de fuso horário ou relógio do sistema.
  void aoMudarFusoOuRelogio(void Function()? callback);
}

/// Implementação Android via `MethodChannel('meusveiculos/fuso_horario')`
/// usando `java.util.TimeZone.getDefault().id` e broadcasts `TIMEZONE_CHANGED`
/// e `TIME_SET` enquanto a Activity está ativa.
class ProvedorFusoHorarioAndroid implements ProvedorFusoHorario {
  ProvedorFusoHorarioAndroid([MethodChannel? canal])
    : _canal = canal ?? const MethodChannel('meusveiculos/fuso_horario');

  final MethodChannel _canal;
  bool get _suportado => !kIsWeb && Platform.isAndroid;

  @override
  Future<String?> obterFusoIana() async {
    if (!_suportado) return null;
    try {
      return await _canal.invokeMethod<String>('obterFusoIana');
    } catch (_) {
      return null;
    }
  }

  @override
  void aoMudarFusoOuRelogio(void Function()? callback) {
    if (!_suportado) return;
    if (callback == null) {
      _canal.setMethodCallHandler(null);
      return;
    }
    _canal.setMethodCallHandler((call) async {
      if (call.method == 'fusoOuRelogioAlterado') {
        callback();
      }
    });
  }
}

/// Resolve um `tz.Location` a partir do identificador IANA real do dispositivo,
/// recorrendo a normalizações conhecidas e, somente em último caso, ao offset
/// atual ou `America/Sao_Paulo`.
tz.Location resolverLocalizacaoFuso(
  String? fusoIana, {
  Duration? offsetAtual,
}) {
  _garantirBaseTimezones();
  final candidato = fusoIana?.trim();
  if (candidato != null && candidato.isNotEmpty) {
    final direta = _tentarLocation(candidato);
    if (direta != null) return direta;
    // Aliases comuns devolvidos por JVMs/Android.
    const aliases = {
      'UTC': 'Etc/UTC',
      'GMT': 'Etc/GMT',
      'Brazil/East': 'America/Sao_Paulo',
      'Brazil/West': 'America/Manaus',
      'Brazil/Acre': 'America/Rio_Branco',
      'Brazil/DeNoronha': 'America/Noronha',
      'US/Eastern': 'America/New_York',
      'US/Central': 'America/Chicago',
      'US/Mountain': 'America/Denver',
      'US/Pacific': 'America/Los_Angeles',
    };
    final mapeado = aliases[candidato];
    if (mapeado != null) {
      final loc = _tentarLocation(mapeado);
      if (loc != null) return loc;
    }
  }
  final offset = offsetAtual ?? DateTime.now().timeZoneOffset;
  if (offset == const Duration(hours: -3)) {
    return tz.getLocation('America/Sao_Paulo');
  }
  for (final loc in tz.timeZoneDatabase.locations.values) {
    if (loc.currentTimeZone.offset == offset.inMilliseconds) {
      return loc;
    }
  }
  return tz.getLocation('America/Sao_Paulo');
}

bool _tzBaseInicializada = false;

void _garantirBaseTimezones() {
  if (_tzBaseInicializada) return;
  tzdata.initializeTimeZones();
  _tzBaseInicializada = true;
}

tz.Location? _tentarLocation(String nome) {
  try {
    return tz.getLocation(nome);
  } catch (_) {
    return null;
  }
}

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
    String? fusoIana,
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

/// Adaptador Android usando `flutter_local_notifications` com agendamento
/// inexato (`AndroidScheduleMode.inexactAllowWhileIdle`, sem
/// `SCHEDULE_EXACT_ALARM`).
///
/// Limitações conhecidas do Android:
/// - Agendamentos inexatos podem atrasar em modo Doze/App Standby ou sob
///   restrições de bateria do fabricante.
/// - O Android não garante entrega *exactly-once* após reinicializações,
///   trocas de relógio ou reconciliações sob falha de plugin; a deduplicação
///   aplicada é *best-effort* apoiada em estado persistente local.
/// - As notificações usam `NotificationVisibility.private` para não expor
///   detalhes privados do veículo/lembrete na tela de bloqueio.
class AgendadorNotificacoesAndroid implements AgendadorNotificacoes {
  AgendadorNotificacoesAndroid([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const _canalId = 'lembretes_veiculos';
  static const _canalNome = 'Lembretes e vencimentos';
  static const _canalDescricao =
      'Avisos locais de lembretes e vencimentos dos seus veículos';

  final FlutterLocalNotificationsPlugin _plugin;
  bool _inicializado = false;

  bool get _suportado => !kIsWeb && Platform.isAndroid;

  NotificationDetails get _detalhes => const NotificationDetails(
    android: AndroidNotificationDetails(
      _canalId,
      _canalNome,
      channelDescription: _canalDescricao,
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
      visibility: NotificationVisibility.private,
    ),
  );

  @override
  Future<void> inicializar() async {
    if (!_suportado || _inicializado) return;
    _garantirBaseTimezones();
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
    String? fusoIana,
    String? payload,
  }) async {
    if (!_suportado) return;
    await inicializar();
    final location = resolverLocalizacaoFuso(
      fusoIana,
      offsetAtual: quando.timeZoneOffset,
    );
    tz.setLocalLocation(location);
    final tzQuando = tz.TZDateTime(
      location,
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

/// Coordena concorrência e transições de sessão (logout, expiração e troca de
/// conta) entre operações assíncronas de notificação, impedindo que um
/// agendamento em andamento recrie notificações após a saída da conta.
class CoordenadorSessaoNotificacoes {
  int _geracao = 0;
  String? _escopoAtivo;
  Future<void>? _fila;
  bool _limpezaPendente = false;

  int get geracao => _geracao;
  bool get limpezaPendente => _limpezaPendente;

  /// Define o escopo atualmente ativo. Se o escopo mudar, incrementa a geração
  /// sincronamente para invalidar operações pendentes do escopo anterior.
  void ativarEscopo(String escopoConta) {
    if (_escopoAtivo != escopoConta) {
      _geracao++;
      _escopoAtivo = escopoConta;
    }
  }

  Future<T> _enfileirar<T>(Future<T> Function() operacao) {
    final anterior = _fila;
    final proxima = anterior == null
        ? operacao()
        : anterior.then<T>((_) => operacao());
    final marcador = proxima.then<void>((_) {}, onError: (Object _) {});
    _fila = marcador;
    marcador.whenComplete(() {
      if (identical(_fila, marcador)) _fila = null;
    });
    return proxima;
  }

  /// Executa uma operação serializada vinculada a [escopoConta].
  /// O callback recebe [aindaValido], que deve ser consultado antes de cada
  /// chamada mutável ao agendador nativo.
  Future<T?> executar<T>(
    String escopoConta,
    Future<T> Function(bool Function() aindaValido) acao,
  ) {
    if (_escopoAtivo == null) {
      _escopoAtivo = escopoConta;
    } else if (_escopoAtivo != escopoConta) {
      return Future.value(null);
    }
    final geracaoCapturada = _geracao;
    bool aindaValido() =>
        _geracao == geracaoCapturada && _escopoAtivo == escopoConta;

    return _enfileirar<T?>(() async {
      if (!aindaValido()) return null;
      return acao(aindaValido);
    });
  }

  /// Invalida imediatamente qualquer operação em andamento do [escopoConta]
  /// anterior e cancela todas as notificações agendadas e entregues dele.
  ///
  /// Comportamento seguro em falha:
  /// - Se algum cancelamento individual falhar, tenta `cancelarTodas()` como
  ///   fallback para evitar exposição de notificações privadas da conta anterior.
  /// - Se o fallback também falhar, mantém os registros no banco local e marca
  ///   `limpezaPendente = true` para nova tentativa na próxima reconciliação,
  ///   sem jamais lançar exceção que bloqueie o logout.
  Future<ResultadoLimpezaNotificacoes> encerrarEscopo(
    BancoLocal banco,
    AgendadorNotificacoes agendador,
    String escopoConta, {
    String? proximoEscopo,
  }) {
    // Invalidação síncrona imediata antes de aguardar a fila.
    _geracao++;
    _escopoAtivo = proximoEscopo;

    return _enfileirar<ResultadoLimpezaNotificacoes>(
      () => _cancelarRegistrosEscopo(banco, agendador, escopoConta),
    );
  }

  Future<ResultadoLimpezaNotificacoes> _cancelarRegistrosEscopo(
    BancoLocal banco,
    AgendadorNotificacoes agendador,
    String escopoConta,
  ) async {
    final linhas =
        await (banco.select(banco.notificacoesLembretes)
              ..where((t) => t.escopoConta.equals(escopoConta)))
            .get();
    if (linhas.isEmpty) {
      _limpezaPendente = false;
      return ResultadoLimpezaNotificacoes.limpo;
    }

    var houveFalhaIndividual = false;
    for (final linha in linhas) {
      try {
        await agendador.cancelar(linha.id);
        await (banco.delete(
          banco.notificacoesLembretes,
        )..where((t) => t.id.equals(linha.id))).go();
      } catch (_) {
        houveFalhaIndividual = true;
      }
    }

    if (!houveFalhaIndividual) {
      _limpezaPendente = false;
      return ResultadoLimpezaNotificacoes.limpo;
    }

    // Fallback seguro: impede que notificações privadas da conta anterior
    // permaneçam visíveis ou agendadas após logout/troca de conta.
    try {
      await agendador.cancelarTodas();
      await (banco.delete(
        banco.notificacoesLembretes,
      )..where((t) => t.escopoConta.equals(escopoConta))).go();
      _limpezaPendente = false;
      return ResultadoLimpezaNotificacoes.limpoPorFallback;
    } catch (_) {
      _limpezaPendente = true;
      return ResultadoLimpezaNotificacoes.falhaPendente;
    }
  }
}

class _AgendamentoDesejado {
  const _AgendamentoDesejado({
    required this.lembreteId,
    required this.estagio,
    required this.quando,
    required this.titulo,
    required this.corpo,
  });

  final String lembreteId;
  final EstagioNotificacao estagio;
  final DateTime quando;
  final String titulo;
  final String corpo;
}

/// Coordenador de notificações locais de lembretes (L3).
///
/// - Usa alocação persistente de IDs únicos na tabela `notificacoes_lembretes`
///   diferenciando conta, lembrete, critério (`data`/`odometro`) e estágio
///   (`proximo`/`vencido`).
/// - Faz reconciliação individual sem `cancelAll` indiscriminado, preservando
///   notificações já entregues enquanto ainda pertinentes.
/// - Garante precedência do primeiro critério atingido para cada estágio.
/// - Todas as chamadas ao agendador são tolerantes a permissão negada ou falhas
///   de plataforma para nunca interromper persistência, navegação ou logout.
class ServicoNotificacoesLembretes {
  ServicoNotificacoesLembretes(
    this._lembretes,
    this._agendador, {
    DateTime Function()? agora,
    ProvedorFusoHorario? fusoHorario,
    CoordenadorSessaoNotificacoes? coordenador,
  }) : _agora = agora ?? DateTime.now,
       _fusoHorario = fusoHorario ?? ProvedorFusoHorarioAndroid(),
       _coordenador = coordenador ?? CoordenadorSessaoNotificacoes();

  final LembretesLocais _lembretes;
  final AgendadorNotificacoes _agendador;
  final DateTime Function() _agora;
  final ProvedorFusoHorario _fusoHorario;
  final CoordenadorSessaoNotificacoes _coordenador;

  BancoLocal get _banco => _lembretes.registros.banco;

  String get escopoConta => escopoContaNotificacao(
    _lembretes.registros.veiculos.issuer,
    _lembretes.registros.veiculos.subject,
  );

  CoordenadorSessaoNotificacoes get coordenador => _coordenador;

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

  /// Cancela todas as notificações (agendadas e entregues, data e odômetro)
  /// associadas a [lembreteId] no escopo atual (ao concluir ou excluir).
  Future<void> cancelarParaLembrete(String lembreteId) async {
    await _coordenador.executar(escopoConta, (aindaValido) async {
      await _cancelarAlocacoesDoLembrete(lembreteId);
    });
  }

  /// Reagenda as notificações por data de um lembrete (criação ou edição),
  /// cancelando apenas notificações obsoletas e respeitando a precedência do
  /// primeiro critério atingido.
  Future<void> agendarParaLembrete(
    Lembrete lembrete, {
    String? nomeVeiculo,
  }) async {
    await _coordenador.executar(escopoConta, (aindaValido) async {
      try {
        if (lembrete.concluido) {
          await _cancelarAlocacoesDoLembrete(lembrete.id);
          return;
        }
        final fusoIana = await _obterFusoAtual();
        if (!aindaValido()) return;
        final agora = _agora();
        final odometroAtual = lembrete.odometroAlvoKm == null
            ? null
            : await _lembretes.registros.odometroAtual(lembrete.veiculoId);
        if (!aindaValido()) return;

        await _reconciliarLembreteData(
          lembrete,
          nomeVeiculo: nomeVeiculo,
          odometroAtual: odometroAtual,
          agora: agora,
          fusoIana: fusoIana,
          aindaValido: aindaValido,
          cancelarEntreguesSeDivergente: true,
        );
      } catch (_) {
        // Tolerante a falhas de plataforma.
      }
    });
  }

  /// Reavalia os lembretes por odômetro de um veículo após atualização de
  /// leituras (avulsa, abastecimento, manutenção ou desfazer), consultando
  /// apenas a leitura mais recente (`LIMIT 1`) e respeitando a precedência
  /// do primeiro critério atingido para cada estágio.
  Future<void> reavaliarPorOdometro(
    String veiculoId, {
    String? nomeVeiculo,
  }) async {
    await _coordenador.executar(escopoConta, (aindaValido) async {
      await _reavaliarPorOdometroInterno(
        veiculoId,
        nomeVeiculo: nomeVeiculo,
        aindaValido: aindaValido,
      );
    });
  }

  /// Reconcilia individualmente todos os lembretes ativos do escopo atual
  /// (inicialização, retorno ao primeiro plano, mudança de fuso/relógio e
  /// pós-restauração de backup), sem `cancelAll` indiscriminado e preservando
  /// notificações entregues que ainda sejam pertinentes.
  Future<void> reconciliarTodas() async {
    await _coordenador.executar(escopoConta, (aindaValido) async {
      try {
        final fusoIana = await _obterFusoAtual();
        if (!aindaValido()) return;

        // 1. Limpa notificações órfãs de outros escopos de conta (ex.: após
        // falha anterior de cancelamento no logout ou vinculação de legados).
        await _limparOutrosEscopos(aindaValido);
        if (!aindaValido()) return;

        final agora = _agora();
        final veiculos = await _lembretes.registros.veiculos.listarAtivos();
        if (!aindaValido()) return;
        final nomes = {
          for (final v in veiculos)
            v.id: (v.apelido ?? v.modelo ?? v.placaNormalizada ?? '').trim(),
        };
        final ativos = await _lembretes.listarTodosAtivos();
        if (!aindaValido()) return;
        final ativosPorId = {for (final l in ativos) l.id: l};

        // 2. Cancela alocações do escopo atual cujo lembrete não está mais ativo.
        final alocacoesEscopo =
            await (_banco.select(_banco.notificacoesLembretes)
                  ..where((t) => t.escopoConta.equals(escopoConta)))
                .get();
        for (final alocacao in alocacoesEscopo) {
          if (!aindaValido()) return;
          if (!ativosPorId.containsKey(alocacao.lembreteId)) {
            await _cancelarERemoverAlocacao(alocacao.id);
          }
        }

        // 3. Consulta odômetro atual (LIMIT 1) apenas para veículos com
        // lembretes por km.
        final odometroPorVeiculo = <String, int?>{};
        final veiculosComKm = <String>{
          for (final l in ativos)
            if (l.odometroAlvoKm != null) l.veiculoId,
        };
        for (final veiculoId in veiculosComKm) {
          if (!aindaValido()) return;
          odometroPorVeiculo[veiculoId] =
              await _lembretes.registros.odometroAtual(veiculoId);
        }

        // 4. Reconcilia individualmente as notificações por data.
        for (final l in ativos) {
          if (!aindaValido()) return;
          await _reconciliarLembreteData(
            l,
            nomeVeiculo: nomes[l.veiculoId],
            odometroAtual: odometroPorVeiculo[l.veiculoId],
            agora: agora,
            fusoIana: fusoIana,
            aindaValido: aindaValido,
            cancelarEntreguesSeDivergente: false,
          );
        }

        // 5. Reavalia critérios por odômetro (respeitando precedência).
        for (final veiculoId in veiculosComKm) {
          if (!aindaValido()) return;
          await _reavaliarPorOdometroInterno(
            veiculoId,
            nomeVeiculo: nomes[veiculoId],
            odometroPreCarregado: odometroPorVeiculo[veiculoId],
            aindaValido: aindaValido,
          );
        }
      } catch (_) {
        // Tolerante a falhas de plataforma.
      }
    });
  }

  /// Cancela todas as notificações da conta atual (chamado no logout/troca).
  Future<ResultadoLimpezaNotificacoes> encerrarSessao({
    String? proximoEscopo,
  }) => _coordenador.encerrarEscopo(
    _banco,
    _agendador,
    escopoConta,
    proximoEscopo: proximoEscopo,
  );

  Future<String> _obterFusoAtual() async {
    final bruto = await _fusoHorario.obterFusoIana();
    return resolverLocalizacaoFuso(
      bruto,
      offsetAtual: _agora().timeZoneOffset,
    ).name;
  }

  Future<void> _limparOutrosEscopos(bool Function() aindaValido) async {
    final outras =
        await (_banco.select(_banco.notificacoesLembretes)
              ..where((t) => t.escopoConta.equals(escopoConta).not()))
            .get();
    if (outras.isEmpty) return;

    var houveFalha = false;
    for (final linha in outras) {
      if (!aindaValido()) return;
      try {
        await _agendador.cancelar(linha.id);
        await (_banco.delete(
          _banco.notificacoesLembretes,
        )..where((t) => t.id.equals(linha.id))).go();
      } catch (_) {
        houveFalha = true;
      }
    }
    if (houveFalha && aindaValido()) {
      try {
        await _agendador.cancelarTodas();
        await (_banco.delete(
          _banco.notificacoesLembretes,
        )..where((t) => t.escopoConta.equals(escopoConta).not())).go();
      } catch (_) {
        // Mantém os registros no banco para nova tentativa na próxima reconciliação.
      }
    }
  }

  Future<void> _reconciliarLembreteData(
    Lembrete lembrete, {
    required String? nomeVeiculo,
    required int? odometroAtual,
    required DateTime agora,
    required String fusoIana,
    required bool Function() aindaValido,
    required bool cancelarEntreguesSeDivergente,
  }) async {
    final offsetMinutos = agora.timeZoneOffset.inMinutes;
    final alocacoes =
        await (_banco.select(_banco.notificacoesLembretes)..where(
              (t) =>
                  t.escopoConta.equals(escopoConta) &
                  t.lembreteId.equals(lembrete.id),
            ))
            .get();

    final kmRestantes =
        lembrete.odometroAlvoKm != null && odometroAtual != null
            ? lembrete.odometroAlvoKm! - odometroAtual
            : null;
    final kmVenceu = kmRestantes != null && kmRestantes <= 0;
    final kmProximo =
        kmRestantes != null &&
        kmRestantes > 0 &&
        lembrete.antecedenciaKm != null &&
        kmRestantes <= lembrete.antecedenciaKm!;

    // Se a notificação por data já passou do horário agendado, registra o
    // marcador de estágio para que o odômetro não dispare duplicata depois.
    final alvo = lembrete.dataAlvo;
    DateTime? quandoVencimento;
    DateTime? quandoAntecedencia;
    if (alvo != null) {
      final hora = lembrete.horaNotificacaoMinutos ~/ 60;
      final minuto = lembrete.horaNotificacaoMinutos % 60;
      quandoVencimento = DateTime(alvo.year, alvo.month, alvo.day, hora, minuto);
      if (lembrete.antecedenciaDias != null) {
        final dataAnt = somarDiasCivil(alvo, -lembrete.antecedenciaDias!);
        quandoAntecedencia = DateTime(
          dataAnt.year,
          dataAnt.month,
          dataAnt.day,
          hora,
          minuto,
        );
      }
    }

    final desejados = <EstagioNotificacao, _AgendamentoDesejado>{};
    final prefixo = nomeVeiculo != null && nomeVeiculo.trim().isNotEmpty
        ? '${nomeVeiculo.trim()}: '
        : '';

    if (quandoVencimento != null &&
        !kmVenceu &&
        lembrete.notificadoVencidoEm == null &&
        quandoVencimento.isAfter(agora)) {
      desejados[EstagioNotificacao.vencido] = _AgendamentoDesejado(
        lembreteId: lembrete.id,
        estagio: EstagioNotificacao.vencido,
        quando: quandoVencimento,
        titulo: '$prefixo${lembrete.titulo}',
        corpo: 'Lembrete vence hoje.',
      );
    }

    if (quandoAntecedencia != null &&
        !kmVenceu &&
        !kmProximo &&
        lembrete.notificadoProximoEm == null &&
        lembrete.notificadoVencidoEm == null &&
        quandoAntecedencia.isAfter(agora)) {
      final dias = lembrete.antecedenciaDias!;
      final diasTexto = dias == 1 ? '1 dia' : '$dias dias';
      desejados[EstagioNotificacao.proximo] = _AgendamentoDesejado(
        lembreteId: lembrete.id,
        estagio: EstagioNotificacao.proximo,
        quando: quandoAntecedencia,
        titulo: '$prefixo${lembrete.titulo}',
        corpo: 'Vence em $diasTexto.',
      );
    }

    // Avalia status atual para decidir se notificações já entregues continuam pertinentes.
    final avaliacao = avaliarLembrete(
      lembrete,
      hoje: agora,
      odometroAtualKm: odometroAtual,
    );

    final porChave = <(String, String), NotificacaoLembreteLinha>{
      for (final a in alocacoes) (a.criterio, a.estagio): a,
    };

    // Verifica alocações de odômetro: se o lembrete foi editado e não está mais
    // naquele estágio (ou critérios mudaram), cancela a notificação obsoleta.
    for (final a in alocacoes) {
      if (!aindaValido()) return;
      if (a.criterio != CriterioNotificacao.odometro.name) continue;
      final estagio = EstagioNotificacao.values.byName(a.estagio);
      final pertinente = _entregueAindaPertinente(
        estagio: estagio,
        avaliacao: avaliacao,
        lembrete: lembrete,
      );
      if (!pertinente || cancelarEntreguesSeDivergente) {
        await _cancelarERemoverAlocacao(a.id);
      }
    }

    // Reconcilia cada estágio do critério 'data'.
    for (final estagio in EstagioNotificacao.values) {
      if (!aindaValido()) return;
      final existente = porChave[(CriterioNotificacao.data.name, estagio.name)];
      final desejado = desejados[estagio];

      if (desejado == null) {
        if (existente != null) {
          final jaEntregue =
              existente.entregueEm != null ||
              (existente.agendadaPara != null &&
                  !existente.agendadaPara!.isAfter(agora));
          final pertinente =
              jaEntregue &&
              !cancelarEntreguesSeDivergente &&
              _entregueAindaPertinente(
                estagio: estagio,
                avaliacao: avaliacao,
                lembrete: lembrete,
              );
          if (pertinente) {
            if (existente.entregueEm == null) {
              await (_banco.update(_banco.notificacoesLembretes)
                    ..where((t) => t.id.equals(existente.id)))
                  .write(
                    NotificacoesLembretesCompanion(
                      entregueEm: Value(existente.agendadaPara ?? agora),
                    ),
                  );
            }
            // Garante que o estágio atingido por data fique marcado no lembrete
            // para evitar disparo duplicado posterior por odômetro.
            if (estagio == EstagioNotificacao.vencido &&
                lembrete.notificadoVencidoEm == null) {
              await _lembretes.marcarNotificado(
                lembrete.id,
                vencidoEm: existente.agendadaPara ?? agora,
              );
            } else if (estagio == EstagioNotificacao.proximo &&
                lembrete.notificadoProximoEm == null) {
              await _lembretes.marcarNotificado(
                lembrete.id,
                proximoEm: existente.agendadaPara ?? agora,
              );
            }
          } else {
            await _cancelarERemoverAlocacao(existente.id);
          }
        }
        continue;
      }

      // Existe um agendamento futuro desejado.
      if (existente != null &&
          existente.entregueEm == null &&
          existente.agendadaPara == _segundos(desejado.quando) &&
          existente.fusoHorario == fusoIana &&
          existente.offsetMinutos == offsetMinutos &&
          existente.titulo == desejado.titulo &&
          existente.corpo == desejado.corpo) {
        // Agendamento idêntico já ativo: preserva sem cancelar nem reagendar.
        continue;
      }

      final id = existente?.id ??
          await _alocarIdPersistente(
            lembreteId: lembrete.id,
            criterio: CriterioNotificacao.data,
            estagio: estagio,
          );
      if (!aindaValido()) return;

      if (existente != null) {
        try {
          await _agendador.cancelar(id);
        } catch (_) {}
      }
      if (!aindaValido()) return;

      try {
        await _agendador.agendar(
          id: id,
          titulo: desejado.titulo,
          corpo: desejado.corpo,
          quando: desejado.quando,
          fusoIana: fusoIana,
          payload: lembrete.id,
        );
        await (_banco.update(
          _banco.notificacoesLembretes,
        )..where((t) => t.id.equals(id))).write(
          NotificacoesLembretesCompanion(
            agendadaPara: Value(_segundos(desejado.quando)),
            fusoHorario: Value(fusoIana),
            offsetMinutos: Value(offsetMinutos),
            titulo: Value(desejado.titulo),
            corpo: Value(desejado.corpo),
            entregueEm: const Value(null),
          ),
        );
      } catch (_) {
        // Tolerante a falhas de plataforma.
      }
    }
  }

  Future<void> _reavaliarPorOdometroInterno(
    String veiculoId, {
    String? nomeVeiculo,
    int? odometroPreCarregado,
    required bool Function() aindaValido,
  }) async {
    try {
      final odometroAtual =
          odometroPreCarregado ??
          await _lembretes.registros.odometroAtual(veiculoId);
      if (odometroAtual == null || !aindaValido()) return;
      final ativos = await _lembretes.listarAtivos(veiculoId);
      if (ativos.isEmpty || !aindaValido()) return;

      final agora = _agora();
      final prefixo = nomeVeiculo != null && nomeVeiculo.trim().isNotEmpty
          ? '${nomeVeiculo.trim()}: '
          : '';

      for (final lembrete in ativos) {
        if (!aindaValido()) return;
        final alvoKm = lembrete.odometroAlvoKm;
        if (alvoKm == null) continue;
        final kmRestantes = alvoKm - odometroAtual;

        // Verifica se o critério de data já atingiu o estágio antes do odômetro.
        final alvoData = lembrete.dataAlvo;
        final hora = lembrete.horaNotificacaoMinutos ~/ 60;
        final minuto = lembrete.horaNotificacaoMinutos % 60;
        final dataVencimentoJaPassou =
            alvoData != null &&
            !DateTime(
              alvoData.year,
              alvoData.month,
              alvoData.day,
              hora,
              minuto,
            ).isAfter(agora);
        final dataProximoJaPassou =
            alvoData != null &&
            lembrete.antecedenciaDias != null &&
            !DateTime(
              alvoData.year,
              alvoData.month,
              alvoData.day - lembrete.antecedenciaDias!,
              hora,
              minuto,
            ).isAfter(agora);

        if (kmRestantes <= 0) {
          if (lembrete.notificadoVencidoEm == null && !dataVencimentoJaPassou) {
            final corpo = kmRestantes == 0
                ? 'Odômetro atingiu ${formatarDecimal(alvoKm, 0)} km.'
                : 'Ultrapassou ${formatarDecimal(alvoKm, 0)} km '
                      '(atual: ${formatarDecimal(odometroAtual, 0)} km).';
            final titulo = '$prefixo${lembrete.titulo}';
            final id = await _obterOuAlocarId(
              lembreteId: lembrete.id,
              criterio: CriterioNotificacao.odometro,
              estagio: EstagioNotificacao.vencido,
            );
            if (!aindaValido()) return;
            await _agendador.exibirAgora(
              id: id,
              titulo: titulo,
              corpo: corpo,
              payload: lembrete.id,
            );
            await (_banco.update(
              _banco.notificacoesLembretes,
            )..where((t) => t.id.equals(id))).write(
              NotificacoesLembretesCompanion(
                titulo: Value(titulo),
                corpo: Value(corpo),
                entregueEm: Value(_segundos(agora)),
              ),
            );
            await _lembretes.marcarNotificado(lembrete.id, vencidoEm: agora);
            // Primeiro critério atingido prevalece: cancela agendamentos futuros
            // por data para ambos os estágios (próximo e vencido).
            await _cancelarAlocacaoEspecifica(
              lembrete.id,
              CriterioNotificacao.data,
              EstagioNotificacao.proximo,
            );
            await _cancelarAlocacaoEspecifica(
              lembrete.id,
              CriterioNotificacao.data,
              EstagioNotificacao.vencido,
            );
          }
        } else if (lembrete.antecedenciaKm != null &&
            kmRestantes <= lembrete.antecedenciaKm! &&
            lembrete.notificadoProximoEm == null &&
            lembrete.notificadoVencidoEm == null &&
            !dataProximoJaPassou &&
            !dataVencimentoJaPassou) {
          final titulo = '$prefixo${lembrete.titulo}';
          final corpo =
              'Faltam ${formatarDecimal(kmRestantes, 0)} km '
              '(meta: ${formatarDecimal(alvoKm, 0)} km).';
          final id = await _obterOuAlocarId(
            lembreteId: lembrete.id,
            criterio: CriterioNotificacao.odometro,
            estagio: EstagioNotificacao.proximo,
          );
          if (!aindaValido()) return;
          await _agendador.exibirAgora(
            id: id,
            titulo: titulo,
            corpo: corpo,
            payload: lembrete.id,
          );
          await (_banco.update(
            _banco.notificacoesLembretes,
          )..where((t) => t.id.equals(id))).write(
            NotificacoesLembretesCompanion(
              titulo: Value(titulo),
              corpo: Value(corpo),
              entregueEm: Value(_segundos(agora)),
            ),
          );
          await _lembretes.marcarNotificado(lembrete.id, proximoEm: agora);
          // Primeiro critério atingido prevalece para o estágio 'proximo':
          // cancela agendamento futuro de antecedência por data, preservando
          // o agendamento futuro de vencimento por data.
          await _cancelarAlocacaoEspecifica(
            lembrete.id,
            CriterioNotificacao.data,
            EstagioNotificacao.proximo,
          );
        }
      }
    } catch (_) {
      // Tolerante a falhas de plataforma ou permissão negada.
    }
  }

  bool _entregueAindaPertinente({
    required EstagioNotificacao estagio,
    required AvaliacaoLembrete avaliacao,
    required Lembrete lembrete,
  }) {
    if (lembrete.concluido) return false;
    return switch (estagio) {
      EstagioNotificacao.vencido => avaliacao.status == StatusLembrete.vencido,
      EstagioNotificacao.proximo =>
        avaliacao.status == StatusLembrete.proximo ||
            avaliacao.status == StatusLembrete.vencido,
    };
  }

  Future<int> _obterOuAlocarId({
    required String lembreteId,
    required CriterioNotificacao criterio,
    required EstagioNotificacao estagio,
  }) async {
    final existente =
        await (_banco.select(_banco.notificacoesLembretes)..where(
              (t) =>
                  t.escopoConta.equals(escopoConta) &
                  t.lembreteId.equals(lembreteId) &
                  t.criterio.equals(criterio.name) &
                  t.estagio.equals(estagio.name),
            ))
            .getSingleOrNull();
    if (existente != null) return existente.id;
    return _alocarIdPersistente(
      lembreteId: lembreteId,
      criterio: criterio,
      estagio: estagio,
    );
  }

  Future<int> _alocarIdPersistente({
    required String lembreteId,
    required CriterioNotificacao criterio,
    required EstagioNotificacao estagio,
  }) => _banco
      .into(_banco.notificacoesLembretes)
      .insert(
        NotificacoesLembretesCompanion.insert(
          escopoConta: escopoConta,
          lembreteId: lembreteId,
          criterio: criterio.name,
          estagio: estagio.name,
        ),
      );

  Future<void> _cancelarAlocacoesDoLembrete(String lembreteId) async {
    final linhas =
        await (_banco.select(_banco.notificacoesLembretes)..where(
              (t) =>
                  t.escopoConta.equals(escopoConta) &
                  t.lembreteId.equals(lembreteId),
            ))
            .get();
    for (final linha in linhas) {
      await _cancelarERemoverAlocacao(linha.id);
    }
  }

  Future<void> _cancelarAlocacaoEspecifica(
    String lembreteId,
    CriterioNotificacao criterio,
    EstagioNotificacao estagio,
  ) async {
    final linha =
        await (_banco.select(_banco.notificacoesLembretes)..where(
              (t) =>
                  t.escopoConta.equals(escopoConta) &
                  t.lembreteId.equals(lembreteId) &
                  t.criterio.equals(criterio.name) &
                  t.estagio.equals(estagio.name),
            ))
            .getSingleOrNull();
    if (linha == null) return;
    await _cancelarERemoverAlocacao(linha.id);
  }

  Future<void> _cancelarERemoverAlocacao(int id) async {
    try {
      await _agendador.cancelar(id);
      await (_banco.delete(
        _banco.notificacoesLembretes,
      )..where((t) => t.id.equals(id))).go();
    } catch (_) {
      // Mantém a alocação no banco se o cancelamento falhar para permitir nova
      // tentativa na próxima reconciliação ou encerramento de sessão.
    }
  }

  static DateTime _segundos(DateTime d) =>
      DateTime.fromMillisecondsSinceEpoch(d.millisecondsSinceEpoch ~/ 1000 * 1000);
}
