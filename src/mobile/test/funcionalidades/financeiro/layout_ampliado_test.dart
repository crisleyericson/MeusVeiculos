import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/apresentacao/formulario_financeiro_page.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/dominio/categorias.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/registros.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo.dart';

import 'repositorio_fake.dart';

/// Acabamento visual: em tela estreita ou com fonte ampliada o formulário
/// empilha Data/Hora e não trunca rótulos nem a última leitura do odômetro.
void main() {
  Future<RepositorioFake> abrir(
    WidgetTester tester, {
    required Size tela,
    double fonte = 1,
  }) async {
    tester.view.physicalSize = tela;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = RepositorioFake(
      leituras: [
        Leitura(
          id: 'l1',
          dataHora: DateTime(2026, 12, 20),
          km: 52300,
          origem: OrigemLeitura.avulsa,
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(fonte)),
          child: child!,
        ),
        home: FormularioFinanceiroPage(
          repositorio: repo,
          tipo: TipoLancamento.despesa,
          veiculos: const [
            Veiculo(id: 'v1', ativo: true, principal: true, apelido: 'Fit'),
          ],
          agora: () => DateTime(2026, 12, 22, 9, 5),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return repo;
  }

  testWidgets('tela normal: Data e Hora lado a lado, rótulos completos', (
    tester,
  ) async {
    await abrir(tester, tela: const Size(800, 3200));
    expect(find.byKey(const Key('data_hora_lado_a_lado')), findsOneWidget);
    expect(find.byKey(const Key('data_hora_empilhadas')), findsNothing);
    expect(find.text('Odômetro (opcional)'), findsOneWidget);
    expect(find.byKey(const Key('nota_opcionais')), findsNothing);
  });

  testWidgets('fonte 200% em 360 dp: empilha Data/Hora sem quebrar o ano', (
    tester,
  ) async {
    await abrir(tester, tela: const Size(360, 4000), fonte: 2);
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('data_hora_empilhadas')), findsOneWidget);
    final data = find.text('22/12/2026');
    expect(data, findsOneWidget);
    // Uma linha de 32 px de fonte: sem quebra do ano em duas linhas.
    expect(tester.getSize(data).height, lessThan(50));
    expect(find.text('09:05'), findsOneWidget);
  });

  testWidgets('fonte 200%: odômetro e rótulos sem truncar informação', (
    tester,
  ) async {
    await abrir(tester, tela: const Size(360, 4000), fonte: 2);
    // Última leitura completa, fora do campo (que a truncava).
    final ultima = find.byKey(const Key('ultima_leitura'));
    expect(ultima, findsOneWidget);
    expect(tester.widget<Text>(ultima).data, 'Última leitura: 52.300 km');
    expect(tester.widget<Text>(ultima).overflow, isNull);
    // Rótulos curtos + nota única em vez de "(opcional)" truncado.
    expect(find.text('Odômetro'), findsOneWidget);
    expect(find.text('Estabelecimento'), findsOneWidget);
    expect(find.text('Observações'), findsOneWidget);
    expect(find.text('Forma de pagamento'), findsOneWidget);
    expect(find.byKey(const Key('nota_opcionais')), findsOneWidget);
    expect(find.text('Valor *'), findsOneWidget);
  });
}
