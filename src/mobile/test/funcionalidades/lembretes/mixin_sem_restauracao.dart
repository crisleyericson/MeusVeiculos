import 'package:meus_veiculos/funcionalidades/lembretes/dados/notificacoes_lembretes.dart';

/// Agendadores de teste que não exercitam o protocolo de restauração: sem
/// registro de restauração (comportamento da plataforma sem bloqueio).
mixin SemProtocoloRestauracao implements AgendadorNotificacoes {
  @override
  Future<ResultadoProtocoloRestauracao> iniciarRestauracao({
    required String escopoConta,
    required int geracaoSessao,
    required String token,
    required int geracaoDrift,
  }) async => ResultadoProtocoloRestauracao.ok;

  @override
  Future<ResultadoProtocoloRestauracao> confirmarRestauracao({
    required String escopoConta,
    required int geracaoSessao,
    required String token,
  }) async => ResultadoProtocoloRestauracao.ok;

  @override
  Future<ResultadoProtocoloRestauracao> liberarRestauracao({
    required String escopoConta,
    required int geracaoSessao,
    required String token,
  }) async => ResultadoProtocoloRestauracao.ok;

  @override
  Future<ResultadoProtocoloRestauracao> finalizarRestauracao({
    required String escopoConta,
    required int geracaoSessao,
    required String token,
  }) async => ResultadoProtocoloRestauracao.ok;

  @override
  Future<ResultadoProtocoloRestauracao> cancelarRestauracao({
    required String escopoConta,
    required int geracaoSessao,
    required String token,
  }) async => ResultadoProtocoloRestauracao.ok;

  @override
  Future<EstadoRestauracaoNativa> obterRestauracao(String escopoConta) async =>
      const EstadoRestauracaoNativa();

  @override
  Future<bool> ressincronizarRestauracoes() async => true;
}
