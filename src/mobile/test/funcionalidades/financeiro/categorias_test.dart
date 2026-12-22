import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/dominio/categorias.dart';

CategoriaPersonalizada pers(
  String id,
  String nome, {
  TipoLancamento tipo = TipoLancamento.despesa,
  bool ativa = true,
}) => CategoriaPersonalizada(id: id, tipo: tipo, nome: nome, ativa: ativa);

void main() {
  group('categorias iniciais', () {
    test('despesas na ordem aprovada', () {
      expect(CategoriaDespesa.values.map((c) => c.rotulo), [
        'IPVA',
        'Licenciamento',
        'Seguro',
        'Multas',
        'Pedágios',
        'Estacionamento',
        'Lavagem e estética',
        'Financiamento',
        'Documentação',
        'Acessórios',
        'Outros',
      ]);
    });

    test('receitas na ordem aprovada, com reembolso distinto', () {
      expect(CategoriaReceita.values.map((c) => c.rotulo), [
        'Prestação de serviços',
        'Transporte de passageiros',
        'Entregas',
        'Aluguel',
        'Reembolso',
        'Outras receitas',
      ]);
      expect(CategoriaReceita.values.where((c) => c.reembolso), [
        CategoriaReceita.reembolsos,
      ]);
    });

    test('só "Outros" e "Outras receitas" exigem descrição (F13); sem '
        'manutenção nem combustível', () {
      final exigem = <CategoriaFinanceira>[
        ...CategoriaDespesa.values,
        ...CategoriaReceita.values,
      ].where((c) => c.exigeDescricao);
      expect(exigem, [CategoriaDespesa.outros, CategoriaReceita.outras]);
      final rotulos = CategoriaDespesa.values
          .map((c) => c.rotulo.toLowerCase())
          .join('|');
      expect(rotulos, isNot(contains('manuten')));
      expect(rotulos, isNot(contains('combust')));
    });

    test('chaves são únicas e distinguem tipos', () {
      final chaves = <CategoriaFinanceira>[
        ...CategoriaDespesa.values,
        ...CategoriaReceita.values,
      ].map((c) => c.chave).toList();
      expect(chaves.toSet().length, chaves.length);
      expect(CategoriaDespesa.outros.tipo, TipoLancamento.despesa);
      expect(CategoriaReceita.outras.tipo, TipoLancamento.receita);
    });

    test('porNome tolera valor desconhecido', () {
      expect(CategoriaDespesa.porNome('seguro'), CategoriaDespesa.seguro);
      expect(CategoriaDespesa.porNome('xyz'), isNull);
      expect(CategoriaReceita.porNome(null), isNull);
    });
  });

  group('seleção', () {
    final ativa = pers('1', 'Rastreador');
    final arquivada = pers('2', 'Vaga mensal', ativa: false);
    final receita = pers('3', 'Gorjetas', tipo: TipoLancamento.receita);

    test('novo lançamento: iniciais + personalizadas ativas do mesmo tipo', () {
      final lista = categoriasSelecionaveis(TipoLancamento.despesa, [
        ativa,
        arquivada,
        receita,
      ]);
      expect(lista.length, CategoriaDespesa.values.length + 1);
      expect(lista.last, ativa);
      expect(lista.contains(arquivada), isFalse);
      expect(lista.contains(receita), isFalse);
    });

    test('edição mantém a categoria arquivada já gravada', () {
      final lista = categoriasSelecionaveis(TipoLancamento.despesa, [
        ativa,
        arquivada,
      ], mantida: arquivada);
      expect(lista.last, arquivada);
    });

    test('mantida de outro tipo é ignorada', () {
      final lista = categoriasSelecionaveis(
        TipoLancamento.despesa,
        [],
        mantida: receita,
      );
      expect(lista.length, CategoriaDespesa.values.length);
    });

    test('resolver encontra arquivadas e iniciais; desconhecida é nula', () {
      expect(resolverCategoria('personalizada:2', [arquivada]), arquivada);
      expect(resolverCategoria('despesa:ipva', []), CategoriaDespesa.ipva);
      expect(resolverCategoria('personalizada:9', [arquivada]), isNull);
    });
  });

  group('nome de categoria', () {
    test('normaliza espaços, caixa e acento', () {
      expect(normalizarNomeCategoria('  AÇÃO   Rápida '), 'acao rapida');
    });

    test('recusa duplicidade com espaços e caixa diferentes', () {
      final existentes = [pers('1', 'Rastreador')];
      expect(
        validarNomeCategoria(
          ' rastreador ',
          TipoLancamento.despesa,
          existentes,
        ),
        isNotNull,
      );
      expect(
        validarNomeCategoria('RASTREADOR', TipoLancamento.despesa, existentes),
        contains('Rastreador'),
      );
    });

    test('recusa nome de categoria inicial do mesmo tipo', () {
      expect(
        validarNomeCategoria('seguro', TipoLancamento.despesa, []),
        contains('Seguro'),
      );
      expect(
        validarNomeCategoria('lavagem  e ESTETICA', TipoLancamento.despesa, []),
        isNotNull,
      );
    });

    test('mesmo nome é permitido em tipos diferentes', () {
      final existentes = [pers('1', 'Rastreador')];
      expect(
        validarNomeCategoria('Rastreador', TipoLancamento.receita, existentes),
        isNull,
      );
      // "Reembolso" é inicial de receita, mas livre em despesa.
      expect(
        validarNomeCategoria('Reembolso', TipoLancamento.despesa, []),
        isNull,
      );
    });

    test('arquivadas também bloqueiam o nome', () {
      final existentes = [pers('1', 'Vaga', ativa: false)];
      expect(
        validarNomeCategoria('vaga', TipoLancamento.despesa, existentes),
        contains('arquivada'),
      );
    });

    test('renomear ignora a própria categoria', () {
      final existentes = [pers('1', 'Rastreador')];
      expect(
        validarNomeCategoria(
          'RASTREADOR',
          TipoLancamento.despesa,
          existentes,
          ignorarId: '1',
        ),
        isNull,
      );
    });

    test('limites de tamanho', () {
      expect(validarNomeCategoria('A', TipoLancamento.despesa, []), isNotNull);
      expect(validarNomeCategoria('  ', TipoLancamento.despesa, []), isNotNull);
      expect(
        validarNomeCategoria('x' * 31, TipoLancamento.despesa, []),
        isNotNull,
      );
      expect(
        validarNomeCategoria('x' * 30, TipoLancamento.despesa, []),
        isNull,
      );
    });

    test('nome gravado compacta espaços e capitaliza', () {
      expect(nomeCategoriaGravado('  vaga   mensal '), 'Vaga mensal');
    });
  });

  test('arquivar e reativar não alteram identidade nem nome', () {
    final c = pers('1', 'Rastreador');
    final arq = c.copiaCom(ativa: false);
    expect(arq.arquivada, isTrue);
    expect(arq.chave, c.chave);
    expect(arq.copiaCom(ativa: true).arquivada, isFalse);
    expect(c.copiaCom(nome: 'Rastreamento').rotulo, 'Rastreamento');
  });
}
