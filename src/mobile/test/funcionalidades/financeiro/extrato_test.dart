import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/dominio/categorias.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/dominio/extrato.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/dominio/lancamentos.dart';
import 'package:meus_veiculos/funcionalidades/relatorios/dominio/periodo.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/manutencoes.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/registros.dart';

DateTime dia(int d, [int m = 12]) => DateTime(2026, m, d, 12);

Abastecimento abast(String id, int c, DateTime d, {String v = 'v1'}) =>
    Abastecimento(
      id: id,
      veiculoId: v,
      posto: 'Posto Exemplo',
      dataHora: d,
      km: 100,
      combustivel: Combustivel.etanol,
      quantidadeMilesimos: 1000,
      precoMilesimos: 1000,
      totalCentavos: c,
      tanqueCheio: true,
    );

Manutencao manut(String id, int c, DateTime d, {String v = 'v1'}) => Manutencao(
  id: id,
  veiculoId: v,
  dataHora: d,
  km: 100,
  tipo: TipoManutencao.preventiva,
  categoria: CategoriaManutencao.oleo,
  totalCentavos: c,
  oficina: 'Oficina do Exemplo',
);

Despesa desp(
  String id,
  int c,
  DateTime d, {
  String v = 'v1',
  CategoriaFinanceira cat = CategoriaDespesa.seguro,
  String? estab,
}) => Despesa(
  id: id,
  veiculoId: v,
  dataHora: d,
  categoria: cat,
  valorCentavos: c,
  estabelecimento: estab,
);

Receita rec(
  String id,
  int c,
  DateTime d, {
  String v = 'v1',
  CategoriaFinanceira cat = CategoriaReceita.entregas,
}) => Receita(
  id: id,
  veiculoId: v,
  dataHora: d,
  categoria: cat,
  valorCentavos: c,
);

void main() {
  final itens = montarExtrato(
    abastecimentos: [abast('a1', 26000, dia(5))],
    manutencoes: [manut('m1', 31000, dia(8))],
    despesas: [
      desp('d1', 18990, dia(10), estab: 'Seguradora Exemplo'),
      desp('d2', 8250, dia(2), v: 'v2', cat: CategoriaDespesa.pedagios),
    ],
    receitas: [
      rec('r1', 62000, dia(15)),
      rec('r2', 15000, dia(16), cat: CategoriaReceita.reembolsos),
    ],
  );

  test('ordem do mais recente ao mais antigo, com os quatro tipos', () {
    expect(itens.map((i) => i.id), ['r2', 'r1', 'd1', 'm1', 'a1', 'd2']);
    expect(itens.map((i) => i.tipo).toSet(), TipoExtrato.values.toSet());
  });

  test('sinais: saídas negativas, entradas positivas, com rótulo do tipo', () {
    final por = {for (final i in itens) i.id: i};
    expect(por['d1']!.sinal, '−');
    expect(por['a1']!.sinal, '−');
    expect(por['m1']!.sinal, '−');
    expect(por['r1']!.sinal, '+');
    expect(por['d1']!.valorComSinal, -18990);
    expect(por['r1']!.valorComSinal, 62000);
    expect(por['d1']!.tipo.rotulo, 'Despesa');
    expect(por['r1']!.tipo.rotulo, 'Receita');
    expect(por['a1']!.tipo.rotulo, 'Combustível');
    expect(por['m1']!.tipo.rotulo, 'Manutenção');
  });

  test('não duplica lançamentos repetidos pela fonte', () {
    final dup = montarExtrato(
      despesas: [desp('d1', 100, dia(1)), desp('d1', 100, dia(1))],
      receitas: [rec('d1', 100, dia(1))], // mesmo id, outro tipo: é outro item
    );
    expect(dup.length, 2);
  });

  test('empate de data mantém a ordem de entrada', () {
    final e = montarExtrato(
      despesas: [desp('x', 1, dia(1)), desp('y', 1, dia(1))],
    );
    expect(e.map((i) => i.id), ['x', 'y']);
  });

  test('filtro por veículo, período, tipo e categoria', () {
    expect(
      filtrarExtrato(
        itens,
        const FiltroExtrato(veiculoId: 'v2'),
      ).map((i) => i.id),
      ['d2'],
    );
    final nov = filtrarExtrato(
      itens,
      FiltroExtrato(periodo: Periodo.mensal(2026, 11)),
    );
    expect(nov, isEmpty);
    expect(
      filtrarExtrato(
        itens,
        const FiltroExtrato(tipo: TipoExtrato.receita),
      ).map((i) => i.id),
      ['r2', 'r1'],
    );
    expect(
      filtrarExtrato(
        itens,
        FiltroExtrato(categoriaChave: CategoriaDespesa.pedagios.chave),
      ).map((i) => i.id),
      ['d2'],
    );
    expect(
      filtrarExtrato(
        itens,
        FiltroExtrato(
          tipo: TipoExtrato.despesa,
          veiculoId: 'v1',
          periodo: Periodo.mensal(2026, 12),
        ),
      ).map((i) => i.id),
      ['d1'],
    );
  });

  test('busca por estabelecimento, categoria, oficina e valor, sem acento', () {
    List<String> ids(String b) => filtrarExtrato(
      itens,
      FiltroExtrato(busca: b),
    ).map((i) => i.id).toList();
    expect(ids('seguradora'), ['d1']);
    expect(ids('PEDAGIOS'), ['d2']);
    expect(ids('oficina do'), ['m1']);
    expect(ids('posto'), ['a1']);
    expect(ids('620,00'), ['r1']);
    expect(ids('reembolso'), ['r2']);
    expect(ids('inexistente'), isEmpty);
  });

  test('títulos usam a categoria na ausência de descrição', () {
    final d = itens.firstWhere((i) => i.id == 'd1');
    expect(d.titulo, 'Seguro');
  });

  test('reembolso é identificado no extrato', () {
    expect(itens.firstWhere((i) => i.id == 'r2').reembolso, isTrue);
    expect(itens.firstWhere((i) => i.id == 'r1').reembolso, isFalse);
  });

  test('totais: despesas incluem combustível e manutenção; saldo = r − d', () {
    final t = totaisDoExtrato(itens);
    expect(t.despesasCentavos, 26000 + 31000 + 18990 + 8250);
    expect(t.receitasCentavos, 77000);
    expect(t.saldoCentavos, 77000 - 84240);
  });

  test('categorias do filtro vêm só dos itens, em ordem alfabética', () {
    final c = categoriasDoExtrato(itens);
    expect(c.map((e) => e.rotulo), [
      'Entregas',
      'Etanol',
      'Óleo e lubrificantes',
      'Pedágios',
      'Reembolso',
      'Seguro',
    ]);
  });

  test('formatarReaisExtrato', () {
    expect(formatarReaisExtrato(5), '0,05');
    expect(formatarReaisExtrato(123456), '1.234,56');
  });
}
