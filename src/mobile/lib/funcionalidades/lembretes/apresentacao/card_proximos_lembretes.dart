import 'package:flutter/material.dart';

import '../../../nucleo/formatacao/numeros.dart';
import '../../../nucleo/visual/tema.dart';
import '../../veiculos/apresentacao/formatadores_veiculo.dart';
import '../dominio/lembretes.dart';
import 'lembretes_page.dart' show corStatusProximo;

const chaveCardProximosLembretes = Key('card_proximos_lembretes');

/// Cartão compacto na tela inicial exibindo até 3 lembretes ativos prioritários
/// do veículo selecionado + acesso rápido "Ver todos" (L6).
class CardProximosLembretes extends StatelessWidget {
  const CardProximosLembretes({
    required this.avaliacoes,
    required this.aoVerTodos,
    required this.aoNovo,
    required this.aoTocar,
    super.key = chaveCardProximosLembretes,
  });

  final List<AvaliacaoLembrete> avaliacoes;
  final VoidCallback aoVerTodos;
  final VoidCallback aoNovo;
  final ValueChanged<Lembrete> aoTocar;

  Color _cor(StatusLembrete status) => switch (status) {
    StatusLembrete.vencido => Visual.erro,
    StatusLembrete.proximo => corStatusProximo,
    StatusLembrete.emDia => Visual.sucesso,
    StatusLembrete.concluido => Visual.secundario,
  };

  String _subtitulo(AvaliacaoLembrete a) {
    final l = a.lembrete;
    final partes = <String>[];
    if (l.dataAlvo != null) {
      final d = a.diasRestantes;
      if (d != null && d < 0) {
        partes.add('Vencido há ${-d}d');
      } else if (d == 0) {
        partes.add('Vence hoje');
      } else if (d != null) {
        partes.add('Em ${d}d (${formatarData(l.dataAlvo!)})');
      } else {
        partes.add(formatarData(l.dataAlvo!));
      }
    }
    if (l.odometroAlvoKm != null) {
      final km = a.kmRestantes;
      if (km != null && km <= 0) {
        partes.add('${formatarDecimal(l.odometroAlvoKm!, 0)} km (atingido)');
      } else if (km != null) {
        partes.add('Faltam ${formatarDecimal(km, 0)} km');
      } else {
        partes.add('${formatarDecimal(l.odometroAlvoKm!, 0)} km');
      }
    }
    return partes.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final visiveis = avaliacoes.take(3).toList();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Material(
        color: Visual.superficie,
        borderRadius: BorderRadius.circular(Visual.raio),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.notifications_active_outlined,
                    size: 18,
                    color: Visual.azulClaro,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Próximos lembretes',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  TextButton(
                    key: const Key('botao_ver_todos_lembretes'),
                    onPressed: aoVerTodos,
                    child: const Text('Ver todos'),
                  ),
                  IconButton(
                    key: const Key('botao_novo_lembrete_card'),
                    tooltip: 'Novo lembrete',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.add),
                    onPressed: aoNovo,
                  ),
                ],
              ),
              if (visiveis.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 4, bottom: 4),
                  child: Text(
                    'Nenhum lembrete ativo para este veículo.',
                    style: TextStyle(color: Visual.secundario, fontSize: 13),
                  ),
                )
              else
                for (final a in visiveis)
                  InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => aoTocar(a.lembrete),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _cor(a.status),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  a.lembrete.titulo,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  _subtitulo(a),
                                  style: const TextStyle(
                                    color: Visual.secundario,
                                    fontSize: 12,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            a.status.rotulo,
                            style: TextStyle(
                              color: _cor(a.status),
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
