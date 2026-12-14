import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/main.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart';

/// Banco fake cujo `close()` sempre falha, para exercitar o caminho de erro
/// do fechamento sem depender de um banco real quebrado.
class _BancoComFalhaNoFechamento extends BancoLocal {
  _BancoComFalhaNoFechamento() : super.comExecutor(NativeDatabase.memory());

  @override
  Future<void> close() async {
    await super.close();
    throw StateError('falha simulada de fechamento');
  }
}

void main() {
  testWidgets(
    'fechamentoBanco completa com sucesso quando close() do banco funciona',
    (tester) async {
      await tester.pumpWidget(
        MeusVeiculosApp(
          criarBanco: () => BancoLocal.comExecutor(NativeDatabase.memory()),
        ),
      );
      await tester.pump();

      final estado = tester.state(find.byType(MeusVeiculosApp))
          as FechamentoBancoObservavel;

      // Dispara o dispose() do widget, que fecha o banco de forma
      // assincrona e fire-and-forget.
      await tester.pumpWidget(const SizedBox());

      await expectLater(estado.fechamentoBanco, completes);
    },
  );

  testWidgets(
    'fechamentoBanco repassa o erro quando close() do banco falha, '
    'sem interromper o dispose()',
    (tester) async {
      await tester.pumpWidget(
        MeusVeiculosApp(criarBanco: _BancoComFalhaNoFechamento.new),
      );
      await tester.pump();

      final estado = tester.state(find.byType(MeusVeiculosApp))
          as FechamentoBancoObservavel;

      // dispose() nao deve lancar nem travar mesmo com close() falhando.
      await tester.pumpWidget(const SizedBox());

      await expectLater(
        estado.fechamentoBanco,
        throwsA(isA<StateError>()),
      );
    },
  );
}
