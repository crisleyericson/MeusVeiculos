import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/inicio/apresentacao/linha_do_tempo.dart';
import 'package:meus_veiculos/funcionalidades/inicio/dominio/historico.dart';
import 'package:meus_veiculos/funcionalidades/relatorios/dominio/indicadores.dart';
import 'package:meus_veiculos/funcionalidades/relatorios/dominio/periodo.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/registros.dart';

var _n = 0;
Leitura _l(DateTime d, int km, {String? correcao}) => Leitura(
  id: 'l${_n++}',
  dataHora: d,
  km: km,
  origem: OrigemLeitura.avulsa,
  motivoCorrecao: correcao,
);

void main() {
  // Mais recente primeiro, como o repositório devolve.
  final comAjuste = [
    _l(DateTime(2026, 11, 10), 1150),
    _l(DateTime(2026, 11, 8), 1100, correcao: 'erro de digitação'),
    _l(DateTime(2026, 11, 5), 1200),
    _l(DateTime(2026, 10, 1), 1000),
  ];
  final semAjuste = [
    _l(DateTime(2026, 11, 10), 1300),
    _l(DateTime(2026, 11, 5), 1200),
    _l(DateTime(2026, 10, 1), 1000),
  ];

  ResumoMensal novembro(List<Leitura> ls) =>
      resumosMensais(const [], ls).firstWhere((r) => r.mes == 11);

  test(
    'resumo mensal herda a qualificação "estimada" da função compartilhada',
    () {
      expect(novembro(comAjuste).distanciaKm, 250);
      expect(novembro(comAjuste).distanciaEstimada, isTrue);
      expect(novembro(semAjuste).distanciaKm, 300);
      expect(novembro(semAjuste).distanciaEstimada, isFalse);
    },
  );

  test('Início e Relatórios coincidem em valor e qualificação', () {
    for (final ls in [comAjuste, semAjuste]) {
      final r = montarRelatorio(
        DadosRelatorio(leituras: ls),
        Periodo.mensal(2026, 11),
        DateTime(2026, 12, 22),
      );
      final inicio = novembro(ls);
      expect(r.atual.distancia.km, inicio.distanciaKm);
      expect(r.atual.distancia.estimada, inicio.distanciaEstimada);
    }
  });

  Future<void> mostrar(WidgetTester tester, ResumoMensal r) =>
      tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: CabecalhoMes(resumo: r)),
        ),
      );

  testWidgets('Início rotula "Percorrido (estimado)" só com ajuste', (
    tester,
  ) async {
    await mostrar(tester, novembro(comAjuste));
    expect(find.text('Percorrido (estimado)'), findsOneWidget);
    expect(find.text('250 km'), findsOneWidget);
    await mostrar(tester, novembro(semAjuste));
    expect(find.text('Percorrido'), findsOneWidget);
    expect(find.text('Percorrido (estimado)'), findsNothing);
  });
}
