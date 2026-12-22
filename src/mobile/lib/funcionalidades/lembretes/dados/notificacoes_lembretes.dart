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
enum ResultadoLimpezaNotificacoes { limpo, limpoPorFallback, falhaPendente }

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
    this.revisao = 0,
  });

  final int id;
  final String escopoConta;
  final String lembreteId;
  final CriterioNotificacao criterio;
  final EstagioNotificacao estagio;
  final DateTime entregueEm;

  /// Revisão dos critérios (`lembretes.revisao_criterios`) sob a qual a entrega
  /// foi autorizada. `0` = formato anterior: nunca equivale a uma revisão vigente.
  final int revisao;
}

/// Intenção durável de publicar: a notificação pode ter sido exibida sem que a
/// confirmação durável tenha sido gravada. Resolvida na recuperação.
class IntencaoPendente {
  const IntencaoPendente({
    required this.id,
    required this.escopoConta,
    required this.lembreteId,
    required this.criterio,
    required this.estagio,
    required this.revisao,
  });

  final int id;
  final String escopoConta;
  final String lembreteId;
  final CriterioNotificacao criterio;
  final EstagioNotificacao estagio;
  final int revisao;
}

/// Espelho nativo da autorização de revisão de um lembrete. [pendente] != 0
/// indica transição (edição) em andamento ou interrompida.
class AutorizacaoNativa {
  const AutorizacaoNativa({
    required this.lembreteId,
    required this.revisao,
    required this.pendente,
  });

  final String lembreteId;
  final int revisao;
  final int pendente;
}

/// Resultado da resolução de uma intenção pendente.
enum ResultadoIntencao {
  promovida,
  republicada,
  descartada,
  inexistente,
  falha,
}

/// Resultado de uma operação do protocolo de restauração na camada nativa.
/// Somente [ok] é sucesso: token ausente/inválido, sessão de outra geração e
/// falhas de persistência NUNCA são interpretados como restauração resolvida.
enum ResultadoProtocoloRestauracao {
  ok,
  jaExistente,
  falhaPersistencia,
  sessaoInvalida,
  tokenInvalido,
  faseInvalida,
  inexistente,
  estadoIncerto,
}

/// Fase durável do bloqueio de restauração.
///
/// - [preparada]: bloqueado; Drift ainda não confirmado.
/// - [confirmada]: bloqueado; Drift confirmado e autorizações anteriores revogadas.
/// - [publicando]: publicação liberada; o registro permanece até a reconciliação
///   do Drift concluir.
enum FaseRestauracaoNativa { preparada, confirmada, publicando }

/// Diagnóstico do registro de restauração (sem dados pessoais). Serve apenas a
/// suporte/registro: não altera o comportamento (fail-closed) em nenhum caso.
enum DiagnosticoRestauracaoNativa {
  nenhuma,
  preparada,
  confirmada,
  publicando,

  /// O JSON do registro não pôde ser lido (metadado técnico corrompido).
  registroIlegivel,

  /// A entrada do escopo existe, mas não é um registro válido.
  entradaMalformada,

  /// Falha de gravação: a memória pode estar à frente do disco.
  divergenciaMemoriaDisco,

  /// `geracao_restauracao` do Drift diferente de `g`/`g + 1` (invariante
  /// violada por escritor externo ao protocolo).
  contadorInesperado,

  /// Resposta ausente ou desconhecida da camada nativa.
  desconhecido,
}

DiagnosticoRestauracaoNativa diagnosticoRestauracaoDeCodigo(Object? codigo) =>
    switch (codigo) {
      'nenhuma' => DiagnosticoRestauracaoNativa.nenhuma,
      'preparada' => DiagnosticoRestauracaoNativa.preparada,
      'confirmada' => DiagnosticoRestauracaoNativa.confirmada,
      'publicando' => DiagnosticoRestauracaoNativa.publicando,
      'registroIlegivel' => DiagnosticoRestauracaoNativa.registroIlegivel,
      'entradaMalformada' => DiagnosticoRestauracaoNativa.entradaMalformada,
      'divergenciaMemoriaDisco' =>
        DiagnosticoRestauracaoNativa.divergenciaMemoriaDisco,
      _ => DiagnosticoRestauracaoNativa.desconhecido,
    };

/// Registro durável de restauração do escopo (ausente = [token] nulo).
class EstadoRestauracaoNativa {
  const EstadoRestauracaoNativa({
    this.token,
    this.geracaoDrift,
    this.fase,
    this.incerto = false,
    this.diagnostico = DiagnosticoRestauracaoNativa.nenhuma,
  });

  final DiagnosticoRestauracaoNativa diagnostico;

  final String? token;

  /// `geracao_restauracao` do Drift lido ANTES do bloqueio.
  final int? geracaoDrift;
  final FaseRestauracaoNativa? fase;

  /// Registro ilegível ou divergência memória/disco: nada pode ser inferido.
  final bool incerto;

  bool get presente => token != null && fase != null && geracaoDrift != null;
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
    this.intencoesPendentes = const [],
    this.retidosIds = const {},
    this.esgotadosIds = const {},
    this.autorizacoes = const {},
    this.idsReservados = const {},
  });

  final String escopoAtivo;
  final int geracaoSessao;
  final bool autorizado;
  final bool limpezaPendente;
  final Set<int> agendadosPendentesIds;
  final List<EntregaConfirmada> entregasConfirmadas;
  final List<IntencaoPendente> intencoesPendentes;

  /// Alarmes disparados durante uma transição de revisão (retidos duravelmente).
  final Set<int> retidosIds;

  /// Alarmes cujas retentativas automáticas se esgotaram (referência preservada).
  final Set<int> esgotadosIds;
  final Map<String, AutorizacaoNativa> autorizacoes;

  /// Todo identificador conhecido pela camada nativa (nunca pode ser realocado).
  final Set<int> idsReservados;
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
tz.Location resolverLocalizacaoFuso(String? fusoIana, {Duration? offsetAtual}) {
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

  /// O Android aceitou a publicação, mas a confirmação DURÁVEL falhou. Nunca é
  /// sucesso durável: a intenção persiste e é resolvida na recuperação.
  publicadaNaoConfirmada,

  /// A revisão dos critérios informada não é a autorizada (edição em curso ou
  /// já superada).
  revisaoObsoleta,

  /// Restauração de backup pendente para o escopo: nenhuma publicação até a
  /// liberação do bloqueio. Falha recuperável (nunca entrega confirmada).
  restauracaoPendente,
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
  invalidarSessao({String? escopoAnterior, String? proximoEscopo});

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
    required int revisao,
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
    required int revisao,
  });

  /// Cancela o alarme e a notificação associados a [id].
  /// Retorna `true` somente se a camada nativa confirmou a remoção sem falhas.
  Future<bool> cancelar(int id);

  /// Cancela todos os alarmes e notificações. Retorna `true` SOMENTE se nenhum
  /// cancelamento individual falhou, `cancelAll` concluiu e as pendências foram
  /// persistidas; `false` (cancelamento parcial) preserva as referências.
  Future<bool> cancelarTodas();

  /// Limpa a marcação nativa de emissão quando um lembrete volta a ficar em dia,
  /// é concluído ou excluído. Com [revisao] limpa SOMENTE a emissão dessa
  /// revisão. Retorna `true` somente se persistido com sucesso.
  Future<bool> limparEmissao({
    required String escopoConta,
    required String lembreteId,
    EstagioNotificacao? estagio,
    int? revisao,
  });

  /// N1: fecha durável e atomicamente a autorização do lembrete ANTES da edição
  /// no Drift. `false` = abortar a edição (nada foi alterado).
  Future<bool> iniciarTransicao({
    required String escopoConta,
    required String lembreteId,
    required int revisaoPendente,
  });

  /// N2/rollback/recuperação: define a revisão autorizada ([revisao] > 0) ou
  /// revoga a autorização ([revisao] <= 0). Rearma alarmes retidos da revisão
  /// vigente e descarta registros/intenções de outras revisões.
  Future<bool> autorizarRevisao({
    required String escopoConta,
    required String lembreteId,
    required int revisao,
  });

  /// Substitui as autorizações do escopo pelo mapa do Drift (fonte de verdade).
  Future<bool> sincronizarAutorizacoes({
    required String escopoConta,
    required Map<String, int> vigentes,
  });

  /// Resolve uma intenção pendente revalidando sessão, autorização e revisão
  /// antes de qualquer republicação.
  Future<ResultadoIntencao> resolverIntencao({
    required int id,
    required bool descartar,
  });

  /// Lê o estado persistente da camada nativa (sessão, limpeza pendente,
  /// agendamentos pendentes e publicações confirmadas).
  Future<EstadoAgendador> obterEstado();

  /// R1: persiste o bloqueio de restauração do escopo ANTES de qualquer
  /// alteração no Drift. Qualquer resultado diferente de `ok` aborta a restauração.
  Future<ResultadoProtocoloRestauracao> iniciarRestauracao({
    required String escopoConta,
    required int geracaoSessao,
    required String token,
    required int geracaoDrift,
  });

  /// R2: Drift confirmado; revoga as autorizações anteriores do escopo.
  Future<ResultadoProtocoloRestauracao> confirmarRestauracao({
    required String escopoConta,
    required int geracaoSessao,
    required String token,
  });

  /// Libera a publicação (autorizações vigentes já preparadas). O registro
  /// permanece até [finalizarRestauracao].
  Future<ResultadoProtocoloRestauracao> liberarRestauracao({
    required String escopoConta,
    required int geracaoSessao,
    required String token,
  });

  /// Remove o registro após a reconciliação do Drift concluir.
  Future<ResultadoProtocoloRestauracao> finalizarRestauracao({
    required String escopoConta,
    required int geracaoSessao,
    required String token,
  });

  /// Restauração NÃO confirmada no Drift: remove o bloqueio e recupera os
  /// alarmes legítimos retidos.
  Future<ResultadoProtocoloRestauracao> cancelarRestauracao({
    required String escopoConta,
    required int geracaoSessao,
    required String token,
  });

  /// Registro durável de restauração do escopo.
  Future<EstadoRestauracaoNativa> obterRestauracao(String escopoConta);

  /// Regrava o registro após divergência memória/disco. `true` só se persistiu.
  Future<bool> ressincronizarRestauracoes();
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
  invalidarSessao({String? escopoAnterior, String? proximoEscopo}) async {
    if (!_suportado) {
      return (resultado: ResultadoLimpezaNotificacoes.limpo, geracaoSessao: 0);
    }
    await inicializar();
    final resp = await _canal.invokeMapMethod<String, dynamic>(
      'invalidarSessao',
      {'escopoAnterior': escopoAnterior, 'proximoEscopo': proximoEscopo},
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
    required int revisao,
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
      'revisaoCriterios': revisao,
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
    required int revisao,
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
      'revisaoCriterios': revisao,
    });
    return switch (codigo) {
      'publicada' => ResultadoExibicao.publicada,
      'jaRegistrada' => ResultadoExibicao.jaRegistrada,
      'semPermissao' => ResultadoExibicao.semPermissao,
      'sessaoInvalida' => ResultadoExibicao.sessaoInvalida,
      'publicadaNaoConfirmada' => ResultadoExibicao.publicadaNaoConfirmada,
      'revisaoObsoleta' => ResultadoExibicao.revisaoObsoleta,
      'restauracaoPendente' => ResultadoExibicao.restauracaoPendente,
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
  Future<bool> cancelarTodas() async {
    if (!_suportado) return true;
    await inicializar();
    // Ausência de resposta nunca é sucesso.
    return (await _canal.invokeMethod<bool>('cancelarTodas')) ?? false;
  }

  @override
  Future<bool> limparEmissao({
    required String escopoConta,
    required String lembreteId,
    EstagioNotificacao? estagio,
    int? revisao,
  }) async {
    if (!_suportado) return true;
    await inicializar();
    return (await _canal.invokeMethod<bool>('limparEmissao', {
          'escopoConta': escopoConta,
          'lembreteId': lembreteId,
          'estagio': estagio?.name,
          'revisaoCriterios': revisao,
        })) ??
        false;
  }

  @override
  Future<bool> iniciarTransicao({
    required String escopoConta,
    required String lembreteId,
    required int revisaoPendente,
  }) async {
    if (!_suportado) return true;
    await inicializar();
    return (await _canal.invokeMethod<bool>('iniciarTransicao', {
          'escopoConta': escopoConta,
          'lembreteId': lembreteId,
          'revisaoPendente': revisaoPendente,
        })) ??
        false;
  }

  @override
  Future<bool> autorizarRevisao({
    required String escopoConta,
    required String lembreteId,
    required int revisao,
  }) async {
    if (!_suportado) return true;
    await inicializar();
    return (await _canal.invokeMethod<bool>('autorizarRevisao', {
          'escopoConta': escopoConta,
          'lembreteId': lembreteId,
          'revisao': revisao,
        })) ??
        false;
  }

  @override
  Future<bool> sincronizarAutorizacoes({
    required String escopoConta,
    required Map<String, int> vigentes,
  }) async {
    if (!_suportado) return true;
    await inicializar();
    return (await _canal.invokeMethod<bool>('sincronizarAutorizacoes', {
          'escopoConta': escopoConta,
          'vigentes': vigentes,
        })) ??
        false;
  }

  @override
  Future<ResultadoIntencao> resolverIntencao({
    required int id,
    required bool descartar,
  }) async {
    if (!_suportado) return ResultadoIntencao.inexistente;
    await inicializar();
    final codigo = await _canal.invokeMethod<String>('resolverIntencao', {
      'id': id,
      'descartar': descartar,
    });
    return switch (codigo) {
      'promovida' => ResultadoIntencao.promovida,
      'republicada' => ResultadoIntencao.republicada,
      'descartada' => ResultadoIntencao.descartada,
      'inexistente' => ResultadoIntencao.inexistente,
      _ => ResultadoIntencao.falha,
    };
  }

  Future<ResultadoProtocoloRestauracao> _protocolo(
    String metodo,
    Map<String, Object?> args,
  ) async {
    if (!_suportado) return ResultadoProtocoloRestauracao.ok;
    await inicializar();
    final codigo = await _canal.invokeMethod<String>(metodo, args);
    return _resultadoProtocolo(codigo);
  }

  static ResultadoProtocoloRestauracao _resultadoProtocolo(String? codigo) =>
      switch (codigo) {
        'ok' => ResultadoProtocoloRestauracao.ok,
        'jaExistente' => ResultadoProtocoloRestauracao.jaExistente,
        'falhaPersistencia' => ResultadoProtocoloRestauracao.falhaPersistencia,
        'sessaoInvalida' => ResultadoProtocoloRestauracao.sessaoInvalida,
        'tokenInvalido' => ResultadoProtocoloRestauracao.tokenInvalido,
        'faseInvalida' => ResultadoProtocoloRestauracao.faseInvalida,
        'inexistente' => ResultadoProtocoloRestauracao.inexistente,
        // Ausência de resposta ou código desconhecido NUNCA é sucesso.
        _ => ResultadoProtocoloRestauracao.estadoIncerto,
      };

  @override
  Future<ResultadoProtocoloRestauracao> iniciarRestauracao({
    required String escopoConta,
    required int geracaoSessao,
    required String token,
    required int geracaoDrift,
  }) => _protocolo('iniciarRestauracao', {
    'escopoConta': escopoConta,
    'geracaoSessao': geracaoSessao,
    'token': token,
    'geracaoDrift': geracaoDrift,
  });

  @override
  Future<ResultadoProtocoloRestauracao> confirmarRestauracao({
    required String escopoConta,
    required int geracaoSessao,
    required String token,
  }) => _protocolo('confirmarRestauracao', {
    'escopoConta': escopoConta,
    'geracaoSessao': geracaoSessao,
    'token': token,
  });

  @override
  Future<ResultadoProtocoloRestauracao> liberarRestauracao({
    required String escopoConta,
    required int geracaoSessao,
    required String token,
  }) => _protocolo('liberarRestauracao', {
    'escopoConta': escopoConta,
    'geracaoSessao': geracaoSessao,
    'token': token,
  });

  @override
  Future<ResultadoProtocoloRestauracao> finalizarRestauracao({
    required String escopoConta,
    required int geracaoSessao,
    required String token,
  }) => _protocolo('finalizarRestauracao', {
    'escopoConta': escopoConta,
    'geracaoSessao': geracaoSessao,
    'token': token,
  });

  @override
  Future<ResultadoProtocoloRestauracao> cancelarRestauracao({
    required String escopoConta,
    required int geracaoSessao,
    required String token,
  }) => _protocolo('cancelarRestauracao', {
    'escopoConta': escopoConta,
    'geracaoSessao': geracaoSessao,
    'token': token,
  });

  @override
  Future<EstadoRestauracaoNativa> obterRestauracao(String escopoConta) async {
    if (!_suportado) return const EstadoRestauracaoNativa();
    await inicializar();
    final mapa = await _canal.invokeMapMethod<String, dynamic>(
      'obterRestauracao',
      {'escopoConta': escopoConta},
    );
    // Ausência de resposta: estado desconhecido, nunca "sem restauração".
    if (mapa == null) return const EstadoRestauracaoNativa(incerto: true);
    final fase = switch (mapa['fase']) {
      'PREPARADA' => FaseRestauracaoNativa.preparada,
      'CONFIRMADA' => FaseRestauracaoNativa.confirmada,
      'PUBLICANDO' => FaseRestauracaoNativa.publicando,
      _ => null,
    };
    return EstadoRestauracaoNativa(
      token: mapa['token'] as String?,
      geracaoDrift: (mapa['geracaoDrift'] as num?)?.toInt(),
      fase: fase,
      incerto: mapa['incerto'] == true,
      diagnostico: diagnosticoRestauracaoDeCodigo(mapa['diagnostico']),
    );
  }

  @override
  Future<bool> ressincronizarRestauracoes() async {
    if (!_suportado) return true;
    await inicializar();
    return (await _canal.invokeMethod<bool>('ressincronizarRestauracoes')) ??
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
    final entregasBrutas = (mapa['entregasConfirmadas'] as List?) ?? const [];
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
          revisao: (item['revisao'] as num?)?.toInt() ?? 0,
        ),
      );
    }
    final intencoes = <IntencaoPendente>[];
    for (final item in (mapa['intencoesPendentes'] as List?) ?? const []) {
      if (item is! Map) continue;
      final id = (item['id'] as num?)?.toInt();
      final criterio = CriterioNotificacao.values
          .where((c) => c.name == item['criterio'])
          .firstOrNull;
      final estagio = EstagioNotificacao.values
          .where((e) => e.name == item['estagio'])
          .firstOrNull;
      final lembreteId = item['lembreteId'] as String?;
      final escopo = item['escopoConta'] as String?;
      if (id == null ||
          criterio == null ||
          estagio == null ||
          lembreteId == null ||
          escopo == null) {
        continue;
      }
      intencoes.add(
        IntencaoPendente(
          id: id,
          escopoConta: escopo,
          lembreteId: lembreteId,
          criterio: criterio,
          estagio: estagio,
          revisao: (item['revisao'] as num?)?.toInt() ?? 0,
        ),
      );
    }
    final autorizacoes = <String, AutorizacaoNativa>{};
    for (final item in (mapa['autorizacoes'] as List?) ?? const []) {
      if (item is! Map) continue;
      final lembreteId = item['lembreteId'] as String?;
      if (lembreteId == null) continue;
      autorizacoes[lembreteId] = AutorizacaoNativa(
        lembreteId: lembreteId,
        revisao: (item['revisao'] as num?)?.toInt() ?? 0,
        pendente: (item['pendente'] as num?)?.toInt() ?? 0,
      );
    }
    Set<int> conjunto(String chave) => {
      for (final v in (mapa[chave] as List?) ?? const [])
        if (v is num) v.toInt(),
    };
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
      intencoesPendentes: intencoes,
      retidosIds: conjunto('retidosIds'),
      esgotadosIds: conjunto('esgotadosIds'),
      autorizacoes: autorizacoes,
      idsReservados: conjunto('idsReservados'),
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
    )
    acao,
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
    final linhas = await (banco.select(
      banco.notificacoesLembretes,
    )..where((t) => t.escopoConta.equals(escopoConta))).get();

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
      // Cancelamento parcial NUNCA é sucesso: as linhas do Drift (referências de
      // recuperação) só são apagadas quando TODA a limpeza foi confirmada.
      final cancelouTudo = await agendador.cancelarTodas();
      if (!cancelouTudo) {
        _limpezaPendente = true;
        return ResultadoLimpezaNotificacoes.falhaPendente;
      }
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

/// Fases da reconciliação do escopo.
enum _ModoReconciliacao {
  /// Reconciliação comum (inicialização, foreground, fuso/relógio).
  normal,

  /// Restauração, passo 1 (bloqueio ativo): autorizações vigentes, limpeza das
  /// identidades anteriores e alarmes futuros. NÃO publica, NÃO resolve intenções
  /// e NÃO avança `geracao_reconciliada`.
  preparar,

  /// Restauração, passo 2 (publicação liberada): sincroniza entregas, resolve
  /// intenções, publica os vencidos por odômetro e só então avança
  /// `geracao_reconciliada`. Não repete a limpeza da preparação.
  publicar,
}

/// Motivo (recuperável) pelo qual a restauração foi recusada ANTES de qualquer
/// alteração no Drift.
enum MotivoFalhaRestauracao {
  /// Sessão de notificações indisponível ou invalidada.
  sessaoIndisponivel,

  /// O bloqueio nativo durável não pôde ser persistido.
  bloqueioNaoPersistido,

  /// Há uma restauração anterior ainda não resolvida (ou inconsistente).
  restauracaoPendente,
}

class FalhaProtocoloRestauracao implements Exception {
  const FalhaProtocoloRestauracao([
    this.motivo = MotivoFalhaRestauracao.sessaoIndisponivel,
    this.diagnostico,
  ]);

  final MotivoFalhaRestauracao motivo;

  /// Diagnóstico técnico do registro nativo quando a restauração foi recusada
  /// por [MotivoFalhaRestauracao.restauracaoPendente] (sem dados pessoais).
  final DiagnosticoRestauracaoNativa? diagnostico;

  @override
  String toString() => diagnostico == null
      ? 'FalhaProtocoloRestauracao($motivo)'
      : 'FalhaProtocoloRestauracao($motivo, diagnostico: ${diagnostico!.name})';
}

/// Porta usada por `BackupLocal` para coordenar a restauração com o bloqueio
/// nativo de notificações.
abstract interface class ProtocoloRestauracaoNotificacoes {
  Future<T> executarRestauracao<T>(
    Future<T> Function(int geracaoRestauracaoEsperada) transacao,
  );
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
/// Motivo (recuperável) pelo qual o protocolo N1 → D → N2 recusou a operação.
/// Em todos os casos NADA foi alterado no Drift (critérios, revisão, conclusão,
/// exclusão e marcações permanecem como estavam) e nenhuma reconciliação foi
/// confirmada; o usuário pode tentar novamente.
enum MotivoFalhaProtocolo {
  /// Sessão de notificações não ativável (escopo, ativação nativa) ou
  /// invalidada (logout/troca de conta) antes de a operação ser aplicada.
  sessaoIndisponivel,

  /// A camada nativa não conseguiu fechar a autorização de forma durável (N1).
  transicaoNaoFechada,
}

/// O protocolo de edição recusou a operação ANTES de qualquer alteração no
/// Drift. Resultado explícito de falha recuperável (ver [MotivoFalhaProtocolo]).
class FalhaProtocoloLembrete implements Exception {
  const FalhaProtocoloLembrete([
    this.motivo = MotivoFalhaProtocolo.transicaoNaoFechada,
  ]);

  final MotivoFalhaProtocolo motivo;

  @override
  String toString() => 'FalhaProtocoloLembrete($motivo)';
}

class ServicoNotificacoesLembretes implements ProtocoloRestauracaoNotificacoes {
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

  /// Último diagnóstico do registro nativo de restauração (suporte).
  DiagnosticoRestauracaoNativa? _diagnosticoRestauracao;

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

  /// Reagenda as notificações por data de um lembrete, cancelando apenas
  /// notificações obsoletas (de outras revisões), preservando entregas ainda
  /// pertinentes e respeitando o controle persistente de emissão por estágio.
  ///
  /// Garante a autorização nativa da revisão vigente do Drift antes de agendar
  /// (cura edições feitas fora do protocolo central).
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
        await _agendarInterno(
          lembrete,
          aindaValido: aindaValido,
          geracao: geracao,
          escopoNativo: escopoNativo,
        );
      } catch (_) {
        // Tolerante a falhas de plataforma.
      }
    });
  }

  Future<void> _agendarInterno(
    Lembrete lembrete, {
    required bool Function() aindaValido,
    required int geracao,
    required String escopoNativo,
  }) async {
    if (lembrete.concluido) {
      await _cancelarELimparLembrete(lembrete.id, escopoNativo);
      return;
    }
    final sync = await _sincronizarEstadoEEntregas(aindaValido, escopoNativo);
    if (!aindaValido()) return;

    // Recarrega o lembrete após sincronizar entregas confirmadas.
    final atualizado = await _lembretes.buscarPorId(lembrete.id) ?? lembrete;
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
      autorizadas: _autorizadasDe(sync.estado),
      aindaValido: aindaValido,
    );
  }

  // -------------------------------------------------------------------------
  // Protocolo central de edição (N1 → D → N2).
  //
  // Todo caminho de UI que altera a vigência de um lembrete (criar, editar,
  // concluir, excluir, desfazer exclusão) passa por aqui, dentro da fila do
  // coordenador:
  //  N1: a camada nativa fecha DURAVELMENTE a autorização do lembrete;
  //  D : o Drift grava com compare-and-set (revisão, ativação e escopo) e
  //      incrementa a revisão na mesma transação;
  //  N2: a camada nativa autoriza a revisão efetivamente persistida no Drift
  //      (ou revoga, se o lembrete deixou de estar ativo).
  // Interrupção em qualquer etapa é recuperada por [reconciliarTodas], que
  // trata o Drift como fonte de verdade da revisão.
  // -------------------------------------------------------------------------

  /// Cria ou edita um lembrete pelo protocolo central e agenda as notificações.
  Future<String> salvarLembrete(
    String veiculoId,
    DadosLembrete dados, {
    String? id,
    String? nomeVeiculo,
  }) async {
    if (id == null) {
      final novoId = await _lembretes.salvar(veiculoId, dados);
      final criado = await _lembretes.buscarPorId(novoId);
      if (criado != null) {
        await agendarParaLembrete(criado, nomeVeiculo: nomeVeiculo);
        if (criado.odometroAlvoKm != null) {
          await reavaliarPorOdometro(veiculoId, nomeVeiculo: nomeVeiculo);
        }
      }
      return novoId;
    }
    return _mutarComProtocolo<String>(
      lembreteId: id,
      mudaRevisao: (atual) => !atual.concluido && criteriosMudam(atual, dados),
      drift: (revisaoEsperada) => _lembretes.salvar(
        veiculoId,
        dados,
        id: id,
        revisaoEsperada: revisaoEsperada,
      ),
      depois: (resultado, aindaValido, geracao, escopoNativo) async {
        final salvo = await _lembretes.buscarPorId(resultado);
        if (salvo == null) return;
        await _agendarInterno(
          salvo,
          aindaValido: aindaValido,
          geracao: geracao,
          escopoNativo: escopoNativo,
        );
        if (salvo.odometroAlvoKm != null && aindaValido()) {
          await _reavaliarPorOdometroInterno(
            veiculoId,
            geracaoSessao: geracao,
            escopoNativo: escopoNativo,
            aindaValido: aindaValido,
          );
        }
      },
    );
  }

  /// Conclui um lembrete (e cria o sucessor recorrente) pelo protocolo central.
  Future<({Lembrete concluido, Lembrete? proximo})> concluirLembrete(
    String id,
    DadosConclusaoLembrete dados, {
    String? nomeVeiculo,
  }) => _mutarComProtocolo(
    lembreteId: id,
    mudaRevisao: (atual) => !atual.concluido,
    drift: (revisaoEsperada) =>
        _lembretes.concluir(id, dados, revisaoEsperada: revisaoEsperada),
    depois: (resultado, aindaValido, geracao, escopoNativo) async {
      await _cancelarELimparLembrete(id, escopoNativo);
      final proximo = resultado.proximo;
      if (proximo != null && aindaValido()) {
        await _agendarInterno(
          proximo,
          aindaValido: aindaValido,
          geracao: geracao,
          escopoNativo: escopoNativo,
        );
      }
    },
  );

  /// Exclui (lógico) um lembrete pelo protocolo central.
  Future<void> excluirLembrete(String id) => _mutarComProtocolo<void>(
    lembreteId: id,
    mudaRevisao: (_) => true,
    drift: (revisaoEsperada) =>
        _lembretes.excluir(id, revisaoEsperada: revisaoEsperada),
    depois: (_, aindaValido, geracao, escopoNativo) async {
      await _cancelarELimparLembrete(id, escopoNativo);
    },
  );

  /// Desfaz a exclusão (reativação abre uma vigência nova) pelo protocolo central.
  Future<void> desfazerExclusaoLembrete(String id, {String? nomeVeiculo}) =>
      _mutarComProtocolo<void>(
        lembreteId: id,
        mudaRevisao: (_) => true,
        drift: (revisaoEsperada) =>
            _lembretes.desfazerExclusao(id, revisaoEsperada: revisaoEsperada),
        depois: (_, aindaValido, geracao, escopoNativo) async {
          final restaurado = await _lembretes.buscarPorId(id);
          if (restaurado == null || restaurado.concluido) return;
          await _agendarInterno(
            restaurado,
            aindaValido: aindaValido,
            geracao: geracao,
            escopoNativo: escopoNativo,
          );
        },
      );

  /// Executa [drift] SOMENTE dentro do protocolo N1 → D → N2.
  ///
  /// Não há caminho alternativo: se o coordenador não executar a ação (escopo
  /// não resolvido, ativação nativa falha, sessão invalidada) ou se N1 não
  /// fechar a autorização, lança [FalhaProtocoloLembrete] sem tocar no Drift.
  /// [drift] recebe a revisão esperada lida na vigência e a propaga ao UPDATE
  /// (compare-and-set); divergência lança [ConflitoRevisaoLembrete], caso em que
  /// a autorização nativa é devolvida à revisão REAL do Drift (nunca à obsoleta).
  Future<T> _mutarComProtocolo<T>({
    required String lembreteId,
    required bool Function(Lembrete atual) mudaRevisao,
    required Future<T> Function(int? revisaoEsperada) drift,
    required Future<void> Function(
      T resultado,
      bool Function() aindaValido,
      int geracao,
      String escopoNativo,
    )
    depois,
  }) async {
    late T resultado;
    final executou = await _coordenador.executar<bool>(
      _banco,
      escopoConta,
      _agendador,
      (aindaValido, geracao, escopoNativo) async {
        final atual = (await _lembretes.lerVigencia(lembreteId))?.lembrete;
        final vaiMudar = atual != null && mudaRevisao(atual);
        var transicaoAberta = false;
        if (vaiMudar) {
          // N1: se a camada nativa não conseguir fechar a autorização de forma
          // durável, a edição é abortada ANTES de tocar no Drift.
          var fechou = false;
          try {
            fechou = await _agendador.iniciarTransicao(
              escopoConta: escopoNativo,
              lembreteId: lembreteId,
              revisaoPendente: atual.revisaoCriterios + 1,
            );
          } catch (_) {
            fechou = false;
          }
          if (!fechou) throw const FalhaProtocoloLembrete();
          transicaoAberta = true;
        }
        if (!aindaValido()) {
          // Sessão invalidada durante N1: o logout já revogou as autorizações
          // nativas; não aplica a mutação nem reautoriza em sessão inválida.
          throw const FalhaProtocoloLembrete(
            MotivoFalhaProtocolo.sessaoIndisponivel,
          );
        }
        try {
          resultado = await drift(atual?.revisaoCriterios);
        } catch (_) {
          // Drift falhou/conflitou: devolve a autorização conforme a verdade do
          // Drift (a revisão vigente real). Falha aqui é recuperada pela
          // reconciliação (a autorização permanece fechada = fail-closed).
          if (transicaoAberta && aindaValido()) {
            await _resolverTransicao(lembreteId, escopoNativo);
          }
          rethrow;
        }
        // N2: autoriza a revisão efetivamente persistida (ou revoga).
        if (transicaoAberta && aindaValido()) {
          await _resolverTransicao(lembreteId, escopoNativo);
        }
        try {
          await depois(resultado, aindaValido, geracao, escopoNativo);
        } catch (_) {
          // Edição persistida; o reagendamento é retomado pela reconciliação.
        }
        return true;
      },
    );
    if (executou == null) {
      // Coordenador não executou (escopo/ativação/invalidação): nenhuma mutação
      // ocorreu. Plataformas sem camada nativa (não Android) ativam a sessão como
      // no-op e NÃO caem aqui; este caminho é sempre falha de autorização.
      throw const FalhaProtocoloLembrete(
        MotivoFalhaProtocolo.sessaoIndisponivel,
      );
    }
    return resultado;
  }

  /// Autoriza no nativo a revisão REAL do Drift para o lembrete (ou revoga se
  /// ele deixou de estar ativo). Retorna `false` se a camada nativa falhou.
  Future<bool> _resolverTransicao(
    String lembreteId,
    String escopoNativo,
  ) async {
    try {
      final vig = await _lembretes.lerVigencia(lembreteId);
      final ativo = vig != null && !vig.excluido && !vig.lembrete.concluido;
      return await _agendador.autorizarRevisao(
        escopoConta: escopoNativo,
        lembreteId: lembreteId,
        revisao: ativo ? vig.lembrete.revisaoCriterios : 0,
      );
    } catch (_) {
      return false;
    }
  }

  Map<String, int> _autorizadasDe(EstadoAgendador estado) => {
    for (final e in estado.autorizacoes.entries)
      if (e.value.pendente == 0 && e.value.revisao > 0) e.key: e.value.revisao,
  };

  /// Garante que o espelho nativo autorize a revisão vigente do Drift.
  Future<bool> _garantirAutorizacao(
    Lembrete lembrete,
    String escopoNativo,
    Map<String, int> autorizadas,
  ) async {
    if (autorizadas[lembrete.id] == lembrete.revisaoCriterios) return true;
    try {
      final ok = await _agendador.autorizarRevisao(
        escopoConta: escopoNativo,
        lembreteId: lembrete.id,
        revisao: lembrete.revisaoCriterios,
      );
      if (ok) autorizadas[lembrete.id] = lembrete.revisaoCriterios;
      return ok;
    } catch (_) {
      return false;
    }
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

  /// Reconcilia o escopo após restauração de backup. O marcador
  /// (`geracao_restauracao`) é gravado atomicamente pela transação da
  /// restauração; aqui apenas se recupera/continua o protocolo e se reconcilia.
  Future<void> reconstruirAposRestauracao() async {
    _reconstrucaoPendente = true;
    await reconciliarTodas();
  }

  /// Reconcilia individualmente todos os lembretes ativos do escopo atual
  /// (inicialização, retorno ao primeiro plano, mudança de fuso/relógio e
  /// pós-restauração de backup), recuperando limpezas pendentes, sincronizando
  /// publicações confirmadas e preservando notificações entregues ainda pertinentes.
  ///
  /// Antes de qualquer outra coisa resolve uma restauração pendente (registro
  /// durável no nativo): enquanto não resolvida, NADA é reconciliado nem publicado.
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
        if (!await _resolverRestauracaoPendente(
          aindaValido,
          geracao,
          escopoNativo,
        )) {
          return;
        }
        if (!aindaValido()) return;
        await _executarReconciliacao(
          aindaValido,
          geracao,
          escopoNativo,
          _ModoReconciliacao.normal,
        );
      } catch (_) {
        // Tolerante a falhas de plataforma; marcador no Drift permanece pendente.
      }
    });
  }

  /// Corpo da reconciliação. Devolve `true` somente se TODAS as etapas do
  /// [modo] concluíram sem falhas e a sessão continua válida.
  Future<bool> _executarReconciliacao(
    bool Function() aindaValido,
    int geracao,
    String escopoNativo,
    _ModoReconciliacao modo,
  ) async {
    try {
      // 1. Lê o marcador transacional mais recente no Drift.
      final estadoEscopo = await _banco.lerEstadoNotificacoesEscopo(
        escopoConta,
      );
      final precisaReconstruir =
          estadoEscopo.geracaoRestauracao > estadoEscopo.geracaoReconciliada;
      _reconstrucaoPendente = precisaReconstruir;
      // Preparação (restauração): sempre limpa as identidades anteriores.
      // Publicação (restauração): a limpeza já foi feita na preparação e NÃO
      // se repete (destruiria o que foi preparado). Normal: só se pendente.
      final executarLimpeza =
          modo != _ModoReconciliacao.publicar &&
          (precisaReconstruir || modo == _ModoReconciliacao.preparar);

      // 2. Recupera eventual limpeza pendente persistida após falha/reinício.
      final limpezaOk = await _recuperarLimpezasPendentes(aindaValido);
      if (!aindaValido()) return false;

      // Mesmo instante para a limpeza (vencidos preservados) e para os
      // agendamentos: nenhum aviso fica entre as duas avaliações.
      final agora = _agora();

      // 3. Se há reconstrução pós-restauração pendente, limpa alocações
      // antigas do escopo atual verificando retornos e exceções da camada nativa.
      if (executarLimpeza) {
        final reconstruiu = await _limparAlocacoesParaReconstrucao(
          aindaValido,
          escopoNativo,
          agora,
        );
        if (!aindaValido()) return false;
        if (!reconstruiu) {
          // Mantém marcador no Drift para recuperação idempotente posterior.
          return false;
        }
      }
      var houveFalhaReconciliacao = !limpezaOk;

      final fusoIana = await _obterFusoAtual();
      if (!aindaValido()) return false;

      final ativos = await _lembretes.listarTodosAtivos();
      if (!aindaValido()) return false;
      final ativosPorId = {for (final l in ativos) l.id: l};

      // 4. Odômetro atual (LIMIT 1) apenas para veículos com lembretes por km.
      final odometroPorVeiculo = <String, int?>{};
      final veiculosComKm = <String>{
        for (final l in ativos)
          if (l.odometroAlvoKm != null) l.veiculoId,
      };
      for (final veiculoId in veiculosComKm) {
        if (!aindaValido()) return false;
        odometroPorVeiculo[veiculoId] = await _lembretes.registros
            .odometroAtual(veiculoId);
      }

      // 5. O Drift é a fonte de verdade da revisão: sincroniza as autorizações
      // nativas (resolve transições interrompidas, rearma alarmes retidos da
      // revisão vigente e descarta registros/intenções de outras revisões).
      var autorizacoesOk = false;
      try {
        autorizacoesOk = await _agendador.sincronizarAutorizacoes(
          escopoConta: escopoNativo,
          vigentes: {for (final l in ativos) l.id: l.revisaoCriterios},
        );
      } catch (_) {
        autorizacoesOk = false;
      }
      if (!autorizacoesOk) houveFalhaReconciliacao = true;
      if (!aindaValido()) return false;

      // 6. Resolve intenções de publicação sem confirmação durável.
      if (modo != _ModoReconciliacao.preparar &&
          !await _resolverIntencoes(
            escopoNativo: escopoNativo,
            ativosPorId: ativosPorId,
            odometroPorVeiculo: odometroPorVeiculo,
            agora: agora,
            aindaValido: aindaValido,
          )) {
        houveFalhaReconciliacao = true;
      }
      if (!aindaValido()) return false;

      // 7. Sincroniza estado e entregas confirmadas pela camada nativa.
      final sync = await _sincronizarEstadoEEntregas(aindaValido, escopoNativo);
      if (!aindaValido()) return false;
      final estado = sync.estado;
      if (!sync.ok) houveFalhaReconciliacao = true;
      final autorizadas = autorizacoesOk
          ? {for (final l in ativos) l.id: l.revisaoCriterios}
          : _autorizadasDe(estado);

      // 8. Cancela alocações do escopo atual cujo lembrete não está mais ativo.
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
        if (!aindaValido()) return false;
        if (!await _cancelarELimparLembrete(lembreteId, escopoNativo)) {
          houveFalhaReconciliacao = true;
        }
      }

      // 9. Reconcilia individualmente as notificações por data.
      for (final l in ativos) {
        if (!aindaValido()) return false;
        final ok = await _reconciliarLembreteData(
          l,
          odometroAtual: odometroPorVeiculo[l.veiculoId],
          agora: agora,
          fusoIana: fusoIana,
          geracaoSessao: geracao,
          escopoNativo: escopoNativo,
          estadoAgendador: estado,
          autorizadas: autorizadas,
          aindaValido: aindaValido,
        );
        if (!ok) houveFalhaReconciliacao = true;
      }

      // 10. Reavalia critérios por odômetro (respeitando entregas reais).
      for (final veiculoId
          in modo == _ModoReconciliacao.preparar
              ? const <String>{}
              : veiculosComKm) {
        if (!aindaValido()) return false;
        final okKm = await _reavaliarPorOdometroInterno(
          veiculoId,
          odometroPreCarregado: odometroPorVeiculo[veiculoId],
          geracaoSessao: geracao,
          escopoNativo: escopoNativo,
          aindaValido: aindaValido,
        );
        if (!okKm) houveFalhaReconciliacao = true;
      }

      // 11. Confirma a reconstrução no Drift SOMENTE quando todas as etapas
      // concluíram sem falhas nem retornos `false` da camada nativa.
      // A preparação NUNCA avança `geracao_reconciliada`: a entrega das
      // pendências ainda não ocorreu.
      if (modo != _ModoReconciliacao.preparar &&
          precisaReconstruir &&
          !houveFalhaReconciliacao &&
          aindaValido()) {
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
      return !houveFalhaReconciliacao && aindaValido();
    } catch (_) {
      // Tolerante a falhas de plataforma; marcador no Drift permanece pendente.
      return false;
    }
  }

  /// Resolve o registro durável de restauração do escopo comparando-o ao Drift.
  /// Devolve `true` SOMENTE se não resta restauração pendente.
  ///
  /// Invariantes que tornam `geracao_restauracao` uma prova suficiente:
  /// 1. só a transação de restauração a incrementa (+1, com compare-and-set);
  /// 2. enquanto existe registro nenhuma outra restauração inicia (`jaExistente`);
  /// 3. importações/migrações não a alteram; nunca decresce.
  /// Qualquer valor diferente de `g` (não confirmada) ou `g + 1` (confirmada) é
  /// inconsistência: permanece bloqueado (fail-closed), sem inferir nada.
  Future<bool> _resolverRestauracaoPendente(
    bool Function() aindaValido,
    int geracao,
    String escopoNativo,
  ) async {
    _diagnosticoRestauracao = null;
    try {
      var reg = await _agendador.obterRestauracao(escopoNativo);
      _diagnosticoRestauracao = reg.diagnostico;
      if (reg.incerto) {
        if (!await _agendador.ressincronizarRestauracoes()) return false;
        reg = await _agendador.obterRestauracao(escopoNativo);
        if (reg.incerto) return false;
      }
      if (!reg.presente) return true;
      final token = reg.token!;
      final g = reg.geracaoDrift!;
      final drift = await _banco.lerEstadoNotificacoesEscopo(escopoConta);
      final dg = drift.geracaoRestauracao;
      if (!aindaValido()) return false;
      if (reg.fase == FaseRestauracaoNativa.preparada
          ? (dg != g && dg != g + 1)
          : dg != g + 1) {
        // Invariante violada fora do protocolo (ver design, seção 9): nada é
        // inferido; permanece bloqueado/registrado, sem alterar dados.
        _diagnosticoRestauracao =
            DiagnosticoRestauracaoNativa.contadorInesperado;
        return false;
      }

      Future<bool> operar(
        Future<ResultadoProtocoloRestauracao> Function({
          required String escopoConta,
          required int geracaoSessao,
          required String token,
        })
        f,
      ) async {
        final r = await f(
          escopoConta: escopoNativo,
          geracaoSessao: geracao,
          token: token,
        );
        return r == ResultadoProtocoloRestauracao.ok;
      }

      var fase = reg.fase!;
      if (fase == FaseRestauracaoNativa.preparada) {
        if (dg == g) {
          // Restauração NÃO confirmada: nada mudou no Drift. Remove o bloqueio;
          // os alarmes legítimos retidos são rearmados pelo nativo.
          return await operar(_agendador.cancelarRestauracao);
        }
        if (dg != g + 1) return false;
        if (!await operar(_agendador.confirmarRestauracao)) return false;
        fase = FaseRestauracaoNativa.confirmada;
      }
      if (dg != g + 1) return false;
      if (fase == FaseRestauracaoNativa.confirmada) {
        // Preparação durável: autorizações vigentes, limpeza das identidades
        // anteriores e alarmes futuros. Sem publicar e sem avançar
        // `geracao_reconciliada`.
        if (!await _executarReconciliacao(
          aindaValido,
          geracao,
          escopoNativo,
          _ModoReconciliacao.preparar,
        )) {
          return false;
        }
        if (!aindaValido()) return false;
        if (!await operar(_agendador.liberarRestauracao)) return false;
        fase = FaseRestauracaoNativa.publicando;
      }
      // PUBLICANDO: publicação e confirmação das entregas pendentes (lembretes
      // de data/odômetro já vencidos) e SÓ ENTÃO avanço de `geracao_reconciliada`.
      if (drift.geracaoReconciliada < dg) {
        if (!aindaValido()) return false;
        if (!await _executarReconciliacao(
          aindaValido,
          geracao,
          escopoNativo,
          _ModoReconciliacao.publicar,
        )) {
          return false;
        }
      }
      final atual = await _banco.lerEstadoNotificacoesEscopo(escopoConta);
      if (atual.geracaoReconciliada < atual.geracaoRestauracao) return false;
      if (!aindaValido()) return false;
      return await operar(_agendador.finalizarRestauracao);
    } catch (_) {
      return false;
    }
  }

  /// Executa a restauração protegida pelo bloqueio durável (R1 → D → R2 →
  /// preparação → liberação → publicação → finalização). [transacao] recebe a
  /// `geracao_restauracao` esperada (compare-and-set) e DEVE aplicar o backup
  /// numa transação Drift.
  ///
  /// Falhas antes do commit do Drift não alteram dados. Depois do commit, falhas
  /// de reconstrução NÃO desfazem a restauração: o estado permanece bloqueado e
  /// recuperável (fail-closed) até a próxima reconciliação.
  @override
  Future<T> executarRestauracao<T>(
    Future<T> Function(int geracaoRestauracaoEsperada) transacao,
  ) async {
    var entrou = false;
    T? valor;
    var concluiu = false;
    Object? erro;
    StackTrace? pilha;
    MotivoFalhaRestauracao? motivo;
    DiagnosticoRestauracaoNativa? diagnostico;

    await _coordenador.executar<void>(_banco, escopoConta, _agendador, (
      aindaValido,
      geracao,
      escopoNativo,
    ) async {
      entrou = true;
      final bool livre;
      try {
        livre = await _resolverRestauracaoPendente(
          aindaValido,
          geracao,
          escopoNativo,
        );
      } catch (_) {
        motivo = MotivoFalhaRestauracao.restauracaoPendente;
        return;
      }
      if (!livre) {
        motivo = MotivoFalhaRestauracao.restauracaoPendente;
        diagnostico = _diagnosticoRestauracao;
        return;
      }
      if (!aindaValido()) {
        motivo = MotivoFalhaRestauracao.sessaoIndisponivel;
        return;
      }
      final int g;
      try {
        g = (await _banco.lerEstadoNotificacoesEscopo(escopoConta))
            .geracaoRestauracao;
      } catch (_) {
        motivo = MotivoFalhaRestauracao.bloqueioNaoPersistido;
        return;
      }
      final token = 'rst-${gerarIdOpaco()}';
      ResultadoProtocoloRestauracao r1;
      try {
        r1 = await _agendador.iniciarRestauracao(
          escopoConta: escopoNativo,
          geracaoSessao: geracao,
          token: token,
          geracaoDrift: g,
        );
      } catch (_) {
        r1 = ResultadoProtocoloRestauracao.falhaPersistencia;
      }
      if (r1 != ResultadoProtocoloRestauracao.ok) {
        if (r1 == ResultadoProtocoloRestauracao.falhaPersistencia) {
          // O nativo pode reter o registro só em memória: tenta removê-lo.
          try {
            await _agendador.cancelarRestauracao(
              escopoConta: escopoNativo,
              geracaoSessao: geracao,
              token: token,
            );
          } catch (_) {}
        }
        motivo = r1 == ResultadoProtocoloRestauracao.jaExistente
            ? MotivoFalhaRestauracao.restauracaoPendente
            : r1 == ResultadoProtocoloRestauracao.sessaoInvalida
            ? MotivoFalhaRestauracao.sessaoIndisponivel
            : MotivoFalhaRestauracao.bloqueioNaoPersistido;
        return;
      }
      if (!aindaValido()) {
        // O registro permanece (referência durável): a recuperação o resolve.
        motivo = MotivoFalhaRestauracao.sessaoIndisponivel;
        return;
      }
      try {
        valor = await transacao(g);
        concluiu = true;
      } catch (e, st) {
        erro = e;
        pilha = st;
      }
      // Decide SEMPRE pelo Drift: `== g` cancela; `== g + 1` confirma e conclui.
      try {
        final resolvida = await _resolverRestauracaoPendente(
          aindaValido,
          geracao,
          escopoNativo,
        );
        if (resolvida && concluiu && aindaValido()) {
          // Sem registro nativo (plataforma sem bloqueio) ou já finalizado: o
          // marcador do Drift continua sendo a fonte de verdade da reconstrução.
          final estado = await _banco.lerEstadoNotificacoesEscopo(escopoConta);
          if (estado.geracaoRestauracao > estado.geracaoReconciliada) {
            _reconstrucaoPendente = true;
            await _executarReconciliacao(
              aindaValido,
              geracao,
              escopoNativo,
              _ModoReconciliacao.normal,
            );
          }
        }
      } catch (_) {}
    });

    if (!entrou) throw const FalhaProtocoloRestauracao();
    final m = motivo;
    if (m != null) throw FalhaProtocoloRestauracao(m, diagnostico);
    final e = erro;
    if (e != null) Error.throwWithStackTrace(e, pilha ?? StackTrace.current);
    if (!concluiu) throw const FalhaProtocoloRestauracao();
    return valor as T;
  }

  /// Resolve as intenções pendentes do escopo. Uma intenção só é republicada se
  /// o lembrete continua ativo, a revisão é a vigente e o estágio segue
  /// pertinente; caso contrário é descartada (a notificação obsoleta sai da
  /// bandeja e nunca é republicada). A camada nativa revalida sessão,
  /// autorização e revisão novamente.
  Future<bool> _resolverIntencoes({
    required String escopoNativo,
    required Map<String, Lembrete> ativosPorId,
    required Map<String, int?> odometroPorVeiculo,
    required DateTime agora,
    required bool Function() aindaValido,
  }) async {
    EstadoAgendador estado;
    try {
      estado = await _agendador.obterEstado();
    } catch (_) {
      return false;
    }
    var ok = true;
    for (final intencao in estado.intencoesPendentes) {
      if (!aindaValido()) return false;
      if (intencao.escopoConta != escopoNativo) continue;
      final lembrete = ativosPorId[intencao.lembreteId];
      var descartar =
          lembrete == null || lembrete.revisaoCriterios != intencao.revisao;
      if (!descartar) {
        final avaliacao = avaliarLembrete(
          lembrete,
          hoje: agora,
          odometroAtualKm: odometroPorVeiculo[lembrete.veiculoId],
        );
        descartar = !_entregueAindaPertinente(
          estagio: intencao.estagio,
          avaliacao: avaliacao,
          lembrete: lembrete,
        );
      }
      try {
        final r = await _agendador.resolverIntencao(
          id: intencao.id,
          descartar: descartar,
        );
        if (r == ResultadoIntencao.falha) ok = false;
      } catch (_) {
        ok = false;
      }
    }
    return ok;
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

    final outras = await (_banco.select(
      _banco.notificacoesLembretes,
    )..where((t) => t.escopoConta.equals(escopoConta).not())).get();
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
    DateTime agora,
  ) async {
    final existentes = await (_banco.select(
      _banco.notificacoesLembretes,
    )..where((t) => t.escopoConta.equals(escopoConta))).get();
    var houveFalha = false;
    for (final linha in existentes) {
      if (!aindaValido()) return false;
      try {
        // Vigência PRESERVADA pela restauração (mesma revisão, ainda ativa) com
        // aviso por data não entregue: o alarme (inclusive o retido durante o
        // bloqueio) e a linha são mantidos; a liberação o rearma e ele é
        // publicado. Vigência substituída (revisão diferente) ou nova (sem
        // linha) NÃO se enquadra: nada é publicado retroativamente por data já
        // vencida na importação (decisão do design, seção 10).
        if (await _vigenciaPreservadaVencida(linha, agora)) continue;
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

  /// `true` se [linha] é um aviso por data JÁ VENCIDO e não entregue cuja
  /// vigência (revisão dos critérios) o lembrete ativo restaurado preservou.
  /// Avisos futuros preservados são recriados normalmente (identidade nova).
  Future<bool> _vigenciaPreservadaVencida(
    NotificacaoLembreteLinha linha,
    DateTime agora,
  ) async {
    if (linha.criterio != CriterioNotificacao.data.name ||
        linha.entregueEm != null ||
        linha.agendadaPara == null ||
        linha.agendadaPara!.isAfter(agora)) {
      return false;
    }
    final lembrete = await _lembretes.buscarPorId(linha.lembreteId);
    return lembrete != null &&
        !lembrete.concluido &&
        linha.revisaoCriterios == lembrete.revisaoCriterios;
  }

  /// Consulta entregas efetivamente confirmadas pela camada nativa e persiste
  /// `entregueEm` em `notificacoes_lembretes` + `notificado*Em` em `lembretes`.
  ///
  /// Entregas de OUTRA revisão dos critérios (inclusive A → B → A) nunca marcam
  /// a revisão vigente. A marcação é condicional (revisão, ativação e escopo):
  /// se a revisão mudou entre a leitura e a gravação, nada é gravado e o
  /// resultado é `ok = false` (a reconstrução não é confirmada).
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

    var ok = true;
    for (final entrega in estado.entregasConfirmadas) {
      if (!aindaValido()) break;
      if (entrega.escopoConta != escopoNativo) continue;

      final lembrete = await _lembretes.buscarPorId(entrega.lembreteId);
      if (lembrete == null || lembrete.concluido) continue;
      // Publicação de outra revisão dos critérios: não pertence à vigente e não
      // pode marcá-la como notificada. A alocação obsoleta é descartada
      // (cancelar + limpar) pela reconciliação.
      if (entrega.revisao != lembrete.revisaoCriterios) continue;
      final linha = await (_banco.select(
        _banco.notificacoesLembretes,
      )..where((t) => t.id.equals(entrega.id))).getSingleOrNull();
      if (linha != null && linha.revisaoCriterios != entrega.revisao) continue;

      // Marcação condicional ANTES do `entregueEm` da linha: se o processo morrer
      // entre as duas gravações a próxima sincronização repete o que faltou.
      bool? marcou;
      if (entrega.estagio == EstagioNotificacao.vencido &&
          lembrete.notificadoVencidoEm == null) {
        marcou = await _lembretes.marcarNotificado(
          lembrete.id,
          revisao: entrega.revisao,
          vencidoEm: entrega.entregueEm,
        );
      } else if (entrega.estagio == EstagioNotificacao.proximo &&
          lembrete.notificadoProximoEm == null) {
        marcou = await _lembretes.marcarNotificado(
          lembrete.id,
          revisao: entrega.revisao,
          proximoEm: entrega.entregueEm,
        );
      }
      if (marcou == false) {
        ok = false;
        continue;
      }
      if (linha != null && linha.entregueEm == null) {
        await (_banco.update(
          _banco.notificacoesLembretes,
        )..where((t) => t.id.equals(entrega.id))).write(
          NotificacoesLembretesCompanion(
            entregueEm: Value(_segundos(entrega.entregueEm)),
          ),
        );
      }
    }
    return (estado: estado, ok: ok);
  }

  Future<bool> _reconciliarLembreteData(
    Lembrete lembrete, {
    required int? odometroAtual,
    required DateTime agora,
    required String fusoIana,
    required int geracaoSessao,
    required String escopoNativo,
    required EstadoAgendador estadoAgendador,
    required Map<String, int> autorizadas,
    required bool Function() aindaValido,
  }) async {
    final offsetMinutos = agora.timeZoneOffset.inMinutes;
    final revisao = lembrete.revisaoCriterios;
    // A revisão vigente do Drift precisa estar autorizada no nativo antes de
    // qualquer agendamento (cura edições feitas fora do protocolo central).
    if (!await _garantirAutorizacao(lembrete, escopoNativo, autorizadas)) {
      return false;
    }
    var tudoOk = await _descartarAlocacoesObsoletas(lembrete, escopoNativo);
    final alocacoes =
        await (_banco.select(_banco.notificacoesLembretes)..where(
              (t) =>
                  t.escopoConta.equals(escopoConta) &
                  t.lembreteId.equals(lembrete.id),
            ))
            .get();

    final kmRestantes = lembrete.odometroAlvoKm != null && odometroAtual != null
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
      quandoVencimento = DateTime(
        alvo.year,
        alvo.month,
        alvo.day,
        hora,
        minuto,
      );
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
      if (_obsoleta(a, revisao)) {
        tudoOk =
            false; // descarte pendente: recuperado na próxima reconciliação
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
      if (existente != null && _obsoleta(existente, revisao)) {
        tudoOk =
            false; // descarte pendente: recuperado na próxima reconciliação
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
            revisao: existente.revisaoCriterios,
          );
        } catch (_) {
          limpou = false;
        }
        if (!limpou) {
          tudoOk = false;
          continue;
        }
      }

      final id =
          existente?.id ??
          await _alocarIdPersistente(
            lembreteId: lembrete.id,
            criterio: CriterioNotificacao.data,
            estagio: estagio,
            revisao: revisao,
            idsReservadosNoAgendador: {
              ...estadoAgendador.agendadosPendentesIds,
              ...estadoAgendador.idsReservados,
            },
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
          revisao: revisao,
        );
        if (!agendou) {
          tudoOk = false;
          continue;
        }
        await (_banco.update(
          _banco.notificacoesLembretes,
        )..where((t) => t.id.equals(id))).write(
          NotificacoesLembretesCompanion(
            revisaoCriterios: Value(revisao),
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
      final autorizadas = _autorizadasDe(estado);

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

        // Antes de publicar, descarta alocações/publicações de revisões
        // anteriores que bloqueariam o estágio atual.
        if (!await _descartarAlocacoesObsoletas(lembrete, escopoNativo)) {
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
            autorizadas: autorizadas,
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
  /// indisponível, sessão inválida, revisão obsoleta, falha operacional,
  /// publicação SEM confirmação durável, emissão registrada sem publicação
  /// vigente correspondente, revisão alterada antes da marcação ou
  /// cancelamento incompleto dos alarmes por data redundantes. Nunca marca o
  /// lembrete como notificado sem uma publicação vigente confirmada de forma
  /// durável; a alocação criada permanece para a próxima tentativa.
  Future<bool> _publicarPorOdometro(
    Lembrete lembrete,
    EstagioNotificacao estagio, {
    required DateTime agora,
    required int geracaoSessao,
    required String escopoNativo,
    required Map<String, int> autorizadas,
    required bool Function() aindaValido,
  }) async {
    final revisao = lembrete.revisaoCriterios;
    if (!await _garantirAutorizacao(lembrete, escopoNativo, autorizadas)) {
      return false;
    }
    final estadoPrevio = await _agendador.obterEstado();
    final id = await _obterOuAlocarId(
      lembreteId: lembrete.id,
      criterio: CriterioNotificacao.odometro,
      estagio: estagio,
      revisao: revisao,
      idsReservados: {
        ...estadoPrevio.agendadosPendentesIds,
        ...estadoPrevio.idsReservados,
      },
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
      revisao: revisao,
    );
    if (!aindaValido()) return false;
    switch (resultado) {
      case ResultadoExibicao.publicada:
        return _registrarPublicacaoPorOdometro(
          lembrete,
          estagio,
          quando: agora,
          idLinha: id,
          revisao: revisao,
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
            revisao: revisao,
          );
        }
        await _agendador.limparEmissao(
          escopoConta: escopoNativo,
          lembreteId: lembrete.id,
          estagio: estagio,
          revisao: revisao,
        );
        return false;
      case ResultadoExibicao.publicadaNaoConfirmada:
      // O Android aceitou, mas a confirmação durável falhou: NÃO é sucesso. A
      // intenção durável permanece e é resolvida na recuperação.
      case ResultadoExibicao.revisaoObsoleta:
      case ResultadoExibicao.restauracaoPendente:
      case ResultadoExibicao.semPermissao:
      case ResultadoExibicao.sessaoInvalida:
      case ResultadoExibicao.falha:
        return false;
    }
  }

  /// Persiste a publicação confirmada (marcação CONDICIONAL por revisão + linha)
  /// e cancela alarmes por data redundantes. Na antecedência preserva o
  /// vencimento futuro. Retorna `false` se a revisão (ou a ativação) mudou
  /// entre a leitura e a gravação: nada é marcado.
  Future<bool> _registrarPublicacaoPorOdometro(
    Lembrete lembrete,
    EstagioNotificacao estagio, {
    required DateTime quando,
    required int idLinha,
    required int revisao,
  }) async {
    final marcou = estagio == EstagioNotificacao.vencido
        ? await _lembretes.marcarNotificado(
            lembrete.id,
            revisao: revisao,
            vencidoEm: quando,
          )
        : await _lembretes.marcarNotificado(
            lembrete.id,
            revisao: revisao,
            proximoEm: quando,
          );
    if (!marcou) return false;
    await (_banco.update(
      _banco.notificacoesLembretes,
    )..where((t) => t.id.equals(idLinha))).write(
      NotificacoesLembretesCompanion(
        revisaoCriterios: Value(revisao),
        titulo: const Value(tituloNotificacaoGenerica),
        corpo: const Value(corpoNotificacaoGenerica),
        entregueEm: Value(_segundos(quando)),
      ),
    );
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

  /// Alocação de revisão diferente da vigente. Revisão nula (formato anterior)
  /// ou diferente é SEMPRE obsoleta: nunca "compatível".
  bool _obsoleta(NotificacaoLembreteLinha linha, int revisaoVigente) =>
      linha.revisaoCriterios != revisaoVigente;

  /// Entregas confirmadas do lembrete que pertencem à revisão vigente.
  Future<List<EntregaConfirmada>> _entregasVigentes(
    Lembrete lembrete,
    EstadoAgendador estado,
    String escopoNativo,
  ) async => [
    for (final e in estado.entregasConfirmadas)
      if (e.escopoConta == escopoNativo &&
          e.lembreteId == lembrete.id &&
          e.revisao == lembrete.revisaoCriterios)
        e,
  ];

  /// Descarta alocações de revisões anteriores dos critérios: cancela o alarme/
  /// notificação, limpa a marcação nativa APENAS da revisão da linha (nunca a da
  /// revisão atual) e só então remove a linha. Em falha a linha permanece como
  /// referência e a operação é repetida (idempotente) na próxima reconciliação.
  Future<bool> _descartarAlocacoesObsoletas(
    Lembrete lembrete,
    String escopoNativo,
  ) async {
    final revisao = lembrete.revisaoCriterios;
    final linhas =
        await (_banco.select(_banco.notificacoesLembretes)..where(
              (t) =>
                  t.escopoConta.equals(escopoConta) &
                  t.lembreteId.equals(lembrete.id),
            ))
            .get();
    var ok = true;
    for (final linha in linhas.where((l) => _obsoleta(l, revisao))) {
      final removeu = await _cancelarLimparERemoverAlocacao(
        linha.id,
        escopoNativo: escopoNativo,
        lembreteId: lembrete.id,
        estagio: EstagioNotificacao.values.byName(linha.estagio),
        revisao: linha.revisaoCriterios ?? 0,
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
    required int revisao,
    Set<int> idsReservados = const {},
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
      if (_obsoleta(existente, revisao)) {
        throw StateError('Alocação de revisão obsoleta ainda não descartada.');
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
      revisao: revisao,
      idsReservadosNoAgendador: idsReservados,
    );
  }

  /// Aloca um identificador único, persistente e garantidamente dentro do
  /// intervalo positivo de 31 bits do Android (`1..2147483647`), sem colisões
  /// nem truncamento inseguro. Nunca reutiliza um identificador conhecido pela
  /// camada nativa ([idsReservadosNoAgendador]) nem um já alocado no Drift.
  Future<int> _alocarIdPersistente({
    required String lembreteId,
    required CriterioNotificacao criterio,
    required EstagioNotificacao estagio,
    required int revisao,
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
            revisaoCriterios: Value(revisao),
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
            revisaoCriterios: Value(revisao),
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
    int? revisao,
  }) async {
    try {
      if (!await _agendador.cancelar(id)) return false;
      final limpou = await _agendador.limparEmissao(
        escopoConta: escopoNativo,
        lembreteId: lembreteId,
        estagio: estagio,
        revisao: revisao,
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

  static DateTime _segundos(DateTime d) => DateTime.fromMillisecondsSinceEpoch(
    d.millisecondsSinceEpoch ~/ 1000 * 1000,
  );
}
