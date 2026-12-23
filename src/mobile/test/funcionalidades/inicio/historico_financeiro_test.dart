import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/dominio/categorias.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/dominio/lancamentos.dart';
import 'package:meus_veiculos/funcionalidades/inicio/dominio/historico.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/registros.dart';

/// A.7: despesas e receitas na linha do tempo, com km anulável.
void main() {
  DateTime d(int dia, [int h = 10]) => DateTime(2026, 12, dia, h);

  final despesaSemKm = Despesa(
    id: 'd1',
    veiculoId: 'v',
    dataHora: d(10),
    categoria: CategoriaDespesa.seguro,
    valorCentavos: 18990,
    estabelecimento: 'Seguradora Exemplo',
  );
  final despesaComKm = Despesa(
    id: 'd2',
    veiculoId: 'v',
    dataHora: d(12),
    categoria: CategoriaDespesa.pedagios,
    valorCentavos: 800,
    km: 27900,
  );
  final receita = Receita(
    id: 'r1',
    veiculoId: 'v',
    dataHora: d(11),
    categoria: CategoriaReceita.entregas,
    valorCentavos: 62000,
    origem: 'Cliente Exemplo',
  );
  final leituras = [
    Leitura(
      id: 'l1',
      dataHora: d(12),
      km: 27900,
      origem: OrigemLeitura.despesa,
    ),
    Leitura(id: 'l0', dataHora: d(1), km: 27000, origem: OrigemLeitura.inicial),
  ];

  final eventos = montarHistorico(
    const [],
    leituras,
    const [],
    [despesaSemKm, despesaComKm],
    [receita],
  );

  test('km ausente é nulo (nunca zero); despesa com odômetro mostra o km', () {
    expect(eventos.whereType<EventoReceita>().single.km, isNull);
    expect(
      eventos.whereType<EventoDespesa>().firstWhere((e) => e.id == 'd1').km,
      isNull,
    );
    expect(
      eventos.whereType<EventoDespesa>().firstWhere((e) => e.id == 'd2').km,
      27900,
    );
  });

  test('ordem cronológica decrescente e a leitura da despesa não repete', () {
    expect(eventos.map((e) => e.id), ['d2', 'r1', 'd1', 'l0']);
    expect(eventos.where((e) => e.id == 'l1'), isEmpty);
  });

  test('categorias distintas por tipo de lançamento', () {
    expect(eventos.map((e) => e.categoria).toSet(), {
      CategoriaHistorico.despesa,
      CategoriaHistorico.receita,
      CategoriaHistorico.odometro,
    });
  });

  test('filtro por categoria e busca sem km não quebram', () {
    expect(
      filtrarHistorico(
        eventos,
        categoria: CategoriaHistorico.receita,
      ).map((e) => e.id),
      ['r1'],
    );
    expect(filtrarHistorico(eventos, busca: 'seguradora').map((e) => e.id), [
      'd1',
    ]);
    expect(filtrarHistorico(eventos, busca: 'cliente').map((e) => e.id), [
      'r1',
    ]);
    expect(filtrarHistorico(eventos, busca: 'pedágios').map((e) => e.id), [
      'd2',
    ]);
    // O km só casa onde existe.
    expect(filtrarHistorico(eventos, busca: '27.900').map((e) => e.id), ['d2']);
    expect(filtrarHistorico(eventos, busca: 'zzz'), isEmpty);
  });

  test('exclusão/edição: o histórico reflete a lista recebida', () {
    final sem = montarHistorico(const [], const [], const [], [despesaComKm]);
    expect(sem.map((e) => e.id), ['d2']);
    expect(montarHistorico(const [], const []), isEmpty);
  });
}
