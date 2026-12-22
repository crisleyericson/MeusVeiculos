import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/dominio/categorias.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/dominio/lancamentos.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/dominio/repositorio.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo.dart';

final data = DateTime(2026, 12, 10, 14, 30);

DadosDespesa despesa({
  CategoriaFinanceira categoria = CategoriaDespesa.seguro,
  int valor = 18990,
  String? descricao,
  int? km,
  String? motivo,
  String? obs,
  String? estab,
}) => DadosDespesa(
  dataHora: data,
  categoria: categoria,
  valorCentavos: valor,
  descricao: descricao,
  km: km,
  motivoCorrecao: motivo,
  observacao: obs,
  estabelecimento: estab,
);

DadosReceita receita({
  CategoriaFinanceira categoria = CategoriaReceita.entregas,
  int valor = 62000,
  String? descricao,
}) => DadosReceita(
  dataHora: data,
  categoria: categoria,
  valorCentavos: valor,
  descricao: descricao,
);

void main() {
  group('data futura (F11)', () {
    final agora = DateTime(2026, 12, 22, 9, 5);
    DadosDespesa emDespesa(DateTime d) => DadosDespesa(
      dataHora: d,
      categoria: CategoriaDespesa.seguro,
      valorCentavos: 100,
    );
    DadosReceita emReceita(DateTime d) => DadosReceita(
      dataHora: d,
      categoria: CategoriaReceita.entregas,
      valorCentavos: 100,
    );

    test('agora, passado e folga de um minuto são aceitos', () {
      for (final d in [
        agora,
        agora.subtract(const Duration(days: 400)),
        agora.add(const Duration(seconds: 59)),
      ]) {
        expect(validarDespesa(emDespesa(d), agora: agora), isNull);
        expect(validarReceita(emReceita(d), agora: agora), isNull);
      }
    });

    test('futuro é recusado em despesa e receita', () {
      for (final d in [
        agora.add(const Duration(minutes: 2)),
        DateTime(2026, 12, 23),
        DateTime(2027, 1, 1),
      ]) {
        expect(validarDespesa(emDespesa(d), agora: agora), contains('futuras'));
        expect(validarReceita(emReceita(d), agora: agora), contains('futuras'));
      }
    });
  });

  group('despesa', () {
    test('mínima é válida: descrição, odômetro e extras opcionais', () {
      expect(validarDespesa(despesa()), isNull);
    });

    test('valor estritamente positivo', () {
      expect(validarDespesa(despesa(valor: 0)), contains('maior que zero'));
      expect(validarDespesa(despesa(valor: -1)), contains('maior que zero'));
      expect(validarDespesa(despesa(valor: 1)), isNull);
      expect(validarDespesa(despesa(valor: valorMaximoCentavos)), isNull);
      expect(
        validarDespesa(despesa(valor: valorMaximoCentavos + 1)),
        isNotNull,
      );
    });

    test('descrição obrigatória só em "Outros"', () {
      expect(
        validarDespesa(despesa(categoria: CategoriaDespesa.outros)),
        contains('Outros'),
      );
      expect(
        validarDespesa(
          despesa(categoria: CategoriaDespesa.outros, descricao: '   '),
        ),
        isNotNull,
      );
      expect(
        validarDespesa(
          despesa(categoria: CategoriaDespesa.outros, descricao: 'Chaveiro'),
        ),
        isNull,
      );
      expect(validarDespesa(despesa(categoria: CategoriaDespesa.ipva)), isNull);
    });

    test('sem descrição o título é a categoria', () {
      expect(despesa().titulo, 'Seguro');
      expect(despesa(descricao: '  ').titulo, 'Seguro');
      expect(despesa(descricao: ' Parcela 3 ').titulo, 'Parcela 3');
      final pers = CategoriaPersonalizada(
        id: '1',
        tipo: TipoLancamento.despesa,
        nome: 'Rastreador',
      );
      expect(despesa(categoria: pers).titulo, 'Rastreador');
    });

    test('categoria de receita é recusada em despesa', () {
      expect(
        validarDespesa(despesa(categoria: CategoriaReceita.entregas)),
        contains('não é de despesa'),
      );
    });

    test(
      'categoria arquivada: recusada em novo, aceita se já era a gravada',
      () {
        final arq = CategoriaPersonalizada(
          id: '1',
          tipo: TipoLancamento.despesa,
          nome: 'Vaga',
          ativa: false,
        );
        expect(validarDespesa(despesa(categoria: arq)), contains('arquivada'));
        expect(validarDespesa(despesa(categoria: arq), anterior: arq), isNull);
        expect(
          validarDespesa(
            despesa(categoria: arq),
            anterior: CategoriaDespesa.seguro,
          ),
          isNotNull,
        );
      },
    );

    test('odômetro opcional: nunca é inventado', () {
      expect(despesa().km, isNull);
      expect(despesa().normalizada().km, isNull);
      expect(validarDespesa(despesa(km: -5)), isNotNull);
      expect(validarDespesa(despesa(km: 0)), isNull);
    });

    test('motivo de correção só com odômetro', () {
      expect(validarDespesa(despesa(motivo: 'Painel trocado')), isNotNull);
      expect(
        validarDespesa(despesa(km: 100, motivo: 'Painel trocado')),
        isNull,
      );
      expect(
        despesa(motivo: 'x').normalizada().motivoCorrecao,
        isNull,
        reason: 'sem km o motivo é descartado ao normalizar',
      );
    });

    test('limites de texto', () {
      expect(validarDespesa(despesa(descricao: 'a' * 121)), isNotNull);
      expect(validarDespesa(despesa(descricao: 'a' * 120)), isNull);
      expect(validarDespesa(despesa(estab: 'a' * 81)), isNotNull);
      expect(validarDespesa(despesa(obs: 'a' * 501)), isNotNull);
      expect(validarDespesa(despesa(obs: 'a' * 500)), isNull);
    });

    test('normalizar remove espaços e transforma vazio em nulo', () {
      final n = despesa(descricao: '  ', obs: ' x ', estab: '').normalizada();
      expect(n.descricao, isNull);
      expect(n.observacao, 'x');
      expect(n.estabelecimento, isNull);
    });
  });

  group('receita', () {
    test('mínima é válida; sem odômetro', () {
      expect(validarReceita(receita()), isNull);
    });

    test('valor estritamente positivo', () {
      expect(validarReceita(receita(valor: 0)), isNotNull);
      expect(validarReceita(receita(valor: -100)), isNotNull);
    });

    test('descrição obrigatória em "Outras receitas" (F13)', () {
      expect(
        validarReceita(receita(categoria: CategoriaReceita.outras)),
        contains('descrição'),
      );
      expect(
        validarReceita(
          receita(categoria: CategoriaReceita.outras, descricao: '   '),
        ),
        contains('descrição'),
      );
      expect(
        validarReceita(
          receita(categoria: CategoriaReceita.outras, descricao: 'Venda'),
        ),
        isNull,
      );
      expect(validarReceita(receita()), isNull);
    });

    test('título pela categoria e reembolso distinto', () {
      expect(receita().titulo, 'Entregas');
      expect(receita().reembolso, isFalse);
      expect(receita(categoria: CategoriaReceita.reembolsos).reembolso, isTrue);
      final personalizada = CategoriaPersonalizada(
        id: '1',
        tipo: TipoLancamento.receita,
        nome: 'Gorjetas',
      );
      expect(receita(categoria: personalizada).reembolso, isFalse);
    });

    test('categoria de despesa é recusada em receita', () {
      expect(
        validarReceita(receita(categoria: CategoriaDespesa.ipva)),
        contains('não é de receita'),
      );
    });
  });

  test('forma de pagamento (provisória F2) tolera valor desconhecido', () {
    expect(FormaPagamento.porNome('pix'), FormaPagamento.pix);
    expect(FormaPagamento.porNome('cheque'), isNull);
  });

  group('veículo padrão', () {
    Veiculo v(String id, {bool ativo = true, bool principal = false}) =>
        Veiculo(id: id, ativo: ativo, principal: principal);

    test(
      'prefere o ativo selecionado, depois o principal, depois o primeiro',
      () {
        final lista = [v('a'), v('b', principal: true), v('c')];
        expect(veiculoPadrao(lista, idAtivo: 'c')!.id, 'c');
        expect(veiculoPadrao(lista, idAtivo: 'zzz')!.id, 'b');
        expect(veiculoPadrao([v('a'), v('c')])!.id, 'a');
      },
    );

    test('ignora inativos; sem ativos devolve nulo', () {
      expect(veiculoPadrao([v('a', ativo: false)]), isNull);
      expect(
        veiculoPadrao([v('a', ativo: false), v('b')], idAtivo: 'a')!.id,
        'b',
      );
      expect(veiculoPadrao(const []), isNull);
    });
  });
}
