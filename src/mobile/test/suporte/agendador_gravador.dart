import 'package:meus_veiculos/funcionalidades/lembretes/dados/notificacoes_lembretes.dart';

import '../funcionalidades/lembretes/mixin_sem_restauracao.dart';

/// Agendador em memória que registra o que seria agendado e exibido.
class AgendadorGravador
    with SemProtocoloRestauracao
    implements AgendadorNotificacoes {
  final agendadas = <int, DateTime>{};
  final exibidas =
      <({int id, String titulo, String corpo, String lembreteId})>[];
  int reconciliacoes = 0;
  int _geracao = 0;
  String _escopo = '';
  bool _autorizado = false;
  bool falharAgendar = false;

  @override
  Future<void> inicializar() async {}

  @override
  Future<bool> solicitarPermissao() async => true;

  @override
  Future<int> ativarSessao(String escopoConta) async {
    if (!_autorizado || _escopo != escopoConta) {
      _geracao++;
      _escopo = escopoConta;
      _autorizado = true;
    }
    return _geracao;
  }

  @override
  Future<({ResultadoLimpezaNotificacoes resultado, int geracaoSessao})>
  invalidarSessao({String? escopoAnterior, String? proximoEscopo}) async {
    _geracao++;
    _escopo = proximoEscopo ?? '';
    _autorizado = proximoEscopo != null;
    agendadas.clear();
    return (
      resultado: ResultadoLimpezaNotificacoes.limpo,
      geracaoSessao: _geracao,
    );
  }

  @override
  Future<bool> recuperarLimpezaPendente() async => true;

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
    if (falharAgendar) throw StateError('falha simulada');
    agendadas[id] = quando;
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
    exibidas.add((
      id: id,
      titulo: titulo,
      corpo: corpo,
      lembreteId: lembreteId,
    ));
    return ResultadoExibicao.publicada;
  }

  @override
  Future<bool> cancelar(int id) async {
    agendadas.remove(id);
    return true;
  }

  @override
  Future<bool> cancelarTodas() async {
    reconciliacoes++;
    agendadas.clear();
    return true;
  }

  @override
  Future<bool> limparEmissao({
    required String escopoConta,
    required String lembreteId,
    EstagioNotificacao? estagio,
    int? revisao,
  }) async => true;

  @override
  Future<bool> iniciarTransicao({
    required String escopoConta,
    required String lembreteId,
    required int revisaoPendente,
  }) async => true;

  @override
  Future<bool> autorizarRevisao({
    required String escopoConta,
    required String lembreteId,
    required int revisao,
  }) async => true;

  @override
  Future<bool> sincronizarAutorizacoes({
    required String escopoConta,
    required Map<String, int> vigentes,
  }) async => true;

  @override
  Future<ResultadoIntencao> resolverIntencao({
    required int id,
    required bool descartar,
  }) async => ResultadoIntencao.inexistente;

  @override
  Future<EstadoAgendador> obterEstado() async => EstadoAgendador(
    escopoAtivo: _escopo,
    geracaoSessao: _geracao,
    autorizado: _autorizado,
    limpezaPendente: false,
    agendadosPendentesIds: agendadas.keys.toSet(),
  );
}
