import 'package:flutter/widgets.dart';

import '../dados/notificacoes_lembretes.dart';

/// Disponibiliza o [ServicoNotificacoesLembretes] da área ativa para telas
/// filhas sem alterar assinaturas de telas compartilhadas.
class EscopoNotificacoesLembretes extends InheritedWidget {
  const EscopoNotificacoesLembretes({
    super.key,
    required this.servico,
    required super.child,
  });

  final ServicoNotificacoesLembretes servico;

  static ServicoNotificacoesLembretes? talvezDe(BuildContext context) =>
      context
          .getInheritedWidgetOfExactType<EscopoNotificacoesLembretes>()
          ?.servico;

  @override
  bool updateShouldNotify(EscopoNotificacoesLembretes oldWidget) =>
      servico != oldWidget.servico;
}
