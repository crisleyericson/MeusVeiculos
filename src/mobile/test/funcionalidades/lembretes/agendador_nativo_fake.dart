import 'package:meus_veiculos/funcionalidades/lembretes/dados/notificacoes_lembretes.dart';

class RegistroNativoFake {
  RegistroNativoFake({
    required this.id,
    required this.escopoConta,
    required this.geracaoSessao,
    required this.lembreteId,
    required this.criterio,
    required this.estagio,
    required this.titulo,
    required this.corpo,
    required this.revisao,
    this.quando,
    this.fusoIana,
    this.entregueEm,
    this.retido = false,
  });

  final int id;
  final String escopoConta;
  final int geracaoSessao;
  final String lembreteId;
  final CriterioNotificacao criterio;
  final EstagioNotificacao estagio;
  final String titulo;
  final String corpo;
  final int revisao;
  final DateTime? quando;
  final String? fusoIana;
  DateTime? entregueEm;

  /// Alarme disparou durante uma transição de revisão e foi retido.
  bool retido;
}

/// Fake fiel à camada nativa Android (`NotificacoesLembretesStore` +
/// `NotificacoesLembretesManager` + receivers), incluindo a autorização
/// persistente por revisão de lembrete, intenções duráveis de publicação,
/// retenção de alarmes durante transições e emissões por (estágio, revisão).
class AgendadorNativoFake implements AgendadorNotificacoes {
  String escopoAtivo = '';
  int geracaoSessao = 0;
  bool autorizado = false;
  bool limpezaPendente = false;

  final agendadas = <int, RegistroNativoFake>{};
  final entregues = <int, RegistroNativoFake>{};
  final exibidas = <RegistroNativoFake>[];
  final emissoes = <String, DateTime>{};
  final canceladas = <int>[];
  final reagendadasNoBoot = <int>[];

  /// Autorização persistente por lembrete: (revisão autorizada, revisão pendente).
  final autorizacoes = <String, ({int revisao, int pendente})>{};

  /// Intenções duráveis de publicação (write-ahead).
  final intencoes = <int, RegistroNativoFake>{};

  /// Notificações atualmente na bandeja do sistema.
  final bandeja = <int>{};

  bool falhar = false;
  bool falharAgendar = false;
  bool falharCancelarIndividual = false;
  bool retornarFalseCancelar = false;
  bool retornarFalseLimparEmissao = false;
  bool retornarFalseExibirAgora = false;
  bool lancarExibirAgora = false;
  bool semPermissaoExibirAgora = false;
  Future<void> Function(int id, String lembreteId, EstagioNotificacao estagio)?
  aoExibirAgora;
  int exibirAgoraChamadas = 0;
  bool falharCancelarTodas = false;

  /// `cancelarTodas` conclui parcialmente e devolve `false`.
  bool cancelarTodasParcial = false;
  bool falharLimpezaNativa = false;
  bool permissao = true;
  int cancelAllChamadas = 0;
  int agendarChamadas = 0;
  Future<void> Function()? antesDeAgendar;

  /// N1 não consegue persistir o fechamento da autorização.
  bool falharIniciarTransicao = false;

  /// N2/rollback/autorização não conseguem persistir.
  bool falharAutorizar = false;
  bool falharSincronizarAutorizacoes = false;

  /// O `notify` ocorre mas o commit da confirmação falha (intenção persiste).
  bool falharConfirmacaoDurable = false;
  bool falharResolverIntencao = false;
  int republicacoes = 0;
  int iniciarTransicaoChamadas = 0;
  int autorizarRevisaoChamadas = 0;

  /// `ativarSessao` devolve geração inválida (<= 0) sem lançar exceção.
  bool ativarSessaoInvalida = false;

  /// Executado logo após N1 fechar a autorização (simula concorrência entre N1 e
  /// o UPDATE do Drift).
  Future<void> Function()? aoIniciarTransicao;

  // ---- Protocolo de restauração (espelha o Store Kotlin) -------------------

  /// Registro durável por escopo (sobrevive a logout/novo login).
  final restauracoes =
      <String, ({String token, int g, FaseRestauracaoNativa fase})>{};

  /// A gravação correspondente falha: a memória fica À FRENTE do disco e a flag
  /// de divergência retém tudo até uma gravação bem-sucedida.
  bool falharIniciarRestauracao = false;
  bool falharConfirmarRestauracao = false;
  bool falharLiberarRestauracao = false;
  bool falharFinalizarRestauracao = false;
  bool falharCancelarRestauracao = false;
  bool falharRessincronizarRestauracoes = false;

  /// Divergência memória/disco na última gravação do registro.
  bool restauracaoDivergente = false;

  /// O que realmente está no disco (a memória pode estar à frente após falha).
  var _restauracoesDisco =
      <String, ({String token, int g, FaseRestauracaoNativa fase})>{};

  /// Alarmes rearmados (alarme NOVO) na liberação/cancelamento.
  final rearmadosPosRestauracao = <int>[];

  /// Observa cada operação do protocolo ANTES de executá-la (injeção de
  /// concorrência: logout, nova restauração, morte do processo...).
  Future<void> Function(String operacao)? aoOperacaoRestauracao;
  final operacoesRestauracao = <String>[];

  bool bloqueioRestauracao(String escopo) {
    if (restauracaoDivergente) return true;
    final r = restauracoes[escopo];
    return r != null && r.fase != FaseRestauracaoNativa.publicando;
  }

  bool _sessaoCoerente(String escopo, int geracao) =>
      autorizado &&
      !limpezaPendente &&
      escopo.isNotEmpty &&
      escopo == escopoAtivo &&
      geracao > 0 &&
      geracao == geracaoSessao;

  Future<ResultadoProtocoloRestauracao> _operacaoRestauracao(
    String nome,
    String escopo,
    int geracao,
    String token,
    bool falharGravacao,
    FaseRestauracaoNativa? exigida,
    FaseRestauracaoNativa? nova, // null = remover
  ) async {
    operacoesRestauracao.add(nome);
    await aoOperacaoRestauracao?.call(nome);
    if (falhar) throw StateError('erro simulado');
    if (!_sessaoCoerente(escopo, geracao)) {
      return ResultadoProtocoloRestauracao.sessaoInvalida;
    }
    final r = restauracoes[escopo];
    if (r == null) return ResultadoProtocoloRestauracao.inexistente;
    if (token.isEmpty || r.token != token) {
      return ResultadoProtocoloRestauracao.tokenInvalido;
    }
    if (nome == 'confirmar') {
      if (r.fase != FaseRestauracaoNativa.preparada) {
        return ResultadoProtocoloRestauracao.ok;
      }
    } else if (nome == 'liberar') {
      if (r.fase == FaseRestauracaoNativa.publicando) {
        return ResultadoProtocoloRestauracao.ok;
      }
      if (r.fase != FaseRestauracaoNativa.confirmada) {
        return ResultadoProtocoloRestauracao.faseInvalida;
      }
    } else if (r.fase != exigida) {
      return ResultadoProtocoloRestauracao.faseInvalida;
    }
    if (nova == null) {
      restauracoes.remove(escopo);
    } else {
      restauracoes[escopo] = (token: r.token, g: r.g, fase: nova);
      if (nome == 'confirmar') {
        autorizacoes.clear();
      }
    }
    if (falharGravacao) {
      restauracaoDivergente = true;
      return ResultadoProtocoloRestauracao.falhaPersistencia;
    }
    restauracaoDivergente = false;
    _restauracoesDisco = Map.of(restauracoes);
    if (nome == 'liberar' || nome == 'cancelar') _rearmarRetidos();
    return ResultadoProtocoloRestauracao.ok;
  }

  void _rearmarRetidos() {
    if (!autorizado || limpezaPendente || bloqueioRestauracao(escopoAtivo)) {
      return;
    }
    for (final r in agendadas.values) {
      if (r.entregueEm != null || !r.retido) continue;
      if (_emTransicao(r.lembreteId)) continue;
      if (!_revisaoVigente(r.lembreteId, r.revisao)) continue;
      r.retido = false;
      rearmadosPosRestauracao.add(r.id);
    }
  }

  @override
  Future<ResultadoProtocoloRestauracao> iniciarRestauracao({
    required String escopoConta,
    required int geracaoSessao,
    required String token,
    required int geracaoDrift,
  }) async {
    operacoesRestauracao.add('iniciar');
    await aoOperacaoRestauracao?.call('iniciar');
    if (falhar) throw StateError('erro simulado');
    if (token.isEmpty || geracaoDrift < 0) {
      return ResultadoProtocoloRestauracao.tokenInvalido;
    }
    if (!_sessaoCoerente(escopoConta, geracaoSessao)) {
      return ResultadoProtocoloRestauracao.sessaoInvalida;
    }
    if (restauracaoDivergente) {
      return ResultadoProtocoloRestauracao.estadoIncerto;
    }
    if (restauracoes.containsKey(escopoConta)) {
      return ResultadoProtocoloRestauracao.jaExistente;
    }
    restauracoes[escopoConta] = (
      token: token,
      g: geracaoDrift,
      fase: FaseRestauracaoNativa.preparada,
    );
    if (falharIniciarRestauracao) {
      restauracaoDivergente = true;
      return ResultadoProtocoloRestauracao.falhaPersistencia;
    }
    restauracaoDivergente = false;
    _restauracoesDisco = Map.of(restauracoes);
    return ResultadoProtocoloRestauracao.ok;
  }

  @override
  Future<ResultadoProtocoloRestauracao> confirmarRestauracao({
    required String escopoConta,
    required int geracaoSessao,
    required String token,
  }) => _operacaoRestauracao(
    'confirmar',
    escopoConta,
    geracaoSessao,
    token,
    falharConfirmarRestauracao,
    FaseRestauracaoNativa.preparada,
    FaseRestauracaoNativa.confirmada,
  );

  @override
  Future<ResultadoProtocoloRestauracao> liberarRestauracao({
    required String escopoConta,
    required int geracaoSessao,
    required String token,
  }) => _operacaoRestauracao(
    'liberar',
    escopoConta,
    geracaoSessao,
    token,
    falharLiberarRestauracao,
    FaseRestauracaoNativa.confirmada,
    FaseRestauracaoNativa.publicando,
  );

  @override
  Future<ResultadoProtocoloRestauracao> finalizarRestauracao({
    required String escopoConta,
    required int geracaoSessao,
    required String token,
  }) => _operacaoRestauracao(
    'finalizar',
    escopoConta,
    geracaoSessao,
    token,
    falharFinalizarRestauracao,
    FaseRestauracaoNativa.publicando,
    null,
  );

  @override
  Future<ResultadoProtocoloRestauracao> cancelarRestauracao({
    required String escopoConta,
    required int geracaoSessao,
    required String token,
  }) => _operacaoRestauracao(
    'cancelar',
    escopoConta,
    geracaoSessao,
    token,
    falharCancelarRestauracao,
    FaseRestauracaoNativa.preparada,
    null,
  );

  @override
  Future<EstadoRestauracaoNativa> obterRestauracao(String escopoConta) async {
    if (falhar) throw StateError('erro simulado');
    final r = restauracoes[escopoConta];
    if (r == null) {
      return EstadoRestauracaoNativa(incerto: restauracaoDivergente);
    }
    return EstadoRestauracaoNativa(
      token: r.token,
      geracaoDrift: r.g,
      fase: r.fase,
      incerto: restauracaoDivergente,
    );
  }

  @override
  Future<bool> ressincronizarRestauracoes() async {
    if (falhar || falharRessincronizarRestauracoes) return false;
    restauracaoDivergente = false;
    _restauracoesDisco = Map.of(restauracoes);
    return true;
  }

  /// Simula a morte do processo: a memória volta ao que está no disco (o registro
  /// de restauração é recarregado do que foi persistido de fato).
  void simularMorteDoProcesso() {
    restauracaoDivergente = false;
    restauracoes
      ..clear()
      ..addAll(_restauracoesDisco);
  }

  static String chaveEmissao(
    String escopo,
    String lembreteId,
    EstagioNotificacao estagio,
    int revisao,
  ) => '$escopo\u001e$lembreteId\u001e${estagio.name}\u001e$revisao';

  bool _revisaoVigente(String lembreteId, int revisao) {
    final a = autorizacoes[lembreteId];
    return a != null && revisao > 0 && a.revisao == revisao && a.pendente == 0;
  }

  bool _emTransicao(String lembreteId) =>
      (autorizacoes[lembreteId]?.pendente ?? 0) != 0;

  @override
  Future<void> inicializar() async {
    if (falhar) throw StateError('erro simulado');
  }

  @override
  Future<bool> solicitarPermissao() async {
    if (falhar) throw StateError('erro simulado');
    return permissao;
  }

  @override
  Future<int> ativarSessao(String escopoConta) async {
    if (falhar) throw StateError('erro simulado');
    if (ativarSessaoInvalida) return 0;
    if (autorizado && escopoAtivo == escopoConta && geracaoSessao > 0) {
      return geracaoSessao;
    }
    geracaoSessao++;
    escopoAtivo = escopoConta;
    autorizado = true;
    agendadas.removeWhere(
      (_, r) =>
          r.escopoConta != escopoConta || r.geracaoSessao != geracaoSessao,
    );
    autorizacoes.clear();
    intencoes.clear();
    return geracaoSessao;
  }

  @override
  Future<({ResultadoLimpezaNotificacoes resultado, int geracaoSessao})>
  invalidarSessao({String? escopoAnterior, String? proximoEscopo}) async {
    // Sempre revoga autorização ANTES de tentar cancelar no SO.
    geracaoSessao++;
    autorizado = proximoEscopo != null;
    escopoAtivo = proximoEscopo ?? '';
    limpezaPendente = true;
    autorizacoes.clear();
    intencoes.clear();
    if (escopoAnterior != null) {
      emissoes.removeWhere((k, _) => k.startsWith('$escopoAnterior\u001e'));
    } else {
      emissoes.clear();
    }
    if (falhar || falharLimpezaNativa) {
      return (
        resultado: ResultadoLimpezaNotificacoes.falhaPendente,
        geracaoSessao: geracaoSessao,
      );
    }
    if (falharCancelarIndividual && falharCancelarTodas) {
      return (
        resultado: ResultadoLimpezaNotificacoes.falhaPendente,
        geracaoSessao: geracaoSessao,
      );
    }
    if (falharCancelarIndividual) {
      cancelAllChamadas++;
      agendadas.clear();
      entregues.clear();
      limpezaPendente = false;
      return (
        resultado: ResultadoLimpezaNotificacoes.limpoPorFallback,
        geracaoSessao: geracaoSessao,
      );
    }
    agendadas.clear();
    entregues.clear();
    limpezaPendente = false;
    return (
      resultado: ResultadoLimpezaNotificacoes.limpo,
      geracaoSessao: geracaoSessao,
    );
  }

  @override
  Future<bool> recuperarLimpezaPendente() async {
    if (falhar || falharLimpezaNativa || falharCancelarTodas) return false;
    if (limpezaPendente) {
      cancelAllChamadas++;
      agendadas.clear();
      entregues.clear();
      limpezaPendente = false;
    }
    return true;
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
    if (antesDeAgendar != null) await antesDeAgendar!();
    if (falhar || falharAgendar) throw StateError('erro simulado');
    if (!idNotificacaoAndroidValido(id)) return false;
    if (!autorizado ||
        escopoConta != escopoAtivo ||
        geracaoSessao != this.geracaoSessao) {
      return false;
    }
    if (!_revisaoVigente(lembreteId, revisao)) return false;
    if (emissoes.containsKey(
      chaveEmissao(escopoConta, lembreteId, estagio, revisao),
    )) {
      return false;
    }
    agendarChamadas++;
    agendadas[id] = RegistroNativoFake(
      id: id,
      escopoConta: escopoConta,
      geracaoSessao: geracaoSessao,
      lembreteId: lembreteId,
      criterio: CriterioNotificacao.data,
      estagio: estagio,
      titulo: titulo,
      corpo: corpo,
      revisao: revisao,
      quando: quando,
      fusoIana: fusoIana,
    );
    return true;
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
    exibirAgoraChamadas++;
    if (aoExibirAgora != null) await aoExibirAgora!(id, lembreteId, estagio);
    if (falhar || lancarExibirAgora) throw StateError('erro simulado');
    if (retornarFalseExibirAgora) return ResultadoExibicao.falha;
    if (semPermissaoExibirAgora) return ResultadoExibicao.semPermissao;
    if (!idNotificacaoAndroidValido(id)) return ResultadoExibicao.falha;
    if (!autorizado ||
        limpezaPendente ||
        escopoConta != escopoAtivo ||
        geracaoSessao != this.geracaoSessao) {
      return ResultadoExibicao.sessaoInvalida;
    }
    if (bloqueioRestauracao(escopoConta)) {
      return ResultadoExibicao.restauracaoPendente;
    }
    if (!_revisaoVigente(lembreteId, revisao)) {
      return ResultadoExibicao.revisaoObsoleta;
    }
    final chave = chaveEmissao(escopoConta, lembreteId, estagio, revisao);
    if (emissoes.containsKey(chave)) return ResultadoExibicao.jaRegistrada;
    final agora = DateTime.now();
    final reg = RegistroNativoFake(
      id: id,
      escopoConta: escopoConta,
      geracaoSessao: geracaoSessao,
      lembreteId: lembreteId,
      criterio: CriterioNotificacao.odometro,
      estagio: estagio,
      titulo: titulo,
      corpo: corpo,
      revisao: revisao,
      entregueEm: agora,
    );
    // 1. Intenção durável; 2. notify; 3. confirmação durável.
    intencoes[id] = reg;
    bandeja.add(id);
    exibidas.add(reg);
    if (falharConfirmacaoDurable) {
      return ResultadoExibicao.publicadaNaoConfirmada;
    }
    intencoes.remove(id);
    entregues[id] = reg;
    emissoes[chave] = agora;
    return ResultadoExibicao.publicada;
  }

  @override
  Future<bool> cancelar(int id) async {
    if (falhar || falharCancelarIndividual) {
      throw StateError('erro simulado ao cancelar');
    }
    if (retornarFalseCancelar) return false;
    canceladas.add(id);
    agendadas.remove(id);
    entregues.remove(id);
    intencoes.remove(id);
    bandeja.remove(id);
    return true;
  }

  @override
  Future<bool> cancelarTodas() async {
    if (falhar || falharCancelarTodas) {
      throw StateError('erro simulado ao cancelarTodas');
    }
    cancelAllChamadas++;
    if (cancelarTodasParcial) {
      // Cancelamento individual falhou para parte dos registros: preserva-os.
      return false;
    }
    agendadas.clear();
    entregues.clear();
    intencoes.clear();
    bandeja.clear();
    return true;
  }

  @override
  Future<bool> limparEmissao({
    required String escopoConta,
    required String lembreteId,
    EstagioNotificacao? estagio,
    int? revisao,
  }) async {
    if (retornarFalseLimparEmissao) return false;
    final prefixo = '$escopoConta\u001e$lembreteId\u001e';
    emissoes.removeWhere((k, _) {
      if (!k.startsWith(prefixo)) return false;
      final partes = k.substring(prefixo.length).split('\u001e');
      if (estagio != null && partes.first != estagio.name) return false;
      final rev = partes.length > 1 ? int.tryParse(partes[1]) ?? 0 : 0;
      if (revisao != null && rev != revisao) return false;
      return true;
    });
    return true;
  }

  @override
  Future<bool> iniciarTransicao({
    required String escopoConta,
    required String lembreteId,
    required int revisaoPendente,
  }) async {
    iniciarTransicaoChamadas++;
    if (falhar || falharIniciarTransicao) return false;
    if (!autorizado || escopoConta != escopoAtivo) return false;
    if (bloqueioRestauracao(escopoConta)) return false;
    autorizacoes[lembreteId] = (revisao: 0, pendente: revisaoPendente);
    await aoIniciarTransicao?.call();
    return true;
  }

  /// Política nativa ao mudar a autorização de um lembrete.
  bool _aplicar(String lembreteId, int revisaoVigente) {
    var ok = true;
    for (final reg in agendadas.values.toList()) {
      if (reg.lembreteId != lembreteId || reg.entregueEm != null) continue;
      if (revisaoVigente > 0 && reg.revisao == revisaoVigente) {
        // Sob restauração pendente o rearme é adiado (liberação/cancelamento).
        if (!bloqueioRestauracao(reg.escopoConta)) reg.retido = false;
      } else {
        agendadas.remove(reg.id);
      }
    }
    for (final i in intencoes.values.toList()) {
      if (i.lembreteId != lembreteId) continue;
      if (revisaoVigente > 0 && i.revisao == revisaoVigente) continue;
      intencoes.remove(i.id);
      bandeja.remove(i.id);
    }
    return ok;
  }

  @override
  Future<bool> autorizarRevisao({
    required String escopoConta,
    required String lembreteId,
    required int revisao,
  }) async {
    autorizarRevisaoChamadas++;
    if (falhar || falharAutorizar) return false;
    if (!autorizado || escopoConta != escopoAtivo) return false;
    if (revisao > 0) {
      autorizacoes[lembreteId] = (revisao: revisao, pendente: 0);
    } else {
      autorizacoes.remove(lembreteId);
    }
    return _aplicar(lembreteId, revisao);
  }

  @override
  Future<bool> sincronizarAutorizacoes({
    required String escopoConta,
    required Map<String, int> vigentes,
  }) async {
    if (falhar || falharSincronizarAutorizacoes || falharAutorizar) {
      return false;
    }
    if (!autorizado || escopoConta != escopoAtivo) return false;
    final conhecidos = <String>{
      ...vigentes.keys,
      ...autorizacoes.keys,
      for (final r in agendadas.values) r.lembreteId,
      for (final i in intencoes.values) i.lembreteId,
    };
    autorizacoes
      ..clear()
      ..addAll({
        for (final e in vigentes.entries)
          if (e.value > 0) e.key: (revisao: e.value, pendente: 0),
      });
    var ok = true;
    for (final l in conhecidos) {
      if (!_aplicar(l, vigentes[l] ?? 0)) ok = false;
    }
    return ok;
  }

  @override
  Future<ResultadoIntencao> resolverIntencao({
    required int id,
    required bool descartar,
  }) async {
    if (falhar || falharResolverIntencao) return ResultadoIntencao.falha;
    final i = intencoes[id];
    if (i == null) return ResultadoIntencao.inexistente;
    // Restauração pendente: a intenção é preservada (nem promovida, nem
    // republicada, nem descartada).
    if (bloqueioRestauracao(i.escopoConta)) return ResultadoIntencao.falha;
    final sessaoOk =
        autorizado &&
        !limpezaPendente &&
        i.escopoConta == escopoAtivo &&
        i.geracaoSessao == geracaoSessao &&
        _revisaoVigente(i.lembreteId, i.revisao);
    final chave = chaveEmissao(
      i.escopoConta,
      i.lembreteId,
      i.estagio,
      i.revisao,
    );
    if (sessaoOk && emissoes.containsKey(chave)) {
      intencoes.remove(id);
      return ResultadoIntencao.promovida;
    }
    if (descartar || !sessaoOk) {
      intencoes.remove(id);
      bandeja.remove(id);
      return ResultadoIntencao.descartada;
    }
    final ativa = bandeja.contains(id);
    if (!ativa) {
      republicacoes++;
      bandeja.add(id);
      exibidas.add(i);
    }
    if (falharConfirmacaoDurable) return ResultadoIntencao.falha;
    intencoes.remove(id);
    agendadas.remove(id);
    i.entregueEm ??= DateTime.now();
    entregues[id] = i;
    emissoes[chave] = i.entregueEm!;
    return ativa ? ResultadoIntencao.promovida : ResultadoIntencao.republicada;
  }

  @override
  Future<EstadoAgendador> obterEstado() async {
    if (falhar) throw StateError('erro simulado');
    return EstadoAgendador(
      escopoAtivo: escopoAtivo,
      geracaoSessao: geracaoSessao,
      autorizado: autorizado,
      limpezaPendente: limpezaPendente,
      agendadosPendentesIds: {
        for (final r in agendadas.values)
          if (r.entregueEm == null) r.id,
      },
      entregasConfirmadas: [
        for (final r in entregues.values)
          if (r.entregueEm != null)
            EntregaConfirmada(
              id: r.id,
              escopoConta: r.escopoConta,
              lembreteId: r.lembreteId,
              criterio: r.criterio,
              estagio: r.estagio,
              entregueEm: r.entregueEm!,
              revisao: r.revisao,
            ),
      ],
      intencoesPendentes: [
        for (final i in intencoes.values)
          IntencaoPendente(
            id: i.id,
            escopoConta: i.escopoConta,
            lembreteId: i.lembreteId,
            criterio: i.criterio,
            estagio: i.estagio,
            revisao: i.revisao,
          ),
      ],
      retidosIds: {
        for (final r in agendadas.values)
          if (r.retido) r.id,
      },
      autorizacoes: {
        for (final e in autorizacoes.entries)
          e.key: AutorizacaoNativa(
            lembreteId: e.key,
            revisao: e.value.revisao,
            pendente: e.value.pendente,
          ),
      },
      idsReservados: {...agendadas.keys, ...entregues.keys, ...intencoes.keys},
    );
  }

  /// Simula o `LembreteAlarmeReceiver.onReceive` quando um alarme do AlarmManager
  /// dispara (inclusive atrasado ou após falha de cancelamento).
  bool simularDisparoAlarme(int id, {required DateTime instante}) {
    final reg = agendadas[id];
    if (reg == null) return false;
    if (bloqueioRestauracao(reg.escopoConta)) {
      // Receiver: nenhuma publicação, promoção nem cancelamento; retém.
      if (reg.entregueEm == null) reg.retido = true;
      return false;
    }
    if (!autorizado ||
        limpezaPendente ||
        reg.escopoConta != escopoAtivo ||
        reg.geracaoSessao != geracaoSessao) {
      agendadas.remove(id);
      return false;
    }
    if (_emTransicao(reg.lembreteId)) {
      // Disparo DURANTE uma transição: registro retido de forma durável.
      reg.retido = true;
      return false;
    }
    if (!_revisaoVigente(reg.lembreteId, reg.revisao)) {
      agendadas.remove(id);
      return false;
    }
    final chave = chaveEmissao(
      reg.escopoConta,
      reg.lembreteId,
      reg.estagio,
      reg.revisao,
    );
    if (emissoes.containsKey(chave) || reg.entregueEm != null) {
      agendadas.remove(id);
      return false;
    }
    intencoes[id] = reg;
    bandeja.add(id);
    exibidas.add(reg);
    if (falharConfirmacaoDurable) return false;
    intencoes.remove(id);
    reg.entregueEm = instante;
    emissoes[chave] = instante;
    agendadas.remove(id);
    entregues[id] = reg;
    return true;
  }

  /// Simula o `LembreteBootReceiver.onReceive` após reboot do dispositivo.
  void simularBoot() {
    reagendadasNoBoot.clear();
    if (limpezaPendente && !falharLimpezaNativa && !falharCancelarTodas) {
      agendadas.clear();
      entregues.clear();
      limpezaPendente = false;
    }
    if (!autorizado || limpezaPendente) {
      agendadas.clear();
      return;
    }
    agendadas.removeWhere(
      (_, r) =>
          r.escopoConta != escopoAtivo || r.geracaoSessao != geracaoSessao,
    );
    for (final r in agendadas.values.toList()) {
      if (r.entregueEm != null) continue;
      if (_emTransicao(r.lembreteId)) continue;
      if (r.retido && bloqueioRestauracao(escopoAtivo)) continue;
      if (!_revisaoVigente(r.lembreteId, r.revisao)) {
        agendadas.remove(r.id);
        continue;
      }
      r.retido = false;
      reagendadasNoBoot.add(r.id);
    }
  }
}
