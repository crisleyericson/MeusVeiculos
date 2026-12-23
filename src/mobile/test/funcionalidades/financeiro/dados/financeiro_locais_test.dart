import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/dados/financeiro_locais.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/dominio/categorias.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/dominio/lancamentos.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/registros_locais.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/registros.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo_repositorio.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart';

final _agora = DateTime(2026, 12, 22, 12);
DateTime _dia(int d, [int h = 10]) => DateTime(2026, 12, d, h);

void main() {
  late BancoLocal banco;
  late VeiculoRepositorioLocal veiculos;
  late RegistrosLocais registros;
  late FinanceiroLocais fin;
  late String v;
  late List<String> notificacoes;

  ({
    VeiculoRepositorioLocal veiculos,
    RegistrosLocais registros,
    FinanceiroLocais fin,
  })
  escopoDe({String? issuer, String? subject}) {
    final vr = VeiculoRepositorioLocal(banco, issuer: issuer, subject: subject);
    final rg = RegistrosLocais(
      vr,
      agora: () => _agora,
      aoMudarOdometro: (id) async => notificacoes.add(id),
    );
    return (veiculos: vr, registros: rg, fin: FinanceiroLocais(rg));
  }

  Future<String> cadastrar(
    VeiculoRepositorioLocal r, {
    String placa = 'ABC1D23',
  }) async {
    await r.cadastrar(
      CadastroVeiculo(
        apelido: 'Pulse $placa',
        marca: 'Fiat',
        modelo: 'Pulse',
        ano: 2024,
        placaNormalizada: placa,
        odometroInicialKm: 27000,
        dataLeituraInicial: _dia(1),
      ),
    );
    return (await r.listarAtivos())
        .firstWhere((x) => x.placaNormalizada == placa)
        .id;
  }

  DadosDespesa despesa({
    int? km,
    DateTime? quando,
    CategoriaFinanceira categoria = CategoriaDespesa.seguro,
    int valor = 18990,
    String? descricao,
    String? motivo,
  }) => DadosDespesa(
    dataHora: quando ?? _dia(10),
    categoria: categoria,
    valorCentavos: valor,
    descricao: descricao,
    km: km,
    motivoCorrecao: motivo,
  );

  DadosReceita receita({
    CategoriaFinanceira categoria = CategoriaReceita.entregas,
    int valor = 62000,
    DateTime? quando,
    String? descricao,
  }) => DadosReceita(
    dataHora: quando ?? _dia(15),
    categoria: categoria,
    valorCentavos: valor,
    descricao: descricao,
  );

  Future<int> contar(String tabela, [String onde = '1=1']) async =>
      (await banco
              .customSelect('SELECT COUNT(*) c FROM $tabela WHERE $onde')
              .getSingle())
          .read<int>('c');

  setUp(() async {
    notificacoes = [];
    banco = BancoLocal.comExecutor(NativeDatabase.memory());
    final e = escopoDe();
    veiculos = e.veiculos;
    registros = e.registros;
    fin = e.fin;
    v = await cadastrar(veiculos);
    notificacoes.clear();
  });

  tearDown(() => banco.close());

  group('Despesa e odômetro vinculado', () {
    test(
      'sem odômetro: grava, lista e não cria leitura nem notifica',
      () async {
        final id = await fin.salvarDespesa(v, despesa());
        final lista = await fin.listarDespesas(v);
        expect(lista.single.id, id);
        expect(lista.single.km, isNull);
        expect(lista.single.valorCentavos, 18990);
        expect(await contar('leituras_odometro', "origem = 'despesa'"), 0);
        expect(notificacoes, isEmpty);
      },
    );

    test('com odômetro: leitura vinculada vira a última e notifica', () async {
      final id = await fin.salvarDespesa(v, despesa(km: 27900));
      final lista = await fin.listarDespesas(v);
      expect(lista.single.km, 27900);
      expect(await registros.odometroAtual(v), 27900);
      final l = (await registros.listarLeituras(v)).first;
      expect(l.origem, OrigemLeitura.despesa);
      expect(await contar('leituras_odometro', "despesa_id = '$id'"), 1);
      expect(notificacoes, [v]);
    });

    test(
      'retroativo coerente é aceito; regressão é recusada sem gravar',
      () async {
        await fin.salvarDespesa(v, despesa(km: 27600, quando: _dia(20)));
        await fin.salvarDespesa(v, despesa(km: 27300, quando: _dia(15)));
        expect(await contar('despesas'), 2);
        await expectLater(
          fin.salvarDespesa(v, despesa(km: 27100, quando: _dia(21))),
          throwsA(isA<OdometroRecusado>()),
        );
        expect(await contar('despesas'), 2);
        expect(await contar('leituras_odometro', "origem = 'despesa'"), 2);
      },
    );

    test('correção explícita grava despesa e leitura com o motivo', () async {
      await fin.salvarDespesa(v, despesa(km: 27600, quando: _dia(20)));
      await fin.salvarDespesa(
        v,
        despesa(km: 27100, quando: _dia(21), motivo: 'Painel trocado'),
      );
      expect(
        (await fin.listarDespesas(v)).first.motivoCorrecao,
        'Painel trocado',
      );
    });

    test('falha ao gravar a leitura desfaz também a despesa', () async {
      await banco.customStatement(
        'CREATE TRIGGER falha BEFORE INSERT ON leituras_odometro '
        "BEGIN SELECT RAISE(ABORT, 'falha simulada'); END",
      );
      await expectLater(
        fin.salvarDespesa(v, despesa(km: 27900)),
        throwsA(anything),
      );
      expect(await contar('despesas'), 0);
      expect(notificacoes, isEmpty);
    });

    test(
      'edição adiciona e depois remove o odômetro sem tocar em outros',
      () async {
        final id = await fin.salvarDespesa(v, despesa());
        final antes = await contar('leituras_odometro', 'excluido_em IS NULL');
        await fin.salvarDespesa(v, despesa(km: 28000), id: id);
        expect((await fin.listarDespesas(v)).single.km, 28000);
        expect(
          await contar('leituras_odometro', 'excluido_em IS NULL'),
          antes + 1,
        );
        await fin.salvarDespesa(v, despesa(), id: id);
        expect((await fin.listarDespesas(v)).single.km, isNull);
        expect(await contar('leituras_odometro', 'excluido_em IS NULL'), antes);
        expect(
          await contar(
            'leituras_odometro',
            "despesa_id = '$id' AND excluido_em IS NOT NULL",
          ),
          1,
        );
        expect(notificacoes.length, 2);
        // Reinformar cria nova leitura (índice parcial libera o vínculo).
        await fin.salvarDespesa(v, despesa(km: 28100), id: id);
        expect((await fin.listarDespesas(v)).single.km, 28100);
      },
    );

    test('editar sem mexer no odômetro mantém a leitura', () async {
      final id = await fin.salvarDespesa(v, despesa(km: 27900));
      notificacoes.clear();
      await fin.salvarDespesa(v, despesa(km: 27900, valor: 20000), id: id);
      expect((await fin.listarDespesas(v)).single.valorCentavos, 20000);
      expect(await contar('leituras_odometro', "despesa_id = '$id'"), 1);
    });

    test(
      'excluir e desfazer com odômetro: leitura sai e volta junto',
      () async {
        final id = await fin.salvarDespesa(v, despesa(km: 27900));
        await fin.excluirDespesa(id);
        expect(await fin.listarDespesas(v), isEmpty);
        expect(await registros.odometroAtual(v), 27000);
        await fin.desfazerExclusaoDespesa(id);
        expect((await fin.listarDespesas(v)).single.km, 27900);
        expect(await registros.odometroAtual(v), 27900);
      },
    );

    test('desfazer em conflito mantém a despesa excluída', () async {
      final id = await fin.salvarDespesa(
        v,
        despesa(km: 27900, quando: _dia(10)),
      );
      await fin.excluirDespesa(id);
      await registros.registrarLeitura(v, km: 27500, dataHora: _dia(12));
      await expectLater(
        fin.desfazerExclusaoDespesa(id),
        throwsA(isA<OdometroRecusado>()),
      );
      expect(await fin.listarDespesas(v), isEmpty);
      expect(
        await contar('despesas', "id = '$id' AND excluido_em IS NOT NULL"),
        1,
      );
      expect(
        await contar(
          'leituras_odometro',
          "despesa_id = '$id' AND excluido_em IS NULL",
        ),
        0,
      );
    });

    test('desfazer sem odômetro volta sem criar leitura', () async {
      final id = await fin.salvarDespesa(v, despesa());
      await fin.excluirDespesa(id);
      await fin.desfazerExclusaoDespesa(id);
      expect((await fin.listarDespesas(v)).single.id, id);
      expect(await contar('leituras_odometro', "origem = 'despesa'"), 0);
    });

    test('desfazer não ressuscita leitura removida antes por edição', () async {
      final id = await fin.salvarDespesa(v, despesa(km: 27900));
      await fin.salvarDespesa(v, despesa(), id: id); // remove a leitura
      await fin.excluirDespesa(id);
      await fin.desfazerExclusaoDespesa(id);
      expect((await fin.listarDespesas(v)).single.km, isNull);
      expect(
        await contar(
          'leituras_odometro',
          "despesa_id = '$id' AND excluido_em IS NULL",
        ),
        0,
      );
    }, skip: false);

    test('excluir e desfazer repetidos são idempotentes', () async {
      final id = await fin.salvarDespesa(v, despesa(km: 27900));
      await fin.excluirDespesa(id);
      await fin.excluirDespesa(id);
      await fin.desfazerExclusaoDespesa(id);
      await fin.desfazerExclusaoDespesa(id);
      expect((await fin.listarDespesas(v)).single.km, 27900);
    });

    test('falha do hook de lembretes não reverte a gravação', () async {
      final r = RegistrosLocais(
        veiculos,
        agora: () => _agora,
        aoMudarOdometro: (_) async => throw StateError('falha'),
      );
      final f = FinanceiroLocais(r);
      await f.salvarDespesa(v, despesa(km: 27900));
      expect((await f.listarDespesas(v)).single.km, 27900);
    });
  });

  group('Validações', () {
    test('recusas sem gravar nada', () async {
      final casos = <DadosDespesa>[
        despesa(quando: _dia(23)), // futura
        despesa(valor: 0),
        despesa(valor: -5),
        despesa(categoria: CategoriaDespesa.outros),
        despesa(categoria: CategoriaDespesa.outros, descricao: '   '),
        despesa(categoria: CategoriaReceita.entregas), // tipo errado
      ];
      for (final c in casos) {
        await expectLater(
          fin.salvarDespesa(v, c),
          throwsA(isA<RegistroInvalido>()),
        );
      }
      expect(await contar('despesas'), 0);
      await expectLater(
        fin.salvarDespesa(v, despesa(quando: _dia(23))),
        throwsA(
          isA<RegistroInvalido>().having(
            (e) => e.mensagem,
            'mensagem',
            'A data e a hora não podem ser futuras.',
          ),
        ),
      );
    });

    test('veículo inexistente e edição de id desconhecido', () async {
      await expectLater(
        fin.salvarDespesa('nao-existe', despesa()),
        throwsA(isA<RegistroInvalido>()),
      );
      await expectLater(
        fin.salvarDespesa(v, despesa(), id: 'nao-existe'),
        throwsA(isA<RegistroInvalido>()),
      );
      await expectLater(
        fin.salvarReceita('nao-existe', receita()),
        throwsA(isA<RegistroInvalido>()),
      );
    });

    test('valores em centavos inteiros, até o teto', () async {
      await fin.salvarDespesa(v, despesa(valor: 999999999));
      await expectLater(
        fin.salvarDespesa(v, despesa(valor: 1000000000)),
        throwsA(isA<RegistroInvalido>()),
      );
    });
  });

  group('Receita', () {
    test('grava, lista, edita e nunca mexe em leituras', () async {
      final leituras = await contar('leituras_odometro');
      final id = await fin.salvarReceita(
        v,
        receita(descricao: 'Entregas da semana'),
      );
      await fin.salvarReceita(v, receita(valor: 70000), id: id);
      final r = (await fin.listarReceitas(v)).single;
      expect(r.valorCentavos, 70000);
      await fin.excluirReceita(id);
      expect(await fin.listarReceitas(v), isEmpty);
      await fin.desfazerExclusaoReceita(id);
      expect((await fin.listarReceitas(v)).single.id, id);
      expect(await contar('leituras_odometro'), leituras);
      expect(notificacoes, isEmpty);
    });

    test('recusas: Outras sem descrição, futura, valor', () async {
      for (final c in [
        receita(categoria: CategoriaReceita.outras),
        receita(quando: _dia(23)),
        receita(valor: 0),
        receita(categoria: CategoriaDespesa.seguro),
      ]) {
        await expectLater(
          fin.salvarReceita(v, c),
          throwsA(isA<RegistroInvalido>()),
        );
      }
      expect(await contar('receitas'), 0);
    });
  });

  group('Categorias', () {
    test(
      'criar, nome duplicado (acento/caixa/inicial) e tipos separados',
      () async {
        final c = await fin.criarCategoria(
          TipoLancamento.despesa,
          ' rastreador ',
        );
        expect(c.nome, 'Rastreador');
        for (final nome in [
          'RASTREADOR',
          'rastreadór',
          'seguro',
          'Pedágios',
          'pedagios',
        ]) {
          await expectLater(
            fin.criarCategoria(TipoLancamento.despesa, nome),
            throwsA(isA<RegistroInvalido>()),
          );
        }
        // Mesmo nome em outro tipo é permitido.
        await fin.criarCategoria(TipoLancamento.receita, 'Rastreador');
        expect((await fin.listarCategorias()).length, 2);
        await expectLater(
          fin.criarCategoria(TipoLancamento.despesa, 'x'),
          throwsA(isA<RegistroInvalido>()),
        );
      },
    );

    test(
      'unicidade vale no escopo local (identidade nula) e por conta',
      () async {
        await fin.criarCategoria(TipoLancamento.despesa, 'Rastreador');
        // O índice do banco recusa o duplicado mesmo burlando a validação.
        await expectLater(
          banco.customStatement(
            'INSERT INTO categorias_financeiras (id, tipo, nome, nome_normalizado) '
            "VALUES ('dup', 'despesa', 'Rastreador', 'rastreador')",
          ),
          throwsA(anything),
        );
        final a = escopoDe(issuer: 'https://idp', subject: 'conta-a');
        final b = escopoDe(issuer: 'https://idp', subject: 'conta-b');
        await a.fin.criarCategoria(TipoLancamento.despesa, 'Rastreador');
        await b.fin.criarCategoria(TipoLancamento.despesa, 'Rastreador');
        await expectLater(
          a.fin.criarCategoria(TipoLancamento.despesa, 'rastreador'),
          throwsA(isA<RegistroInvalido>()),
        );
      },
    );

    test('renomear reflete no histórico; arquivar mantém e reativa', () async {
      final c = await fin.criarCategoria(TipoLancamento.despesa, 'Rastreador');
      for (var i = 0; i < 3; i++) {
        await fin.salvarDespesa(v, despesa(categoria: c, quando: _dia(5 + i)));
      }
      await fin.renomearCategoria(c.id, 'Rastreamento');
      expect(
        (await fin.listarDespesas(v)).map((d) => d.categoria.rotulo).toSet(),
        {'Rastreamento'},
      );
      await expectLater(
        fin.renomearCategoria(c.id, 'Seguro'),
        throwsA(isA<RegistroInvalido>()),
      );
      await fin.renomearCategoria(c.id, 'Rastreamento'); // própria: ok

      await fin.arquivarCategoria(c.id);
      expect((await fin.listarDespesas(v)).length, 3);
      final arquivada = (await fin.listarCategorias()).single;
      expect(arquivada.ativa, isFalse);
      // Novo lançamento recusado; nome continua reservado.
      await expectLater(
        fin.salvarDespesa(v, despesa(categoria: arquivada)),
        throwsA(isA<RegistroInvalido>()),
      );
      await expectLater(
        fin.criarCategoria(TipoLancamento.despesa, 'Rastreamento'),
        throwsA(isA<RegistroInvalido>()),
      );
      // Edição mantém a categoria arquivada; trocar é possível; voltar não.
      final id = (await fin.listarDespesas(v)).first.id;
      await fin.salvarDespesa(
        v,
        despesa(categoria: arquivada, valor: 100),
        id: id,
      );
      await fin.salvarDespesa(v, despesa(valor: 100), id: id);
      await expectLater(
        fin.salvarDespesa(v, despesa(categoria: arquivada), id: id),
        throwsA(isA<RegistroInvalido>()),
      );
      await fin.reativarCategoria(c.id);
      await fin.salvarDespesa(v, despesa(categoria: c));
    });

    test('categoria de tipo errado ou inexistente é recusada', () async {
      final r = await fin.criarCategoria(TipoLancamento.receita, 'Frete');
      await expectLater(
        fin.salvarDespesa(v, despesa(categoria: r)),
        throwsA(isA<RegistroInvalido>()),
      );
      await expectLater(
        fin.salvarDespesa(
          v,
          despesa(
            categoria: const CategoriaPersonalizada(
              id: 'fantasma',
              tipo: TipoLancamento.despesa,
              nome: 'Fantasma',
            ),
          ),
        ),
        throwsA(isA<RegistroInvalido>()),
      );
      await expectLater(
        fin.renomearCategoria('fantasma', 'Algo'),
        throwsA(isA<RegistroInvalido>()),
      );
      await expectLater(
        fin.arquivarCategoria('fantasma'),
        throwsA(isA<RegistroInvalido>()),
      );
    });
  });

  group('Isolamento', () {
    test('entre contas, veículos e escopo local', () async {
      final a = escopoDe(issuer: 'https://idp', subject: 'conta-a');
      final b = escopoDe(issuer: 'https://idp', subject: 'conta-b');
      final va = await cadastrar(a.veiculos, placa: 'AAA1A11');
      final vb = await cadastrar(b.veiculos, placa: 'BBB2B22');
      final catA = await a.fin.criarCategoria(
        TipoLancamento.despesa,
        'Rastreador',
      );
      final idA = await a.fin.salvarDespesa(
        va,
        despesa(km: 27900, categoria: catA),
      );
      final rA = await a.fin.salvarReceita(va, receita());

      // Conta B e escopo local não enxergam nada da A.
      expect(await b.fin.listarDespesas(va), isEmpty);
      expect(await b.fin.listarReceitas(va), isEmpty);
      expect(await fin.listarDespesas(va), isEmpty);
      expect((await b.fin.listarCategorias()), isEmpty);
      expect((await fin.listarCategorias()), isEmpty);

      // Nem alterar: veículo, lançamento e categoria de outra conta.
      await expectLater(
        b.fin.salvarDespesa(va, despesa()),
        throwsA(isA<RegistroInvalido>()),
      );
      await expectLater(
        b.fin.salvarDespesa(vb, despesa(), id: idA),
        throwsA(isA<RegistroInvalido>()),
      );
      await expectLater(
        b.fin.excluirDespesa(idA),
        throwsA(isA<RegistroInvalido>()),
      );
      await expectLater(
        b.fin.excluirReceita(rA),
        throwsA(isA<RegistroInvalido>()),
      );
      await expectLater(
        b.fin.renomearCategoria(catA.id, 'Outro'),
        throwsA(isA<RegistroInvalido>()),
      );
      await expectLater(
        b.fin.arquivarCategoria(catA.id),
        throwsA(isA<RegistroInvalido>()),
      );
      await expectLater(
        b.fin.salvarDespesa(vb, despesa(categoria: catA)),
        throwsA(isA<RegistroInvalido>()),
      );
      expect((await a.fin.listarDespesas(va)).single.km, 27900);

      // Lançamentos do mesmo escopo, de outro veículo, não se misturam.
      final v2 = await cadastrar(a.veiculos, placa: 'AAA2A22');
      expect(await a.fin.listarDespesas(v2), isEmpty);
    });

    test(
      'integridade referencial do banco (gatilhos) contra gravação cruzada',
      () async {
        final a = escopoDe(issuer: 'https://idp', subject: 'conta-a');
        final va = await cadastrar(a.veiculos, placa: 'AAA1A11');
        final idA = await a.fin.salvarDespesa(va, despesa(km: 27900));
        // Leitura de despesa apontando para despesa de outro veículo/escopo.
        await expectLater(
          banco.customStatement(
            'INSERT INTO leituras_odometro (id, veiculo_id, data_hora, km, origem, despesa_id) '
            "VALUES ('x', '$v', 0, 1, 'despesa', '$idA')",
          ),
          throwsA(anything),
        );
        // Despesa de outro escopo com veículo da conta A.
        await expectLater(
          banco.customStatement(
            'INSERT INTO despesas (id, veiculo_id, data_hora, categoria_padrao, valor_centavos) '
            "VALUES ('y', '$va', 0, 'seguro', 100)",
          ),
          throwsA(anything),
        );
      },
    );
  });
}
