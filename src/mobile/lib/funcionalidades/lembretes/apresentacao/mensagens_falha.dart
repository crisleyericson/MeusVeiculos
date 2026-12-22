import '../dados/lembretes_locais.dart';
import '../dados/notificacoes_lembretes.dart';

/// Mensagem ao usuário para falhas recuperáveis do protocolo de lembretes.
/// Em todas elas nada foi alterado; [padrao] cobre falhas inesperadas.
String mensagemFalhaLembrete(Object erro, String padrao) {
  if (erro is ConflitoRevisaoLembrete) {
    return 'O lembrete foi alterado por outra operação. '
        'Atualizamos a lista; confira e tente novamente.';
  }
  if (erro is FalhaProtocoloLembrete) {
    return switch (erro.motivo) {
      MotivoFalhaProtocolo.sessaoIndisponivel =>
        'Não foi possível validar a sessão de notificações. '
            'Nada foi alterado; tente novamente.',
      MotivoFalhaProtocolo.transicaoNaoFechada =>
        'Não foi possível atualizar as notificações com segurança. '
            'Nada foi alterado; tente novamente.',
    };
  }
  return padrao;
}
