import 'dart:async';
import 'dart:io' show Platform;

import 'package:drift/drift.dart' show BooleanExpressionOperators, Value;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show MethodChannel;
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../../nucleo/armazenamento/banco_local.dart';
import '../dominio/lembretes.dart';
import '../dominio/lembretes_regras.dart';
import 'lembretes_locais.dart';

/// Limite máximo de identificador positivo de 31 bits aceito pelo Android
/// (`NotificationManager.notify(int, ...)` e `PendingIntent` `requestCode`).
const int maxIdNotificacaoAndroid = 0x7fffffff;

/// Texto genérico obrigatório nas notificações locais para proteger privacidade
/// sem depender apenas de `NotificationVisibility.private`.
/// Nenhuma notificação expõe título específico, placa, veículo, quilometragem
/// ou informações da conta.
const String tituloNotificacaoGenerica = 'Meus Veículos';
const String corpoNotificacaoGenerica =
    'Você tem um lembrete. Abra o MeusVeiculos para consultar.';

/// Verifica se [id] está no intervalo positivo de 31 bits do Android (`1..2147483647`).
bool idNotificacaoAndroidValido(int id) =>
    id >= 1 && id <= maxIdNotificacaoAndroid;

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

/// Confirmação de publicação da notificação aceita pela camada nativa Android
/// (`NotificationManagerCompat.notify` em `LembreteAlarmeReceiver` ou
/// `exibirAgora`), nunca presumida pelo relógio.
///
/// Nota: representa que o sistema operacional aceitou a publicação da
/// notificação, não havendo confirmação técnica de que o usuário efetivamente
/// visualizou ou interagiu com o aviso na bandeja.
class EntregaConfirmada {
  const EntregaConfirmada({
    required this.id,
    required this.escopoConta,
    required this.lembreteId,
    required this.criterio,
    required this.estagio,
    required this.entregueEm,
  });

  final int id;
  final String escopoConta;
  final String lembreteId;
  final CriterioNotificacao criterio;
  final EstagioNotificacao estagio;
  final DateTime entregueEm;
}

/// Snapshot do estado persistente de autorização, limpeza e publicações mantido
/// na camada nativa Android (`NotificacoesLembretesStore`).
class EstadoAgendador {
  const EstadoAgendador({
    required this.escopoAtivo,
    required this.geracaoSessao,
    required this.autorizado,
    required this.limpezaPendente,
    this.agendadosPendentesIds = const {},
    this.entregasConfirmadas = const [],
  });

  final String escopoAtivo;
  final int geracaoSessao;
  final bool autorizado;
  final bool limpezaPendente;
  final Set<int> agendadosPendentesIds;
  final List<EntregaConfirmada> entregasConfirmadas;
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

/// Resultado de uma tentativa de publicação imediata na camada nativa.
enum ResultadoExibicao {
  /// A notificação foi publicada e a emissão registrada.
  publicada,

  /// A emissão do estágio já estava registrada: nada foi publicado agora.
  jaRegistrada,

  /// Permissão de notificação indisponível (falha recuperável).
  semPermissao,

  /// Sessão/geração/escopo não autorizados.
  sessaoInvalida,

  /// Falha operacional recuperável.
  falha,
}

/// Assinatura estável dos critérios de notificação de um lembrete (data, hora,
/// quilometragem alvo e antecedências). Alterações meramente descritivas
/// (título, observação, recorrência, categoria) não a modificam.
String assinaturaCriterios(Lembrete lembrete) {
  final alvo = lembrete.dataAlvo;
  final data = alvo == null ? '-' : '${alvo.year}-${alvo.month}-${alvo.day}';
  return 'd=$data|h=${lembrete.horaNotificacaoMinutos}'
      '|k=${lembrete.odometroAlvoKm ?? '-'}'
      '|ad=${lembrete.antecedenciaDias ?? '-'}'
      '|ak=${lembrete.antecedenciaKm ?? '-'}';
}

/// Porta abstrata para agendamento, autorização persistente e entrega de
/// notificações locais. Permite testes determinísticos sem plugin nativo (RNF-08).
abstract interface class AgendadorNotificacoes {
  Future<void> inicializar();

  Future<bool> solicitarPermissao();

  /// Ativa a autorização persistente na camada nativa para [escopoConta] e
  /// retorna a geração de sessão persistida.
  Future<int> ativarSessao(String escopoConta);

  /// Revoga a autorização persistente em disco ANTES de cancelar alarmes e
  /// notificações da sessão encerrada.
  Future<({ResultadoLimpezaNotificacoes resultado, int geracaoSessao})>
      invalidarSessao({
    String? escopoAnterior,
    String? proximoEscopo,
  });

  /// Tenta concluir eventual limpeza pendente persistida em disco.
  Future<bool> recuperarLimpezaPendente();

  /// Agenda notificação genérica vinculada à sessão e geração autorizadas.
  /// Retorna `true` somente se a camada nativa autorizou e aceitou o agendamento.
  Future<bool> agendar({
    required int id,
    required String escopoConta,
    required int geracaoSessao,
    required String lembreteId,
    required EstagioNotificacao estagio,
    required DateTime quando,
    required String fusoIana,
    required String titulo,
    required String corpo,
  });

  /// Exibe notificação genérica imediatamente se a sessão/geração ainda estiver
  /// autorizada e o estágio ainda não tiver emissão confirmada, informando o
  /// motivo quando não publica.
  Future<ResultadoExibicao> exibirAgora({
    required int id,
    required String escopoConta,
    required int geracaoSessao,
    required String lembreteId,
    required EstagioNotificacao estagio,
    required String titulo,
    required String corpo,
  });

  /// Cancela o alarme e a notificação associados a [id].
  /// Retorna `true` somente se a camada nativa confirmou a remoção sem falhas.
  Future<bool> cancelar(int id);

  Future<void> cancelarTodas();

  /// Limpa a marcação nativa de emissão quando um lembrete volta a ficar em dia,
  /// é concluído ou excluído. Retorna `true` somente se persistido com sucesso.
  Future<bool> limparEmissao({
    required String escopoConta,
    required String lembreteId,
    EstagioNotificacao? estagio,
  });

  /// Lê o estado persistente da camada nativa (sessão, limpeza pendente,
  /// agendamentos pendentes e publicações confirmadas).
  Future<EstadoAgendador> obterEstado();
}

/// Adaptador Android nativo próprio via `MethodChannel('meusveiculos/notificacoes')`.
///
/// Características e limitações reais do Android:
/// - Usa `AlarmManager.setAndAllowWhileIdle` (inexato, sem `SCHEDULE_EXACT_ALARM`)
///   e `BroadcastReceiver`s próprios (`LembreteAlarmeReceiver` e
///   `LembreteBootReceiver`, ambos `exported="false"`).
/// - Autorização persistente (identificador de escopo local opaco, geração da
///   sessão e validade do lembrete) é verificada atomicamente em
///   `SharedPreferences` privado antes de agendar, exibir, disparar alarme ou
///   reagendar no boot, sem gravar `issuer`, `subject`, e-mail ou dados pessoais.
/// - Notificações exibem exclusivamente texto genérico, sem dados do veículo,
///   placa, título específico, quilometragem ou conta.
/// - Alarmes inexatos podem atrasar em modo Doze/App Standby ou sob restrições
///   do fabricante; após "Forçar parada" (Force Stop) do sistema, o Android
///   suspende alarmes e `BOOT_COMPLETED` até a reabertura do aplicativo.
/// - O Android não garante entrega *exactly-once*: a deduplicação aplicada é
///   *best-effort* baseada em confirmação persistente de entrega.
class AgendadorNotificacoesAndroid implements AgendadorNotificacoes {
  AgendadorNotificacoesAndroid([MethodChannel? canal])
    : _canal = canal ?? const MethodChannel('meusveiculos/notificacoes');

  final MethodChannel _canal;
  bool _inicializado = false;

  bool get _suportado => !kIsWeb && Platform.isAndroid;

  @override
  Future<void> inicializar() async {
    if (!_suportado || _inicializado) return;
    _garantirBaseTimezones();
    await _canal.invokeMethod<bool>('inicializar');
    _inicializado = true;
  }

  @override
  Future<bool> solicitarPermissao() async {
    if (!_suportado) return false;
    await inicializar();
    return (await _canal.invokeMethod<bool>('solicitarPermissao')) ?? false;
  }

  @override
  Future<int> ativarSessao(String escopoConta) async {
    if (!_suportado) return 1;
    await inicializar();
    final geracao = await _canal.invokeMethod<int>('ativarSessao', {
      'escopoConta': escopoConta,
    });
    return geracao ?? -1;
  }

  @override
  Future<({ResultadoLimpezaNotificacoes resultado, int geracaoSessao})>
      invalidarSessao({
    String? escopoAnterior,
    String? proximoEscopo,
  }) async {
    if (!_suportado) {
      return (resultado: ResultadoLimpezaNotificacoes.limpo, geracaoSessao: 0);
    }
    await inicializar();
    final resp = await _canal.invokeMapMethod<String, dynamic>(
      'invalidarSessao',
      {
        'escopoAnterior': escopoAnterior,
        'proximoEscopo': proximoEscopo,
      },
    );
    final texto = resp?['resultado'] as String? ?? 'falhaPendente';
    final geracao = (resp?['geracaoSessao'] as num?)?.toInt() ?? 0;
    final resultado = switch (texto) {
      'limpo' => ResultadoLimpezaNotificacoes.limpo,
      'limpoPorFallback' => ResultadoLimpezaNotificacoes.limpoPorFallback,
      _ => ResultadoLimpezaNotificacoes.falhaPendente,
    };
    return (resultado: resultado, geracaoSessao: geracao);
  }

  @override
  Future<bool> recuperarLimpezaPendente() async {
    if (!_suportado) return true;
    await inicializar();
    return (await _canal.invokeMethod<bool>('recuperarLimpezaPendente')) ??
        false;
  }

  @override
  Future<bool> agendar({
    required int id,
    required String escopoConta,
    required int geracaoSessao,
    required String lembreteId,
    required EstagioNotificacao estagio,
    required DateTime quando,
    required String fusoIana,
    required String titulo,
    required String corpo,
  }) async {
    if (!_suportado || !idNotificacaoAndroidValido(id)) return false;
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
    final ok = await _canal.invokeMethod<bool>('agendar', {
      'id': id,
      'escopoConta': escopoConta,
      'geracaoSessao': geracaoSessao,
      'lembreteId': lembreteId,
      'estagio': estagio.name,
      'dispararEmUtcMs': tzQuando.millisecondsSinceEpoch,
      'fusoIana': location.name,
      'dataAno': quando.year,
      'dataMes': quando.month,
      'dataDia': quando.day,
      'horaMinutos': quando.hour * 60 + quando.minute,
    });
    return ok ?? false;
  }

  @override
  Future<ResultadoExibicao> exibirAgora({
    required int id,
    required String escopoConta,
    required int geracaoSessao,
    required String lembreteId,
    required EstagioNotificacao estagio,
    required String titulo,
    required String corpo,
  }) async {
    if (!_suportado || !idNotificacaoAndroidValido(id)) {
      return ResultadoExibicao.falha;
    }
    await inicializar();
    final codigo = await _canal.invokeMethod<String>('exibirAgora', {
      'id': id,
      'escopoConta': escopoConta,
      'geracaoSessao': geracaoSessao,
      'lembreteId': lembreteId,
      'estagio': estagio.name,
    });
    return switch (codigo) {
      'publicada' => ResultadoExibicao.publicada,
      'jaRegistrada' => ResultadoExibicao.jaRegistrada,
      'semPermissao' => ResultadoExibicao.semPermissao,
      'sessaoInvalida' => ResultadoExibicao.sessaoInvalida,
      _ => ResultadoExibicao.falha,
    };
  }

  @override
  Future<bool> cancelar(int id) async {
    if (!_suportado) return true;
    if (!idNotificacaoAndroidValido(id)) return false;
    await inicializar();
    return (await _canal.invokeMethod<bool>('cancelar', {'id': id})) ?? false;
  }

  @override
  Future<void> cancelarTodas() async {
    if (!_suportado) return;
    await inicializar();
    await _canal.invokeMethod<void>('cancelarTodas');
  }

  @override
  Future<bool> limparEmissao({
    required String escopoConta,
    required String lembreteId,
    EstagioNotificacao? estagio,
  }) async {
    if (!_suportado) return true;
    await inicializar();
    return (await _canal.invokeMethod<bool>('limparEmissao', {
          'escopoConta': escopoConta,
          'lembreteId': lembreteId,
          'estagio': estagio?.name,
        })) ??
        false;
  }

  @override
  Future<EstadoAgendador> obterEstado() async {
    if (!_suportado) {
      return const EstadoAgendador(
        escopoAtivo: '',
        geracaoSessao: 0,
        autorizado: false,
        limpezaPendente: false,
      );
    }
    await inicializar();
    final mapa = await _canal.invokeMapMethod<String, dynamic>('obterEstado');
    if (mapa == null) {
      return const EstadoAgendador(
        escopoAtivo: '',
        geracaoSessao: 0,
        autorizado: false,
        limpezaPendente: false,
      );
    }
    final pendentesBrutos =
        (mapa['agendadosPendentesIds'] as List?) ?? const [];
    final entregasBrutas =
        (mapa['entregasConfirmadas'] as List?) ?? const [];
    final entregas = <EntregaConfirmada>[];
    for (final item in entregasBrutas) {
      if (item is! Map) continue;
      final id = (item['id'] as num?)?.toInt();
      final escopo = item['escopoConta'] as String?;
      final lembreteId = item['lembreteId'] as String?;
      final criterioStr = item['criterio'] as String?;
      final estagioStr = item['estagio'] as String?;
      final entregueMs = (item['entregueEmUtcMs'] as num?)?.toInt();
      if (id == null ||
          escopo == null ||
          lembreteId == null ||
          criterioStr == null ||
          estagioStr == null ||
          entregueMs == null ||
          entregueMs <= 0) {
        continue;
      }
      final criterio = CriterioNotificacao.values
          .where((c) => c.name == criterioStr)
          .firstOrNull;
      final estagio = EstagioNotificacao.values
          .where((e) => e.name == estagioStr)
          .firstOrNull;
      if (criterio == null || estagio == null) continue;
      entregas.add(
        EntregaConfirmada(
          id: id,
          escopoConta: escopo,
          lembreteId: lembreteId,
          criterio: criterio,
          estagio: estagio,
          entregueEm: DateTime.fromMillisecondsSinceEpoch(entregueMs),
        ),
      );
    }
    return EstadoAgendador(
      escopoAtivo: (mapa['escopoAtivo'] as String?) ?? '',
      geracaoSessao: (mapa['geracaoSessao'] as num?)?.toInt() ?? 0,
      autorizado: (mapa['autorizado'] as bool?) ?? false,
      limpezaPendente: (mapa['limpezaPendente'] as bool?) ?? false,
      agendadosPendentesIds: {
        for (final p in pendentesBrutos)
          if (p is num) p.toInt(),
      },
      entregasConfirmadas: entregas,
    );
  }
}

/// Coordena concorrência e transições de sessão (logout, expiração e troca de
/// conta) entre a fila Dart e a autorização persistente na camada Android.
///
/// Mesmo que uma operação concorrente escape da fila Dart ou o cancelamento
/// externo falhe, a autorização na camada Android já terá sido revogada em
/// disco com geração incrementada.
class CoordenadorSessaoNotificacoes {
  int _geracao = 0;
  String? _escopoAtivo;
  bool _autorizado = false;
  Future<void>? _fila;
  bool _limpezaPendente = false;

  int get geracao => _geracao;
  bool get limpezaPendente => _limpezaPendente;
  bool get autorizado => _autorizado;

  /// Define o escopo atualmente ativo. Se o escopo mudar ou estava
  /// desautorizado, incrementa a geração sincronamente.
  void ativarEscopo(String escopoConta) {
    if (_escopoAtivo != escopoConta || !_autorizado) {
      _geracao++;
      _escopoAtivo = escopoConta;
      _autorizado = true;
    }
  }

  /// Sincroniza a geração local com a geração persistida retornada pela camada
  /// nativa (mantendo monotonicidade).
  void _sincronizarGeracaoNativa(int geracaoNativa) {
    if (geracaoNativa > _geracao) {
      _geracao = geracaoNativa;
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
  /// O callback recebe [aindaValido], [geracaoAtual] (sincronizada com o
  /// agendador nativo) e [escopoNativo] (identificador local opaco sem
  /// `issuer`/`subject`).
  Future<T?> executar<T>(
    BancoLocal banco,
    String escopoConta,
    AgendadorNotificacoes agendador,
    Future<T> Function(
      bool Function() aindaValido,
      int geracaoAtual,
      String escopoNativo,
    ) acao,
  ) {
    if (_escopoAtivo == null) {
      _escopoAtivo = escopoConta;
      _autorizado = true;
    } else if (!_autorizado || _escopoAtivo != escopoConta) {
      return Future.value(null);
    }
    final geracaoCapturada = _geracao;
    bool aindaValido() =>
        _autorizado &&
        _geracao == geracaoCapturada &&
        _escopoAtivo == escopoConta;

    return _enfileirar<T?>(() async {
      if (!aindaValido()) return null;
      final String escopoNativo;
      final int geracaoNativa;
      try {
        escopoNativo = await banco.obterOuCriarEscopoOpacoNotificacoes(
          escopoConta,
        );
        if (!aindaValido()) return null;
        geracaoNativa = await agendador.ativarSessao(escopoNativo);
      } catch (_) {
        // Falha ao resolver escopo ou ativar sessão nativa: fail-closed.
        return null;
      }
      if (geracaoNativa <= 0 || !aindaValido()) return null;
      // Se a camada nativa avançou a geração (ex.: após restart), adota-a
      // mantendo a validação contra invalidações concorrentes.
      final geracaoAnterior = _geracao;
      _sincronizarGeracaoNativa(geracaoNativa);
      final geracaoEfetiva = _geracao;
      bool aindaValidoAposAtivar() =>
          _autorizado &&
          _geracao == geracaoEfetiva &&
          _escopoAtivo == escopoConta;
      // Se houve invalidação concorrente enquanto aguardava ativarSessao:
      if (geracaoAnterior != geracaoCapturada || !aindaValidoAposAtivar()) {
        return null;
      }
      return await acao(aindaValidoAposAtivar, geracaoNativa, escopoNativo);
    });
  }

  /// Invalida imediatamente a sessão no coordenador Dart E na camada nativa
  /// persistente (antes de tentar cancelar alarmes/notificações).
  ///
  /// Nunca lança exceção que bloqueie o logout.
  Future<ResultadoLimpezaNotificacoes> encerrarEscopo(
    BancoLocal banco,
    AgendadorNotificacoes agendador,
    String escopoConta, {
    String? proximoEscopo,
  }) {
    // 1. Invalidação síncrona imediata em memória antes da fila.
    _geracao++;
    _escopoAtivo = proximoEscopo;
    _autorizado = proximoEscopo != null;
    _limpezaPendente = true;

    return _enfileirar<ResultadoLimpezaNotificacoes>(
      () => _invalidarECancelarEscopo(
        banco,
        agendador,
        escopoConta,
        proximoEscopo: proximoEscopo,
      ),
    );
  }

  Future<ResultadoLimpezaNotificacoes> _invalidarECancelarEscopo(
    BancoLocal banco,
    AgendadorNotificacoes agendador,
    String escopoConta, {
    String? proximoEscopo,
  }) async {
    // 2. Revoga autorização persistente na camada nativa ANTES de qualquer
    // cancelamento individual ou geral, usando apenas identificadores locais opacos.
    var resultadoNativo = ResultadoLimpezaNotificacoes.limpo;
    try {
      final escopoAnteriorNativo = await banco
          .obterOuCriarEscopoOpacoNotificacoes(escopoConta);
      final proximoNativo = proximoEscopo == null
          ? null
          : await banco.obterOuCriarEscopoOpacoNotificacoes(proximoEscopo);
      final resp = await agendador.invalidarSessao(
        escopoAnterior: escopoAnteriorNativo,
        proximoEscopo: proximoNativo,
      );
      _sincronizarGeracaoNativa(resp.geracaoSessao);
      resultadoNativo = resp.resultado;
    } catch (_) {
      resultadoNativo = ResultadoLimpezaNotificacoes.falhaPendente;
    }

    // 3. Cancela registros do escopo no SQLite/agendador.
    final linhas =
        await (banco.select(banco.notificacoesLembretes)
              ..where((t) => t.escopoConta.equals(escopoConta)))
            .get();

    var houveFalhaIndividual = false;
    for (final linha in linhas) {
      try {
        final cancelou = await agendador.cancelar(linha.id);
        if (!cancelou) {
          houveFalhaIndividual = true;
          continue;
        }
        await (banco.delete(
          banco.notificacoesLembretes,
        )..where((t) => t.id.equals(linha.id))).go();
      } catch (_) {
        houveFalhaIndividual = true;
      }
    }

    if (!houveFalhaIndividual &&
        resultadoNativo == ResultadoLimpezaNotificacoes.limpo) {
      _limpezaPendente = false;
      return ResultadoLimpezaNotificacoes.limpo;
    }

    if (!houveFalhaIndividual &&
        resultadoNativo == ResultadoLimpezaNotificacoes.limpoPorFallback) {
      _limpezaPendente = false;
      return ResultadoLimpezaNotificacoes.limpoPorFallback;
    }

    // 4. Fallback seguro: cancela todas quando algum cancelamento individual falhou.
    try {
      await agendador.cancelarTodas();
      await (banco.delete(
        banco.notificacoesLembretes,
      )..where((t) => t.escopoConta.equals(escopoConta))).go();
      final nativoRecuperou =
          resultadoNativo != ResultadoLimpezaNotificacoes.falhaPendente ||
          await agendador.recuperarLimpezaPendente();
      if (nativoRecuperou) {
        _limpezaPendente = false;
        return ResultadoLimpezaNotificacoes.limpoPorFallback;
      }
      _limpezaPendente = true;
      return ResultadoLimpezaNotificacoes.falhaPendente;
    } catch (_) {
      // Mantém registros residuais no SQLite + limpezaPendente = true para
      // recuperação garantida após reinicialização ou próxima reconciliação.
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
  });

  final String lembreteId;
  final EstagioNotificacao estagio;
  final DateTime quando;
}

/// Coordenador de notificações locais de lembretes (L3).
///
/// - Usa autorização persistente verificável na camada Android (conta ativa,
///   geração da sessão e validade do lembrete).
/// - Emite exclusivamente notificações genéricas ("Você tem um lembrete. Abra o
///   MeusVeiculos para consultar."), sem dados sensíveis do veículo ou conta.
/// - Nunca considera um aviso entregue apenas porque o horário previsto passou:
///   exige confirmação real de entrega da camada nativa/agendador.
/// - Garante IDs únicos, persistentes e limitados ao intervalo positivo de
///   31 bits (`1..2147483647`), sem colisões ou reutilização insegura.
/// - Trata concorrência entre alarmes inexatos por data e disparos por odômetro.
/// - Preserva notificações entregues que continuam pertinentes.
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

  bool _reconstrucaoPendente = false;

  BancoLocal get _banco => _lembretes.registros.banco;

  String get escopoConta => escopoContaNotificacao(
    _lembretes.registros.veiculos.issuer,
    _lembretes.registros.veiculos.subject,
  );

  CoordenadorSessaoNotificacoes get coordenador => _coordenador;
  bool get reconstrucaoPendente => _reconstrucaoPendente;

  /// Consulta diretamente no banco Drift se há reconstrução pós-restauração
  /// pendente (`geracaoRestauracao > geracaoReconciliada`).
  Future<bool> possuiReconstrucaoPendente() async {
    final estadoEscopo = await _banco.lerEstadoNotificacoesEscopo(escopoConta);
    final pendente =
        estadoEscopo.geracaoRestauracao > estadoEscopo.geracaoReconciliada;
    _reconstrucaoPendente = pendente;
    return pendente;
  }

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
  ///
  /// Retorna `true` somente quando alarmes/notificações foram cancelados, a
  /// emissão nativa foi limpa e as alocações locais removidas. Em qualquer falha
  /// as alocações permanecem persistidas (referência de recuperação) e são
  /// retomadas por [reconciliarTodas] ou por nova chamada (idempotente).
  Future<bool> cancelarParaLembrete(String lembreteId) async {
    final ok = await _coordenador.executar<bool>(
      _banco,
      escopoConta,
      _agendador,
      (aindaValido, geracao, escopoNativo) =>
          _cancelarELimparLembrete(lembreteId, escopoNativo),
    );
    return ok ?? false;
  }

  /// Reagenda as notificações por data de um lembrete (criação ou edição),
  /// cancelando apenas notificações obsoletas, preservando entregas ainda
  /// pertinentes e respeitando o controle persistente de emissão por estágio.
  Future<void> agendarParaLembrete(
    Lembrete lembrete, {
    String? nomeVeiculo,
  }) async {
    await _coordenador.executar(_banco, escopoConta, _agendador, (
      aindaValido,
      geracao,
      escopoNativo,
    ) async {
      try {
        if (lembrete.concluido) {
          await _cancelarELimparLembrete(lembrete.id, escopoNativo);
          return;
        }
        final sync = await _sincronizarEstadoEEntregas(
          aindaValido,
          escopoNativo,
        );
        if (!aindaValido()) return;

        // Recarrega o lembrete após sincronizar entregas confirmadas.
        final atualizado =
            await _lembretes.buscarPorId(lembrete.id) ?? lembrete;
        final fusoIana = await _obterFusoAtual();
        if (!aindaValido()) return;
        final agora = _agora();
        final odometroAtual = atualizado.odometroAlvoKm == null
            ? null
            : await _lembretes.registros.odometroAtual(atualizado.veiculoId);
        if (!aindaValido()) return;

        await _reconciliarLembreteData(
          atualizado,
          odometroAtual: odometroAtual,
          agora: agora,
          fusoIana: fusoIana,
          geracaoSessao: geracao,
          escopoNativo: escopoNativo,
          estadoAgendador: sync.estado,
          aindaValido: aindaValido,
        );
      } catch (_) {
        // Tolerante a falhas de plataforma.
      }
    });
  }

  /// Reavalia os lembretes por odômetro de um veículo após atualização de
  /// leituras (avulsa, abastecimento, manutenção ou desfazer), sincronizando
  /// primeiro entregas confirmadas pela camada nativa para tratar concorrência
  /// com alarmes inexatos atrasados.
  Future<void> reavaliarPorOdometro(
    String veiculoId, {
    String? nomeVeiculo,
  }) async {
    await _coordenador.executar(_banco, escopoConta, _agendador, (
      aindaValido,
      geracao,
      escopoNativo,
    ) async {
      try {
        await _sincronizarEstadoEEntregas(aindaValido, escopoNativo);
        if (!aindaValido()) return;
        // Falha recuperável: o estado persistido (alocação, emissão ausente)
        // permite nova tentativa na próxima reavaliação/reconciliação.
        await _reavaliarPorOdometroInterno(
          veiculoId,
          geracaoSessao: geracao,
          escopoNativo: escopoNativo,
          aindaValido: aindaValido,
        );
      } catch (_) {
        // Tolerante a falhas de plataforma/persistência.
      }
    });
  }

  /// Reconstrói os identificadores locais de notificações após restauração de
  /// backup: garante o marcador transacional no banco Drift (caso não tenha
  /// sido gravado previamente na transação de restauração), cancela alocações
  /// antigas do escopo atual e reconcilia tudo a partir do estado restaurado.
  /// Mantém o marcador persistido no Drift enquanto qualquer etapa falhar.
  Future<void> reconstruirAposRestauracao() async {
    final estadoEscopo = await _banco.lerEstadoNotificacoesEscopo(escopoConta);
    if (estadoEscopo.geracaoRestauracao <= estadoEscopo.geracaoReconciliada) {
      await _banco.registrarRestauracaoPendenteNotificacoes(escopoConta);
    }
    _reconstrucaoPendente = true;
    await reconciliarTodas();
  }

  /// Reconcilia individualmente todos os lembretes ativos do escopo atual
  /// (inicialização, retorno ao primeiro plano, mudança de fuso/relógio e
  /// pós-restauração de backup), recuperando limpezas pendentes, sincronizando
  /// publicações confirmadas e preservando notificações entregues ainda pertinentes.
  Future<void> reconciliarTodas() async {
    final estadoInicial = await _banco.lerEstadoNotificacoesEscopo(escopoConta);
    final pendenciaInicial =
        estadoInicial.geracaoRestauracao > estadoInicial.geracaoReconciliada;
    _reconstrucaoPendente = pendenciaInicial;

    await _coordenador.executar(_banco, escopoConta, _agendador, (
      aindaValido,
      geracao,
      escopoNativo,
    ) async {
      try {
        // 1. Lê o marcador transacional mais recente no Drift.
        final estadoEscopo = await _banco.lerEstadoNotificacoesEscopo(
          escopoConta,
        );
        final precisaReconstruir =
            estadoEscopo.geracaoRestauracao > estadoEscopo.geracaoReconciliada;
        _reconstrucaoPendente = precisaReconstruir;

        // 2. Recupera eventual limpeza pendente persistida após falha/reinício.
        final limpezaOk = await _recuperarLimpezasPendentes(aindaValido);
        if (!aindaValido()) return;

        // 3. Se há reconstrução pós-restauração pendente, limpa alocações
        // antigas do escopo atual verificando retornos e exceções da camada nativa.
        if (precisaReconstruir) {
          final reconstruiu = await _limparAlocacoesParaReconstrucao(
            aindaValido,
            escopoNativo,
          );
          if (!aindaValido()) return;
          if (!reconstruiu) {
            // Mantém marcador no Drift para recuperação idempotente posterior.
            return;
          }
        }

        // 4. Sincroniza estado e entregas confirmadas pela camada nativa.
        final sync = await _sincronizarEstadoEEntregas(
          aindaValido,
          escopoNativo,
        );
        if (!aindaValido()) return;
        final estado = sync.estado;
        var houveFalhaReconciliacao = !limpezaOk || !sync.ok;

        final fusoIana = await _obterFusoAtual();
        if (!aindaValido()) return;

        final agora = _agora();
        final ativos = await _lembretes.listarTodosAtivos();
        if (!aindaValido()) return;
        final ativosPorId = {for (final l in ativos) l.id: l};

        // 5. Cancela alocações do escopo atual cujo lembrete não está mais ativo.
        // A linha local só é removida após cancelar E limpar a emissão nativa;
        // em falha ela permanece como referência de recuperação.
        final alocacoesEscopo = await (_banco.select(
          _banco.notificacoesLembretes,
        )..where((t) => t.escopoConta.equals(escopoConta))).get();
        final inativos = <String>{
          for (final a in alocacoesEscopo)
            if (!ativosPorId.containsKey(a.lembreteId)) a.lembreteId,
        };
        for (final lembreteId in inativos) {
          if (!aindaValido()) return;
          if (!await _cancelarELimparLembrete(lembreteId, escopoNativo)) {
            houveFalhaReconciliacao = true;
          }
        }

        // 6. Consulta odômetro atual (LIMIT 1) apenas para veículos com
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

        // 7. Reconcilia individualmente as notificações por data.
        for (final l in ativos) {
          if (!aindaValido()) return;
          final ok = await _reconciliarLembreteData(
            l,
            odometroAtual: odometroPorVeiculo[l.veiculoId],
            agora: agora,
            fusoIana: fusoIana,
            geracaoSessao: geracao,
            escopoNativo: escopoNativo,
            estadoAgendador: estado,
            aindaValido: aindaValido,
          );
          if (!ok) houveFalhaReconciliacao = true;
        }

        // 8. Reavalia critérios por odômetro (respeitando entregas reais).
        for (final veiculoId in veiculosComKm) {
          if (!aindaValido()) return;
          final okKm = await _reavaliarPorOdometroInterno(
            veiculoId,
            odometroPreCarregado: odometroPorVeiculo[veiculoId],
            geracaoSessao: geracao,
            escopoNativo: escopoNativo,
            aindaValido: aindaValido,
          );
          if (!okKm) houveFalhaReconciliacao = true;
        }

        // 9. Confirma a reconstrução no Drift SOMENTE quando todas as etapas
        // concluíram sem falhas nem retornos `false` da camada nativa.
        if (precisaReconstruir && !houveFalhaReconciliacao && aindaValido()) {
          await _banco.confirmarReconstrucaoNotificacoes(
            escopoConta,
            estadoEscopo.geracaoRestauracao,
          );
          final atualizado = await _banco.lerEstadoNotificacoesEscopo(
            escopoConta,
          );
          _reconstrucaoPendente =
              atualizado.geracaoRestauracao > atualizado.geracaoReconciliada;
        }
      } catch (_) {
        // Tolerante a falhas de plataforma; marcador no Drift permanece pendente.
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

  Future<bool> _recuperarLimpezasPendentes(bool Function() aindaValido) async {
    var tudoOk = true;
    try {
      final estado = await _agendador.obterEstado();
      if (!aindaValido()) return false;
      if (estado.limpezaPendente) {
        final ok = await _agendador.recuperarLimpezaPendente();
        if (ok) {
          _coordenador._limpezaPendente = false;
        } else {
          tudoOk = false;
        }
      }
    } catch (_) {
      tudoOk = false;
    }

    final outras =
        await (_banco.select(_banco.notificacoesLembretes)
              ..where((t) => t.escopoConta.equals(escopoConta).not()))
            .get();
    if (outras.isEmpty) return tudoOk;

    var houveFalha = false;
    for (final linha in outras) {
      if (!aindaValido()) return false;
      try {
        final cancelou = await _agendador.cancelar(linha.id);
        if (!cancelou) {
          houveFalha = true;
          continue;
        }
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
        _coordenador._limpezaPendente = false;
      } catch (_) {
        _coordenador._limpezaPendente = true;
        tudoOk = false;
      }
    } else if (!houveFalha) {
      _coordenador._limpezaPendente = false;
    }
    return tudoOk;
  }

  Future<bool> _limparAlocacoesParaReconstrucao(
    bool Function() aindaValido,
    String escopoNativo,
  ) async {
    final existentes =
        await (_banco.select(_banco.notificacoesLembretes)
              ..where((t) => t.escopoConta.equals(escopoConta)))
            .get();
    var houveFalha = false;
    for (final linha in existentes) {
      if (!aindaValido()) return false;
      try {
        final cancelou = await _agendador.cancelar(linha.id);
        if (!cancelou) {
          houveFalha = true;
          continue;
        }
        final limpou = await _agendador.limparEmissao(
          escopoConta: escopoNativo,
          lembreteId: linha.lembreteId,
        );
        if (!limpou) {
          houveFalha = true;
          continue;
        }
        await (_banco.delete(
          _banco.notificacoesLembretes,
        )..where((t) => t.id.equals(linha.id))).go();
      } catch (_) {
        houveFalha = true;
      }
    }
    return !houveFalha;
  }

  /// Consulta entregas efetivamente confirmadas pela camada nativa e persiste
  /// `entregueEm` em `notificacoes_lembretes` + `notificado*Em` em `lembretes`.
  Future<({EstadoAgendador estado, bool ok})> _sincronizarEstadoEEntregas(
    bool Function() aindaValido,
    String escopoNativo,
  ) async {
    EstadoAgendador estado;
    try {
      estado = await _agendador.obterEstado();
    } catch (_) {
      return (
        estado: EstadoAgendador(
          escopoAtivo: escopoNativo,
          geracaoSessao: _coordenador.geracao,
          autorizado: _coordenador.autorizado,
          limpezaPendente: _coordenador.limpezaPendente,
        ),
        ok: false,
      );
    }
    if (!aindaValido()) return (estado: estado, ok: false);

    for (final entrega in estado.entregasConfirmadas) {
      if (!aindaValido()) break;
      if (entrega.escopoConta != escopoNativo) continue;

      final linha =
          await (_banco.select(_banco.notificacoesLembretes)
                ..where((t) => t.id.equals(entrega.id)))
              .getSingleOrNull();
      final lembrete = await _lembretes.buscarPorId(entrega.lembreteId);
      // Publicação de critérios antigos (revisão anterior do lembrete): não
      // pertence à revisão atual e não pode marcá-la como notificada. A alocação
      // obsoleta é descartada (cancelar + limpar) pela reconciliação.
      if (linha != null &&
          lembrete != null &&
          _obsoleta(linha, assinaturaCriterios(lembrete))) {
        continue;
      }
      if (linha != null && linha.entregueEm == null) {
        await (_banco.update(_banco.notificacoesLembretes)
              ..where((t) => t.id.equals(entrega.id)))
            .write(
              NotificacoesLembretesCompanion(
                entregueEm: Value(_segundos(entrega.entregueEm)),
              ),
            );
      }

      // Persiste controle de emissão no lembrete para o estágio confirmado.
      if (lembrete == null || lembrete.concluido) continue;
      if (entrega.estagio == EstagioNotificacao.vencido &&
          lembrete.notificadoVencidoEm == null) {
        await _lembretes.marcarNotificado(
          lembrete.id,
          vencidoEm: entrega.entregueEm,
        );
      } else if (entrega.estagio == EstagioNotificacao.proximo &&
          lembrete.notificadoProximoEm == null) {
        await _lembretes.marcarNotificado(
          lembrete.id,
          proximoEm: entrega.entregueEm,
        );
      }
    }
    return (estado: estado, ok: true);
  }

  Future<bool> _reconciliarLembreteData(
    Lembrete lembrete, {
    required int? odometroAtual,
    required DateTime agora,
    required String fusoIana,
    required int geracaoSessao,
    required String escopoNativo,
    required EstadoAgendador estadoAgendador,
    required bool Function() aindaValido,
  }) async {
    final offsetMinutos = agora.timeZoneOffset.inMinutes;
    final assinatura = assinaturaCriterios(lembrete);
    var tudoOk = await _descartarAlocacoesObsoletas(
      lembrete,
      escopoNativo,
      estadoAgendador,
    );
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

    if (quandoVencimento != null &&
        !kmVenceu &&
        lembrete.notificadoVencidoEm == null &&
        quandoVencimento.isAfter(agora)) {
      desejados[EstagioNotificacao.vencido] = _AgendamentoDesejado(
        lembreteId: lembrete.id,
        estagio: EstagioNotificacao.vencido,
        quando: quandoVencimento,
      );
    }

    if (quandoAntecedencia != null &&
        !kmVenceu &&
        !kmProximo &&
        lembrete.notificadoProximoEm == null &&
        lembrete.notificadoVencidoEm == null &&
        quandoAntecedencia.isAfter(agora)) {
      desejados[EstagioNotificacao.proximo] = _AgendamentoDesejado(
        lembreteId: lembrete.id,
        estagio: EstagioNotificacao.proximo,
        quando: quandoAntecedencia,
      );
    }

    final avaliacao = avaliarLembrete(
      lembrete,
      hoje: agora,
      odometroAtualKm: odometroAtual,
    );

    final porChave = <(String, String), NotificacaoLembreteLinha>{
      for (final a in alocacoes) (a.criterio, a.estagio): a,
    };

    // Verifica alocações de odômetro: preserva se entregue e ainda pertinente;
    // cancela e limpa emissão nativa se deixou de ser pertinente.
    for (final a in alocacoes) {
      if (!aindaValido()) return false;
      if (a.criterio != CriterioNotificacao.odometro.name) continue;
      if (_obsoleta(a, assinatura)) {
        tudoOk = false; // descarte pendente: recuperado na próxima reconciliação
        continue;
      }
      final estagio = EstagioNotificacao.values.byName(a.estagio);
      final pertinente = _entregueAindaPertinente(
        estagio: estagio,
        avaliacao: avaliacao,
        lembrete: lembrete,
      );
      if (!pertinente) {
        final removeu = await _cancelarLimparERemoverAlocacao(
          a.id,
          escopoNativo: escopoNativo,
          lembreteId: lembrete.id,
          estagio: estagio,
        );
        if (!removeu) tudoOk = false;
      }
    }

    for (final estagio in EstagioNotificacao.values) {
      if (!aindaValido()) return false;
      final existente = porChave[(CriterioNotificacao.data.name, estagio.name)];
      final desejado = desejados[estagio];
      if (existente != null && _obsoleta(existente, assinatura)) {
        tudoOk = false; // descarte pendente: recuperado na próxima reconciliação
        continue;
      }
      final jaEmitidoEstagio = estagio == EstagioNotificacao.vencido
          ? lembrete.notificadoVencidoEm != null
          : lembrete.notificadoProximoEm != null ||
              lembrete.notificadoVencidoEm != null;

      if (desejado == null) {
        if (existente != null) {
          // 1. Se houve entrega REAL confirmada, preserva enquanto pertinente.
          if (existente.entregueEm != null) {
            final pertinente = _entregueAindaPertinente(
              estagio: estagio,
              avaliacao: avaliacao,
              lembrete: lembrete,
            );
            if (!pertinente) {
              final removeu = await _cancelarLimparERemoverAlocacao(
                existente.id,
                escopoNativo: escopoNativo,
                lembreteId: lembrete.id,
                estagio: estagio,
              );
              if (!removeu) tudoOk = false;
            }
            continue;
          }

          // 2. NÃO houve confirmação de entrega: nunca presumir entregue apenas
          // porque `agendadaPara <= agora`!
          // Se o estágio já foi emitido por outro critério (ex.: odômetro) ou
          // não é mais pertinente, cancela o alarme pendente/atrasado.
          final pendenteNoAgendador = estadoAgendador.agendadosPendentesIds
              .contains(existente.id);
          final pertinente = _entregueAindaPertinente(
            estagio: estagio,
            avaliacao: avaliacao,
            lembrete: lembrete,
          );
          if (jaEmitidoEstagio || !pertinente || !pendenteNoAgendador) {
            final cancelou = await _cancelarERemoverAlocacao(existente.id);
            if (!cancelou) tudoOk = false;
          }
          // Caso contrário: alarme inexato atrasado ainda pendente no Android e
          // pertinente — preserva sem cancelar e sem marcar entregue!
        }
        continue;
      }

      // Existe um agendamento futuro desejado.
      // Se já existe agendamento idêntico pendente no agendador (não entregue),
      // preserva sem cancelar nem reagendar.
      if (existente != null &&
          existente.entregueEm == null &&
          estadoAgendador.agendadosPendentesIds.contains(existente.id) &&
          existente.agendadaPara == _segundos(desejado.quando) &&
          existente.fusoHorario == fusoIana &&
          existente.offsetMinutos == offsetMinutos &&
          existente.titulo == tituloNotificacaoGenerica &&
          existente.corpo == corpoNotificacaoGenerica) {
        continue;
      }

      // Se a notificação anterior deste estágio havia sido entregue mas agora o
      // lembrete foi remarcado para o futuro, limpa a emissão antiga antes de
      // reagendar.
      if (existente != null && existente.entregueEm != null) {
        var limpou = false;
        try {
          limpou = await _agendador.limparEmissao(
            escopoConta: escopoNativo,
            lembreteId: lembrete.id,
            estagio: estagio,
          );
        } catch (_) {
          limpou = false;
        }
        if (!limpou) {
          tudoOk = false;
          continue;
        }
      }

      final id = existente?.id ??
          await _alocarIdPersistente(
            lembreteId: lembrete.id,
            criterio: CriterioNotificacao.data,
            estagio: estagio,
            assinatura: assinatura,
            idsReservadosNoAgendador: estadoAgendador.agendadosPendentesIds,
          );
      if (!aindaValido()) return false;

      if (existente != null) {
        var cancelouAnterior = false;
        try {
          cancelouAnterior = await _agendador.cancelar(id);
        } catch (_) {
          cancelouAnterior = false;
        }
        if (!cancelouAnterior) {
          tudoOk = false;
          continue;
        }
      }
      if (!aindaValido()) return false;

      try {
        final agendou = await _agendador.agendar(
          id: id,
          escopoConta: escopoNativo,
          geracaoSessao: geracaoSessao,
          lembreteId: lembrete.id,
          estagio: estagio,
          quando: desejado.quando,
          fusoIana: fusoIana,
          titulo: tituloNotificacaoGenerica,
          corpo: corpoNotificacaoGenerica,
        );
        if (!agendou) {
          tudoOk = false;
          continue;
        }
        await (_banco.update(
          _banco.notificacoesLembretes,
        )..where((t) => t.id.equals(id))).write(
          NotificacoesLembretesCompanion(
            assinaturaCriterios: Value(assinatura),
            agendadaPara: Value(_segundos(desejado.quando)),
            fusoHorario: Value(fusoIana),
            offsetMinutos: Value(offsetMinutos),
            titulo: const Value(tituloNotificacaoGenerica),
            corpo: const Value(corpoNotificacaoGenerica),
            entregueEm: const Value(null),
          ),
        );
      } catch (_) {
        tudoOk = false;
      }
    }
    return tudoOk;
  }

  Future<bool> _reavaliarPorOdometroInterno(
    String veiculoId, {
    int? odometroPreCarregado,
    required int geracaoSessao,
    required String escopoNativo,
    required bool Function() aindaValido,
  }) async {
    try {
      final odometroAtual =
          odometroPreCarregado ??
          await _lembretes.registros.odometroAtual(veiculoId);
      if (odometroAtual == null || !aindaValido()) return true;
      final ativos = await _lembretes.listarAtivos(veiculoId);
      if (ativos.isEmpty || !aindaValido()) return true;

      final agora = _agora();
      var tudoOk = true;
      final estado = await _agendador.obterEstado();

      for (final lembrete in ativos) {
        if (!aindaValido()) return false;
        final alvoKm = lembrete.odometroAlvoKm;
        if (alvoKm == null) continue;
        final kmRestantes = alvoKm - odometroAtual;

        // Não presume entrega por data pelo relógio! Usa apenas emissão
        // persistida/confirmada (`notificadoVencidoEm` / `notificadoProximoEm`),
        // previamente sincronizada com a camada nativa.
        EstagioNotificacao? estagio;
        if (kmRestantes <= 0) {
          if (lembrete.notificadoVencidoEm == null) {
            estagio = EstagioNotificacao.vencido;
          }
        } else if (lembrete.antecedenciaKm != null &&
            kmRestantes <= lembrete.antecedenciaKm! &&
            lembrete.notificadoProximoEm == null &&
            lembrete.notificadoVencidoEm == null) {
          estagio = EstagioNotificacao.proximo;
        }
        if (estagio == null) continue;

        // Antes de publicar, descarta alocações/publicações de critérios antigos
        // (revisão anterior) que bloqueariam o estágio atual.
        if (!await _descartarAlocacoesObsoletas(
          lembrete,
          escopoNativo,
          estado,
        )) {
          tudoOk = false;
          continue;
        }

        // Falha de um lembrete não impede os demais, mas sempre invalida o
        // resultado para que a reconstrução pós-restauração não seja confirmada.
        try {
          final ok = await _publicarPorOdometro(
            lembrete,
            estagio,
            agora: agora,
            geracaoSessao: geracaoSessao,
            escopoNativo: escopoNativo,
            aindaValido: aindaValido,
          );
          if (!ok) tudoOk = false;
        } catch (_) {
          tudoOk = false;
        }
      }
      return tudoOk;
    } catch (_) {
      // Tolerante a falhas de plataforma ou permissão negada, mas sinaliza
      // falha para não concluir reconstrução pendente indevidamente.
      return false;
    }
  }

  /// Publica imediatamente o estágio [estagio] por odômetro e registra a
  /// emissão. Retorna `false` em qualquer falha recuperável: permissão
  /// indisponível, sessão inválida, falha operacional, emissão registrada sem
  /// publicação vigente correspondente, sessão invalidada ou cancelamento
  /// incompleto dos alarmes por data redundantes. Nunca marca o lembrete como
  /// notificado sem uma publicação vigente confirmada; a alocação criada
  /// permanece para a próxima tentativa.
  Future<bool> _publicarPorOdometro(
    Lembrete lembrete,
    EstagioNotificacao estagio, {
    required DateTime agora,
    required int geracaoSessao,
    required String escopoNativo,
    required bool Function() aindaValido,
  }) async {
    final assinatura = assinaturaCriterios(lembrete);
    final id = await _obterOuAlocarId(
      lembreteId: lembrete.id,
      criterio: CriterioNotificacao.odometro,
      estagio: estagio,
      assinatura: assinatura,
    );
    if (!aindaValido()) return false;
    final resultado = await _agendador.exibirAgora(
      id: id,
      escopoConta: escopoNativo,
      geracaoSessao: geracaoSessao,
      lembreteId: lembrete.id,
      estagio: estagio,
      titulo: tituloNotificacaoGenerica,
      corpo: corpoNotificacaoGenerica,
    );
    if (!aindaValido()) return false;
    switch (resultado) {
      case ResultadoExibicao.publicada:
        return _registrarPublicacaoPorOdometro(
          lembrete,
          estagio,
          quando: agora,
          idLinha: id,
          assinatura: assinatura,
        );
      case ResultadoExibicao.jaRegistrada:
        // Só é sucesso se existir publicação VIGENTE (revisão atual) do estágio;
        // caso contrário a marcação é órfã/obsoleta: limpa e tenta de novo depois.
        final estado = await _agendador.obterEstado();
        final vigente = (await _entregasVigentes(
          lembrete,
          estado,
          escopoNativo,
        )).where((e) => e.estagio == estagio).firstOrNull;
        if (vigente != null) {
          return _registrarPublicacaoPorOdometro(
            lembrete,
            estagio,
            quando: vigente.entregueEm,
            idLinha: vigente.id,
            assinatura: assinatura,
          );
        }
        await _agendador.limparEmissao(
          escopoConta: escopoNativo,
          lembreteId: lembrete.id,
          estagio: estagio,
        );
        return false;
      case ResultadoExibicao.semPermissao:
      case ResultadoExibicao.sessaoInvalida:
      case ResultadoExibicao.falha:
        return false;
    }
  }

  /// Persiste a publicação confirmada (linha + `notificado*`) e cancela alarmes
  /// por data redundantes. Na antecedência preserva o vencimento futuro.
  Future<bool> _registrarPublicacaoPorOdometro(
    Lembrete lembrete,
    EstagioNotificacao estagio, {
    required DateTime quando,
    required int idLinha,
    required String assinatura,
  }) async {
    await (_banco.update(
      _banco.notificacoesLembretes,
    )..where((t) => t.id.equals(idLinha))).write(
      NotificacoesLembretesCompanion(
        assinaturaCriterios: Value(assinatura),
        titulo: const Value(tituloNotificacaoGenerica),
        corpo: const Value(corpoNotificacaoGenerica),
        entregueEm: Value(_segundos(quando)),
      ),
    );
    if (estagio == EstagioNotificacao.vencido) {
      await _lembretes.marcarNotificado(lembrete.id, vencidoEm: quando);
    } else {
      await _lembretes.marcarNotificado(lembrete.id, proximoEm: quando);
    }
    var ok = await _cancelarAlocacaoEspecifica(
      lembrete.id,
      CriterioNotificacao.data,
      EstagioNotificacao.proximo,
    );
    if (estagio == EstagioNotificacao.vencido &&
        !await _cancelarAlocacaoEspecifica(
          lembrete.id,
          CriterioNotificacao.data,
          EstagioNotificacao.vencido,
        )) {
      ok = false;
    }
    return ok;
  }

  /// Alocação criada para critérios diferentes dos vigentes do lembrete.
  /// Linhas legadas sem assinatura são tratadas como compatíveis.
  bool _obsoleta(NotificacaoLembreteLinha linha, String assinatura) =>
      linha.assinaturaCriterios != null &&
      linha.assinaturaCriterios != assinatura;

  /// Entregas confirmadas do lembrete que pertencem à revisão atual dos
  /// critérios (linha vigente, legada ou inexistente).
  Future<List<EntregaConfirmada>> _entregasVigentes(
    Lembrete lembrete,
    EstadoAgendador estado,
    String escopoNativo,
  ) async {
    final assinatura = assinaturaCriterios(lembrete);
    final vigentes = <EntregaConfirmada>[];
    for (final e in estado.entregasConfirmadas) {
      if (e.escopoConta != escopoNativo || e.lembreteId != lembrete.id) continue;
      final linha = await (_banco.select(
        _banco.notificacoesLembretes,
      )..where((t) => t.id.equals(e.id))).getSingleOrNull();
      if (linha == null || !_obsoleta(linha, assinatura)) vigentes.add(e);
    }
    return vigentes;
  }

  /// Descarta alocações de revisões anteriores dos critérios: cancela o alarme/
  /// notificação, limpa a marcação nativa do estágio (exceto se existir
  /// publicação vigente do mesmo estágio, que é preservada para evitar
  /// duplicata) e só então remove a linha. Em falha a linha permanece como
  /// referência e a operação é repetida (idempotente) na próxima reconciliação.
  Future<bool> _descartarAlocacoesObsoletas(
    Lembrete lembrete,
    String escopoNativo,
    EstadoAgendador estado,
  ) async {
    final assinatura = assinaturaCriterios(lembrete);
    final linhas =
        await (_banco.select(_banco.notificacoesLembretes)..where(
              (t) =>
                  t.escopoConta.equals(escopoConta) &
                  t.lembreteId.equals(lembrete.id),
            ))
            .get();
    final obsoletas = linhas.where((l) => _obsoleta(l, assinatura)).toList();
    if (obsoletas.isEmpty) return true;
    final estagiosVigentes = {
      for (final e in await _entregasVigentes(lembrete, estado, escopoNativo))
        e.estagio,
    };
    var ok = true;
    for (final linha in obsoletas) {
      final estagio = EstagioNotificacao.values.byName(linha.estagio);
      final removeu = estagiosVigentes.contains(estagio)
          ? await _cancelarERemoverAlocacao(linha.id)
          : await _cancelarLimparERemoverAlocacao(
              linha.id,
              escopoNativo: escopoNativo,
              lembreteId: lembrete.id,
              estagio: estagio,
            );
      if (!removeu) ok = false;
    }
    return ok;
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
    required String assinatura,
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
    if (existente != null && idNotificacaoAndroidValido(existente.id)) {
      if (_obsoleta(existente, assinatura)) {
        throw StateError('Alocação de critérios obsoletos ainda não descartada.');
      }
      if (existente.assinaturaCriterios == null) {
        await (_banco.update(_banco.notificacoesLembretes)
              ..where((t) => t.id.equals(existente.id)))
            .write(NotificacoesLembretesCompanion(
          assinaturaCriterios: Value(assinatura),
        ));
      }
      return existente.id;
    }
    if (existente != null) {
      await (_banco.delete(
        _banco.notificacoesLembretes,
      )..where((t) => t.id.equals(existente.id))).go();
    }
    return _alocarIdPersistente(
      lembreteId: lembreteId,
      criterio: criterio,
      estagio: estagio,
      assinatura: assinatura,
    );
  }

  /// Aloca um identificador único, persistente e garantidamente dentro do
  /// intervalo positivo de 31 bits do Android (`1..2147483647`), sem colisões
  /// nem truncamento inseguro.
  Future<int> _alocarIdPersistente({
    required String lembreteId,
    required CriterioNotificacao criterio,
    required EstagioNotificacao estagio,
    required String assinatura,
    Set<int> idsReservadosNoAgendador = const {},
  }) async {
    final idGerado = await _banco
        .into(_banco.notificacoesLembretes)
        .insert(
          NotificacoesLembretesCompanion.insert(
            escopoConta: escopoConta,
            lembreteId: lembreteId,
            criterio: criterio.name,
            estagio: estagio.name,
            assinaturaCriterios: Value(assinatura),
          ),
        );
    if (idNotificacaoAndroidValido(idGerado) &&
        !idsReservadosNoAgendador.contains(idGerado)) {
      return idGerado;
    }

    // Sequência excedeu 31 bits (ou conflita com ID reservado no agendador):
    // remove a linha fora do limite e busca um slot livre seguro sem truncar.
    await (_banco.delete(
      _banco.notificacoesLembretes,
    )..where((t) => t.id.equals(idGerado))).go();

    final linhas = await _banco.select(_banco.notificacoesLembretes).get();
    final usados = <int>{
      for (final l in linhas) l.id,
      ...idsReservadosNoAgendador,
    };

    var candidato = 1;
    while (candidato <= maxIdNotificacaoAndroid && usados.contains(candidato)) {
      candidato++;
    }
    if (candidato > maxIdNotificacaoAndroid) {
      throw StateError(
        'Espaço de identificadores positivos de 31 bits esgotado.',
      );
    }
    await _banco
        .into(_banco.notificacoesLembretes)
        .insert(
          NotificacoesLembretesCompanion(
            id: Value(candidato),
            escopoConta: Value(escopoConta),
            lembreteId: Value(lembreteId),
            criterio: Value(criterio.name),
            estagio: Value(estagio.name),
            assinaturaCriterios: Value(assinatura),
          ),
        );
    return candidato;
  }

  /// Cancela alarmes/notificações de TODAS as alocações do lembrete, limpa a
  /// emissão nativa e só então remove as linhas locais. Se qualquer etapa falhar
  /// (retorno `false` ou exceção) todas as linhas permanecem persistidas como
  /// referência de recuperação; repetir é idempotente.
  Future<bool> _cancelarELimparLembrete(
    String lembreteId,
    String escopoNativo,
  ) async {
    try {
      final linhas =
          await (_banco.select(_banco.notificacoesLembretes)..where(
                (t) =>
                    t.escopoConta.equals(escopoConta) &
                    t.lembreteId.equals(lembreteId),
              ))
              .get();
      var cancelouTodas = true;
      for (final linha in linhas) {
        try {
          if (!await _agendador.cancelar(linha.id)) cancelouTodas = false;
        } catch (_) {
          cancelouTodas = false;
        }
      }
      if (!cancelouTodas) return false;
      final limpou = await _agendador.limparEmissao(
        escopoConta: escopoNativo,
        lembreteId: lembreteId,
      );
      if (!limpou) return false;
      for (final linha in linhas) {
        await (_banco.delete(
          _banco.notificacoesLembretes,
        )..where((t) => t.id.equals(linha.id))).go();
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _cancelarAlocacaoEspecifica(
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
    if (linha == null) return true;
    return _cancelarERemoverAlocacao(linha.id);
  }

  /// Cancela a alocação, limpa a emissão nativa do estágio e SÓ ENTÃO remove a
  /// linha local. A linha é a referência de recuperação: em falha de
  /// cancelamento ou de limpeza ela permanece e a próxima reconciliação repete
  /// (idempotente) a operação.
  Future<bool> _cancelarLimparERemoverAlocacao(
    int id, {
    required String escopoNativo,
    required String lembreteId,
    required EstagioNotificacao estagio,
  }) async {
    try {
      if (!await _agendador.cancelar(id)) return false;
      final limpou = await _agendador.limparEmissao(
        escopoConta: escopoNativo,
        lembreteId: lembreteId,
        estagio: estagio,
      );
      if (!limpou) return false;
      await (_banco.delete(
        _banco.notificacoesLembretes,
      )..where((t) => t.id.equals(id))).go();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Cancela apenas alarme/notificação e remove a linha (sem limpar emissão):
  /// usado para alarmes por data redundantes/obsoletos cuja emissão nativa, se
  /// existir, pertence a outra alocação do mesmo estágio.
  Future<bool> _cancelarERemoverAlocacao(int id) async {
    try {
      final cancelou = await _agendador.cancelar(id);
      if (!cancelou) return false;
      await (_banco.delete(
        _banco.notificacoesLembretes,
      )..where((t) => t.id.equals(id))).go();
      return true;
    } catch (_) {
      // Mantém a alocação no banco se o cancelamento falhar para permitir nova
      // tentativa na próxima reconciliação ou encerramento de sessão.
      return false;
    }
  }

  static DateTime _segundos(DateTime d) =>
      DateTime.fromMillisecondsSinceEpoch(d.millisecondsSinceEpoch ~/ 1000 * 1000);
}
