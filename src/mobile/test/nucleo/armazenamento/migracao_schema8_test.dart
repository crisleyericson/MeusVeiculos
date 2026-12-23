import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart'
    show GeneratedDatabase, MigrationStrategy, Table, TableInfo;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/registros.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart';

/// Schema 8 (B.2): tabelas financeiras, `despesa_id` e gatilhos de integridade.
/// Dados 100% fictícios. Fixtures: `banco_v6_bfc9849` (1.4.0) e
/// `banco_v7_c16ec04` (gerada pelo código anterior à B.2, schema 7).

const _fixV6 = 'test/nucleo/armazenamento/fixtures/banco_v6_bfc9849.sqlite';
const _fixV7 = 'test/nucleo/armazenamento/fixtures/banco_v7_c16ec04.sqlite';

class _LeitorCru extends GeneratedDatabase {
  _LeitorCru(super.e, this._versaoEsperada);
  final int _versaoEsperada;
  // Igual à versão do arquivo: o Drift não migra nem regrava `user_version`.
  @override
  int get schemaVersion => _versaoEsperada;
  @override
  Iterable<TableInfo<Table, Object?>> get allTables => const [];
  @override
  MigrationStrategy get migration =>
      MigrationStrategy(onCreate: (_) async {}, onUpgrade: (_, _, _) async {});
}

const _tabelasV6 = [
  'veiculos',
  'veiculo_combustiveis',
  'leituras_odometro',
  'abastecimentos',
  'postos',
  'manutencoes',
];
const _tabelasV7 = [
  ..._tabelasV6,
  'lembretes',
  'notificacoes_lembretes',
  'estado_notificacoes_escopo',
];
const _tabelasNovas = ['categorias_financeiras', 'despesas', 'receitas'];

/// Despeja as linhas (JSON, ordenadas por rowid) ignorando `despesa_id`,
/// que só existe a partir do schema 8.
Future<Map<String, List<String>>> _despejar(
  GeneratedDatabase db,
  List<String> tabelas,
) async {
  final saida = <String, List<String>>{};
  for (final t in tabelas) {
    final linhas = await db
        .customSelect('SELECT * FROM $t ORDER BY rowid')
        .get();
    saida[t] = [
      for (final l in linhas) jsonEncode(Map.of(l.data)..remove('despesa_id')),
    ];
  }
  return saida;
}

Future<int> _versao(GeneratedDatabase db) async =>
    (await db.customSelect('PRAGMA user_version').getSingle()).data.values.first
        as int;

Future<Set<String>> _nomes(GeneratedDatabase db, String tipo) async => {
  for (final r
      in await db
          .customSelect("SELECT name FROM sqlite_master WHERE type = '$tipo'")
          .get())
    r.data['name'] as String,
};

Future<int> _contar(GeneratedDatabase db, String tabela) async =>
    (await db.customSelect('SELECT COUNT(*) AS n FROM $tabela').getSingle())
            .data['n']
        as int;

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('mv_schema8_'));
  tearDown(() => tmp.deleteSync(recursive: true));

  Future<({int versao, Set<String> tabelas, Map<String, List<String>> dados})>
  inspecionar(File f, List<String> tabelas, int versao) async {
    final db = _LeitorCru(NativeDatabase(f), versao);
    try {
      return (
        versao: await _versao(db),
        tabelas: await _nomes(db, 'table'),
        dados: await _despejar(db, tabelas),
      );
    } finally {
      await db.close();
    }
  }

  File copiar(String origem, String nome) {
    final f = File('${tmp.path}/$nome.sqlite');
    File(origem).copySync(f.path);
    return f;
  }

  void exigirEstruturaNova(Set<String> indices, Set<String> gatilhos) {
    expect(
      indices,
      containsAll([
        'categorias_financeiras_nome_local',
        'categorias_financeiras_nome_conta',
        'despesas_veiculo_idx',
        'despesas_categoria_idx',
        'receitas_veiculo_idx',
        'receitas_categoria_idx',
        'leituras_odometro_despesa_unica',
      ]),
    );
    expect(
      gatilhos,
      containsAll([
        'despesas_integridade_ins',
        'despesas_integridade_upd',
        'receitas_integridade_ins',
        'receitas_integridade_upd',
        'leituras_odometro_despesa_ins',
        'leituras_odometro_despesa_upd',
      ]),
    );
  }

  group('Migração aditiva para o schema 8', () {
    test(
      '7 → 8 preserva todos os registros e acrescenta a estrutura',
      () async {
        final f = copiar(_fixV7, 'v7');
        final antes = await inspecionar(f, _tabelasV7, 7);
        expect(antes.versao, 7);
        expect(antes.tabelas, isNot(contains('despesas')));
        expect(antes.dados['veiculos'], hasLength(2));
        expect(antes.dados['leituras_odometro'], hasLength(5));
        expect(antes.dados['lembretes'], hasLength(1));
        expect(antes.dados['notificacoes_lembretes'], hasLength(1));

        final b = BancoLocal.comExecutor(NativeDatabase(f));
        try {
          expect(await _versao(b), 8);
          expect(await _despejar(b, _tabelasV7), antes.dados);
          for (final t in _tabelasNovas) {
            expect(await _contar(b, t), 0, reason: t);
          }
          // Nenhuma leitura existente ganhou vínculo.
          expect(
            await b
                .customSelect(
                  'SELECT COUNT(*) AS n FROM leituras_odometro '
                  'WHERE despesa_id IS NOT NULL',
                )
                .getSingle()
                .then((r) => r.data['n']),
            0,
          );
          // Origens anteriores continuam lidas pelo enum.
          final origens = [
            for (final l in await b.select(b.leiturasOdometro).get())
              OrigemLeitura.values.byName(l.origem),
          ];
          expect(
            origens,
            unorderedEquals([
              OrigemLeitura.inicial,
              OrigemLeitura.inicial,
              OrigemLeitura.abastecimento,
              OrigemLeitura.manutencao,
              OrigemLeitura.avulsa,
            ]),
          );
          exigirEstruturaNova(
            await _nomes(b, 'index'),
            await _nomes(b, 'trigger'),
          );
          // Índices dos lembretes (schema 7) intactos.
          expect(
            await _nomes(b, 'index'),
            containsAll(['lembretes_veiculo_idx', 'lembretes_origem_unica']),
          );
        } finally {
          await b.close();
        }

        // Reabrir não repete nem perde nada.
        final r = BancoLocal.comExecutor(NativeDatabase(f));
        try {
          expect(await _versao(r), 8);
          expect(await _despejar(r, _tabelasV7), antes.dados);
        } finally {
          await r.close();
        }
      },
    );

    test('6 → 8 (fixture real 1.4.0) preserva registros e cria tudo', () async {
      final f = copiar(_fixV6, 'v6');
      final antes = await inspecionar(f, _tabelasV6, 6);
      expect(antes.versao, 6);
      expect(antes.tabelas, isNot(contains('lembretes')));
      expect(antes.dados['leituras_odometro'], hasLength(3));

      final b = BancoLocal.comExecutor(NativeDatabase(f));
      try {
        expect(await _versao(b), 8);
        expect(await _despejar(b, _tabelasV6), antes.dados);
        for (final t in [..._tabelasNovas, 'lembretes']) {
          expect(await _contar(b, t), 0, reason: t);
        }
        exigirEstruturaNova(
          await _nomes(b, 'index'),
          await _nomes(b, 'trigger'),
        );
      } finally {
        await b.close();
      }
    });

    test('1 → 8 preserva o veículo legado e cria a estrutura', () async {
      final f = File('${tmp.path}/v1.sqlite');
      var b = BancoLocal.comExecutor(NativeDatabase(f));
      for (final t in [
        'receitas',
        'despesas',
        'categorias_financeiras',
        'estado_notificacoes_escopo',
        'notificacoes_lembretes',
        'lembretes',
        'manutencoes',
        'postos',
        'abastecimentos',
        'leituras_odometro',
        'veiculo_combustiveis',
        'veiculos',
      ]) {
        await b.customStatement('DROP TABLE $t');
      }
      await b.customStatement(
        'CREATE TABLE veiculos (id TEXT NOT NULL PRIMARY KEY, '
        'ativo INTEGER NOT NULL DEFAULT 1, principal INTEGER NOT NULL DEFAULT 0, '
        "criado_em INTEGER NOT NULL DEFAULT (strftime('%s', 'now')), "
        "atualizado_em INTEGER NOT NULL DEFAULT (strftime('%s', 'now')))",
      );
      await b.customStatement("INSERT INTO veiculos (id) VALUES ('legado-v1')");
      await b.customStatement('PRAGMA user_version = 1');
      await b.close();

      b = BancoLocal.comExecutor(NativeDatabase(f));
      try {
        expect(await _versao(b), 8);
        expect((await b.buscarVeiculoPorId('legado-v1'))!.id, 'legado-v1');
        for (final t in [..._tabelasNovas, 'lembretes']) {
          expect(await _contar(b, t), 0, reason: t);
        }
        final colunas = [
          for (final r
              in await b
                  .customSelect('PRAGMA table_info(leituras_odometro)')
                  .get())
            r.data['name'] as String,
        ];
        expect(colunas.where((c) => c == 'despesa_id'), hasLength(1));
        exigirEstruturaNova(
          await _nomes(b, 'index'),
          await _nomes(b, 'trigger'),
        );
      } finally {
        await b.close();
      }
    });

    test('banco novo nasce no schema 8 com a mesma estrutura', () async {
      final b = BancoLocal.comExecutor(
        NativeDatabase(File('${tmp.path}/n.db')),
      );
      try {
        await b.inserirVeiculo();
        expect(b.schemaVersion, 8);
        expect(await _versao(b), 8);
        expect(await _nomes(b, 'table'), containsAll(_tabelasNovas));
        exigirEstruturaNova(
          await _nomes(b, 'index'),
          await _nomes(b, 'trigger'),
        );
      } finally {
        await b.close();
      }
    });

    test('ordem e valores persistidos de OrigemLeitura não mudam', () {
      expect(OrigemLeitura.values.map((o) => o.name).toList(), [
        'inicial',
        'avulsa',
        'abastecimento',
        'manutencao',
        'despesa',
      ]);
    });
  });

  group('Restrições do schema 8 (SQL cru)', () {
    late BancoLocal b;
    setUp(() async {
      b = BancoLocal.comExecutor(NativeDatabase(File('${tmp.path}/r.db')));
      await b.customStatement(
        "INSERT INTO veiculos (id, apelido) VALUES ('vl', 'Local Ficticio')",
      );
      await b.customStatement(
        "INSERT INTO veiculos (id, issuer, subject, apelido) VALUES "
        "('va', 'https://e.exemplo', 'conta-a', 'A Ficticio')",
      );
      await b.customStatement(
        "INSERT INTO veiculos (id, issuer, subject, apelido) VALUES "
        "('vb', 'https://e.exemplo', 'conta-b', 'B Ficticio')",
      );
    });
    tearDown(() => b.close());

    Future<void> sql(String s) => b.customStatement(s);
    Future<void> rejeita(String s, [Matcher? msg]) async => expectLater(
      sql(s),
      throwsA(
        predicate(
          (e) => msg == null || msg.matches(e.toString(), {}),
          'rejeitado',
        ),
      ),
    );

    String cat(
      String id,
      String tipo,
      String norm, {
      String? i,
      String? s,
      String nome = 'Nome',
    }) =>
        'INSERT INTO categorias_financeiras (id, issuer, subject, tipo, nome, nome_normalizado) '
        "VALUES ('$id', ${i == null ? 'NULL' : "'$i'"}, ${s == null ? 'NULL' : "'$s'"}, '$tipo', '$nome', '$norm')";

    String desp(
      String id,
      String v, {
      String? i,
      String? s,
      int valor = 1000,
      String? padrao = 'ipva',
      String? cid,
    }) =>
        'INSERT INTO despesas (id, issuer, subject, veiculo_id, data_hora, categoria_padrao, categoria_id, valor_centavos) '
        "VALUES ('$id', ${i == null ? 'NULL' : "'$i'"}, ${s == null ? 'NULL' : "'$s'"}, '$v', 1700000000, "
        "${padrao == null ? 'NULL' : "'$padrao'"}, ${cid == null ? 'NULL' : "'$cid'"}, $valor)";

    test(
      'unicidade de categoria no escopo local (conta nula) e por conta',
      () async {
        await sql(cat('c1', 'despesa', 'pedagio especial'));
        // Mesmo nome normalizado, mesmo tipo, escopo local: recusado.
        await rejeita(
          cat('c2', 'despesa', 'pedagio especial', nome: 'Pedágio Especial'),
        );
        // Outro tipo e outro escopo são independentes.
        await sql(cat('c3', 'receita', 'pedagio especial'));
        await sql(
          cat(
            'c4',
            'despesa',
            'pedagio especial',
            i: 'https://e.exemplo',
            s: 'conta-a',
          ),
        );
        await rejeita(
          cat(
            'c5',
            'despesa',
            'pedagio especial',
            i: 'https://e.exemplo',
            s: 'conta-a',
          ),
        );
        await sql(
          cat(
            'c6',
            'despesa',
            'pedagio especial',
            i: 'https://e.exemplo',
            s: 'conta-b',
          ),
        );
        // Categoria arquivada continua reservando o nome.
        await sql(
          "UPDATE categorias_financeiras SET ativa = 0 WHERE id = 'c1'",
        );
        await rejeita(cat('c7', 'despesa', 'pedagio especial'));
        expect(await _contar(b, 'categorias_financeiras'), 4);
      },
    );

    test(
      'escopo parcial (issuer sem subject) e tipo inválido são recusados',
      () async {
        await rejeita(cat('x1', 'despesa', 'a', i: 'https://e.exemplo'));
        await rejeita(cat('x2', 'outro', 'a'));
        await rejeita(cat('x3', 'despesa', ''));
      },
    );

    test(
      'valor em centavos > 0 e ≤ 999.999.999; exatamente uma categoria',
      () async {
        await sql(desp('d1', 'vl'));
        await sql(desp('d2', 'vl', valor: 999999999));
        await rejeita(desp('d3', 'vl', valor: 0));
        await rejeita(desp('d4', 'vl', valor: -1));
        await rejeita(desp('d5', 'vl', valor: 1000000000));
        await rejeita(desp('d6', 'vl', padrao: null));
        await sql(cat('c1', 'despesa', 'x'));
        await rejeita(desp('d7', 'vl', cid: 'c1')); // padrão e personalizada
        await sql(desp('d8', 'vl', padrao: null, cid: 'c1'));
      },
    );

    test('integridade: veículo, categoria, escopo e tipo', () async {
      await sql(
        cat('ca', 'despesa', 'x', i: 'https://e.exemplo', s: 'conta-a'),
      );
      await sql(
        cat('cr', 'receita', 'x', i: 'https://e.exemplo', s: 'conta-a'),
      );
      await sql(cat('cl', 'despesa', 'y'));
      // Válidas.
      await sql(
        desp(
          'ok1',
          'va',
          i: 'https://e.exemplo',
          s: 'conta-a',
          padrao: null,
          cid: 'ca',
        ),
      );
      // Veículo inexistente.
      await rejeita(desp('e1', 'nao-existe'), contains('veiculo'));
      // Veículo de outra conta / local x conta.
      await rejeita(
        desp('e2', 'vb', i: 'https://e.exemplo', s: 'conta-a'),
        contains('veiculo'),
      );
      await rejeita(
        desp('e3', 'vl', i: 'https://e.exemplo', s: 'conta-a'),
        contains('veiculo'),
      );
      await rejeita(desp('e4', 'va'), contains('veiculo'));
      // Categoria de outra conta, do escopo local, de outro tipo ou inexistente.
      await rejeita(
        desp(
          'e5',
          'vb',
          i: 'https://e.exemplo',
          s: 'conta-b',
          padrao: null,
          cid: 'ca',
        ),
        contains('categoria'),
      );
      await rejeita(
        desp(
          'e6',
          'va',
          i: 'https://e.exemplo',
          s: 'conta-a',
          padrao: null,
          cid: 'cl',
        ),
        contains('categoria'),
      );
      await rejeita(
        desp(
          'e7',
          'va',
          i: 'https://e.exemplo',
          s: 'conta-a',
          padrao: null,
          cid: 'cr',
        ),
        contains('categoria'),
      );
      await rejeita(
        desp(
          'e8',
          'va',
          i: 'https://e.exemplo',
          s: 'conta-a',
          padrao: null,
          cid: 'zzz',
        ),
        contains('categoria'),
      );
      // Receita: tipo de categoria é o da receita.
      await sql(
        "INSERT INTO receitas (id, issuer, subject, veiculo_id, data_hora, categoria_id, valor_centavos) "
        "VALUES ('r1', 'https://e.exemplo', 'conta-a', 'va', 1, 'cr', 500)",
      );
      await rejeita(
        "INSERT INTO receitas (id, issuer, subject, veiculo_id, data_hora, categoria_id, valor_centavos) "
        "VALUES ('r2', 'https://e.exemplo', 'conta-a', 'va', 1, 'ca', 500)",
        contains('categoria'),
      );
      // Atualização que quebra o vínculo também é recusada.
      await rejeita(
        "UPDATE despesas SET veiculo_id = 'vb' WHERE id = 'ok1'",
        contains('veiculo'),
      );
      // Exclusão reversível não depende de revalidação nem apaga a linha.
      await sql(
        "UPDATE despesas SET excluido_em = 1700000500 WHERE id = 'ok1'",
      );
      await sql('UPDATE despesas SET excluido_em = NULL WHERE id = \'ok1\'');
      expect(await _contar(b, 'despesas'), 1);
    });

    String leit(
      String id,
      String v,
      String origem, {
      String? did,
      String? i,
      String? s,
      int km = 100,
      bool excl = false,
    }) =>
        'INSERT INTO leituras_odometro (id, issuer, subject, veiculo_id, data_hora, km, origem, despesa_id, excluido_em) '
        "VALUES ('$id', ${i == null ? 'NULL' : "'$i'"}, ${s == null ? 'NULL' : "'$s'"}, '$v', 1700000000, $km, '$origem', "
        "${did == null ? 'NULL' : "'$did'"}, ${excl ? '1700000001' : 'NULL'})";

    test('vínculo despesa ↔ leitura de odômetro', () async {
      await sql(desp('d1', 'vl'));
      await sql(desp('d2', 'vl'));
      await sql(desp('da', 'va', i: 'https://e.exemplo', s: 'conta-a'));
      await sql(leit('l1', 'vl', 'despesa', did: 'd1'));
      // Origem e vínculo andam juntos.
      await rejeita(leit('l2', 'vl', 'despesa'), contains('origem despesa'));
      await rejeita(
        leit('l3', 'vl', 'avulsa', did: 'd2'),
        contains('origem despesa'),
      );
      // Despesa inexistente, de outro veículo ou de outro escopo.
      await rejeita(
        leit('l4', 'vl', 'despesa', did: 'nao-existe'),
        contains('despesa'),
      );
      await rejeita(
        leit(
          'l5',
          'vb',
          'despesa',
          did: 'd2',
          i: 'https://e.exemplo',
          s: 'conta-b',
        ),
        contains('despesa'),
      );
      await rejeita(
        leit(
          'l6',
          'va',
          'despesa',
          did: 'd2',
          i: 'https://e.exemplo',
          s: 'conta-a',
        ),
        contains('despesa'),
      );
      await rejeita(
        leit(
          'l7',
          'va',
          'despesa',
          did: 'd1',
          i: 'https://e.exemplo',
          s: 'conta-a',
        ),
        contains('despesa'),
      );
      // No máximo uma leitura ativa por despesa.
      await rejeita(leit('l8', 'vl', 'despesa', did: 'd1', km: 200));
      // Leitura excluída libera um novo vínculo; a excluída permanece.
      await sql(
        "UPDATE leituras_odometro SET excluido_em = 1700000002 WHERE id = 'l1'",
      );
      await sql(leit('l9', 'vl', 'despesa', did: 'd1', km: 300));
      await sql(
        leit(
          'l10',
          'va',
          'despesa',
          did: 'da',
          i: 'https://e.exemplo',
          s: 'conta-a',
        ),
      );
      // Quebrar o vínculo por UPDATE também é recusado.
      await rejeita(
        "UPDATE leituras_odometro SET despesa_id = 'd2' WHERE id = 'l10'",
        contains('despesa'),
      );
      await rejeita(
        "UPDATE leituras_odometro SET origem = 'avulsa' WHERE id = 'l9'",
        contains('origem despesa'),
      );
      expect(await _contar(b, 'leituras_odometro'), 3);
      // Origens antigas não são afetadas.
      await sql(leit('l11', 'vl', 'avulsa', km: 400));
    });

    test('isolamento entre contas nas consultas por escopo', () async {
      await sql(
        cat('ca', 'despesa', 'a', i: 'https://e.exemplo', s: 'conta-a'),
      );
      await sql(
        cat('cb', 'despesa', 'b', i: 'https://e.exemplo', s: 'conta-b'),
      );
      await sql(cat('cl', 'despesa', 'c'));
      Future<List<String>> ids(String where) async => [
        for (final r
            in await b
                .customSelect(
                  'SELECT id FROM categorias_financeiras WHERE $where ORDER BY id',
                )
                .get())
          r.data['id'] as String,
      ];
      expect(
        await ids("issuer = 'https://e.exemplo' AND subject = 'conta-a'"),
        ['ca'],
      );
      expect(
        await ids("issuer = 'https://e.exemplo' AND subject = 'conta-b'"),
        ['cb'],
      );
      expect(await ids('issuer IS NULL AND subject IS NULL'), ['cl']);
    });
  });
}
