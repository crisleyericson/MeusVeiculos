import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart'
    show GeneratedDatabase, MigrationStrategy, Table, TableInfo, Value;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart';

import 'fixtures/base_fixture_migracao.dart';
import 'fixtures/generated_migrations/schema.dart';
import 'fixtures/generated_migrations/schema_v1.dart' as v1;
import 'fixtures/generated_migrations/schema_v2.dart' as v2;

class _LeitorCruV6 extends GeneratedDatabase {
  _LeitorCruV6(super.e);

  @override
  int get schemaVersion => 6;

  @override
  Iterable<TableInfo<Table, Object?>> get allTables => const [];

  @override
  MigrationStrategy get migration =>
      MigrationStrategy(onCreate: (_) async {}, onUpgrade: (_, _, _) async {});
}

Future<Map<String, List<String>>> _despejarTabelasV6(
  GeneratedDatabase db,
) async {
  const tabelas = [
    'veiculos',
    'veiculo_combustiveis',
    'leituras_odometro',
    'abastecimentos',
    'postos',
    'manutencoes',
  ];
  return {
    for (final t in tabelas)
      t: [
        for (final row
            in await db.customSelect('SELECT * FROM $t ORDER BY id').get())
          // `despesa_id` só existe a partir do schema 8 (sempre nula aqui).
          jsonEncode(Map.of(row.data)..remove('despesa_id')),
      ],
  };
}

Future<({int versao, Set<String> tabelas, Map<String, List<String>> dados})>
_inspecionarBancoV6(File arquivo) async {
  final db = _LeitorCruV6(NativeDatabase(arquivo));
  try {
    final versao =
        (await db.customSelect('PRAGMA user_version').getSingle())
                .data
                .values
                .first
            as int;
    final tabelas = {
      for (final row
          in await db
              .customSelect(
                "SELECT name FROM sqlite_master WHERE type = 'table'",
              )
              .get())
        row.data['name'] as String,
    };
    final dados = await _despejarTabelasV6(db);
    return (versao: versao, tabelas: tabelas, dados: dados);
  } finally {
    await db.close();
  }
}

void main() {
  group('Durabilidade real do BancoLocal (schemaVersion 1)', () {
    late Directory diretorioTemporario;

    setUp(() {
      diretorioTemporario = Directory.systemTemp.createTempSync(
        'meus_veiculos_teste_',
      );
    });

    tearDown(() {
      diretorioTemporario.deleteSync(recursive: true);
    });

    test(
      'DevePreservarRegistroEIdOpacoAoFecharEReabrirOMesmoArquivo',
      () async {
        final arquivo = File('${diretorioTemporario.path}/banco_teste.sqlite');

        final primeiro = BancoLocal.comExecutor(NativeDatabase(arquivo));
        expect(primeiro.schemaVersion, 8);
        final id = await primeiro.inserirVeiculo();
        await primeiro.close();

        final segundo = BancoLocal.comExecutor(NativeDatabase(arquivo));
        final veiculo = await segundo.buscarVeiculoPorId(id);
        await segundo.close();

        expect(veiculo, isNotNull);
        expect(veiculo!.id, id);
        expect(veiculo.ativo, isTrue);
        expect(veiculo.principal, isFalse);
      },
    );

    test(
      'DeveMigrarDoSchema6RealDoCommitBfc9849Para8PreservandoTodosOsRegistros',
      () async {
        final fixture = File(
          'test/nucleo/armazenamento/fixtures/banco_v6_bfc9849.sqlite',
        );
        expect(
          fixture.existsSync(),
          isTrue,
          reason: 'Fixture binária real produzida pelo código histórico da 1.4.0 (bfc9849) deve existir.',
        );
        final arquivo = File('${diretorioTemporario.path}/mig_6_7_real.sqlite');
        fixture.copySync(arquivo.path);

        // Abre uma inspeção crua antes da migração para comprovar que o arquivo
        // é genuinamente v6 (sem lembretes nem notificacoes_lembretes).
        // Nota: usamos Database/sqlite3 indiretamente apenas após abrir, ou
        // verificamos no primeiro upgrade usando uma cópia de referência?
        // Para capturar o despejo pré-migração sem disparar onUpgrade do BancoLocal,
        // lemos via drift NativeDatabase em um banco somente-leitura? Melhor:
        // vamos abrir com schemaVersion = 6 via classe auxiliar ou verificar
        // diretamente com o banco v6 antes da migração.
        final antes = await _inspecionarBancoV6(arquivo);
        expect(antes.versao, 6);
        expect(antes.tabelas, isNot(contains('lembretes')));
        expect(antes.tabelas, isNot(contains('notificacoes_lembretes')));
        expect(antes.dados['veiculos'], hasLength(1));
        expect(antes.dados['veiculo_combustiveis'], hasLength(2));
        expect(antes.dados['leituras_odometro'], hasLength(3));
        expect(antes.dados['abastecimentos'], hasLength(1));
        expect(antes.dados['postos'], hasLength(1));
        expect(antes.dados['manutencoes'], hasLength(1));

        // Agora abre com o BancoLocal atual (schema 8) executando a migração real 6 -> 8.
        final b = BancoLocal.comExecutor(NativeDatabase(arquivo));
        try {
          final depois = await _despejarTabelasV6(b);
          final lembretesLinhas = await b.select(b.lembretes).get();
          final notifLinhas = await b.select(b.notificacoesLembretes).get();
          final estadoEscopoLinhas = await b
              .select(b.estadoNotificacoesEscopo)
              .get();
          final versao =
              (await b.customSelect('PRAGMA user_version').getSingle())
                  .data
                  .values
                  .first;
          final indices = [
            for (final row
                in await b
                    .customSelect(
                      "SELECT name FROM sqlite_master WHERE type = 'index'",
                    )
                    .get())
              row.data['name'] as String,
          ];

          expect(versao, 8);
          expect(depois, antes.dados);
          expect(lembretesLinhas, isEmpty);
          expect(notifLinhas, isEmpty);
          expect(estadoEscopoLinhas, isEmpty);
          expect(indices, contains('lembretes_veiculo_idx'));
          expect(indices, contains('lembretes_origem_unica'));
          expect(indices, contains('notificacoes_lembretes_chave_unica'));
          expect(indices, contains('notificacoes_lembretes_escopo_idx'));
          expect(indices, contains('estado_notificacoes_escopo_opaco_unico'));

          // Revisão dos critérios criada nas duas tabelas (schema 7 nunca publicado:
          // não existe coluna de assinatura).
          final colunas = [
            for (final row
                in await b
                    .customSelect('PRAGMA table_info(notificacoes_lembretes)')
                    .get())
              row.data['name'] as String,
          ];
          expect(colunas, contains('revisao_criterios'));
          expect(colunas, isNot(contains('assinatura_criterios')));
          final colunasLembretes = [
            for (final row
                in await b.customSelect('PRAGMA table_info(lembretes)').get())
              row.data['name'] as String,
          ];
          expect(colunasLembretes, contains('revisao_criterios'));
          final idNovo = await b
              .into(b.notificacoesLembretes)
              .insert(
                NotificacoesLembretesCompanion.insert(
                  escopoConta: 'e',
                  lembreteId: 'l',
                  criterio: 'data',
                  estagio: 'proximo',
                ),
              );
          final nova = await (b.select(
            b.notificacoesLembretes,
          )..where((t) => t.id.equals(idNovo))).getSingle();
          // Revisão nula = formato anterior: sempre obsoleta.
          expect(nova.revisaoCriterios, isNull);
          await (b.delete(
            b.notificacoesLembretes,
          )..where((t) => t.id.equals(idNovo))).go();
        } finally {
          await b.close();
        }

        // Reabrir o banco já migrado preserva tudo sem reexecutar migração destrutiva.
        final reaberto = BancoLocal.comExecutor(NativeDatabase(arquivo));
        try {
          final versaoReaberta =
              (await reaberto.customSelect('PRAGMA user_version').getSingle())
                  .data
                  .values
                  .first;
          expect(versaoReaberta, 8);
          expect(await _despejarTabelasV6(reaberto), antes.dados);
        } finally {
          await reaberto.close();
        }
      },
    );

    test('DeveMigrarDoSchema1Para8PreservandoVeiculoExistente', () async {
      final arquivo = File('${diretorioTemporario.path}/mig_1_7.sqlite');
      var b = BancoLocal.comExecutor(NativeDatabase(arquivo));
      await b.customStatement('DROP TABLE receitas');
      await b.customStatement('DROP TABLE despesas');
      await b.customStatement('DROP TABLE categorias_financeiras');
      await b.customStatement('DROP TABLE estado_notificacoes_escopo');
      await b.customStatement('DROP TABLE notificacoes_lembretes');
      await b.customStatement('DROP TABLE lembretes');
      await b.customStatement('DROP TABLE manutencoes');
      await b.customStatement('DROP TABLE postos');
      await b.customStatement('DROP TABLE abastecimentos');
      await b.customStatement('DROP TABLE leituras_odometro');
      await b.customStatement('DROP TABLE veiculo_combustiveis');
      await b.customStatement('DROP TABLE veiculos');
      await b.customStatement(
        'CREATE TABLE veiculos ('
        'id TEXT NOT NULL PRIMARY KEY, '
        'ativo INTEGER NOT NULL DEFAULT 1, '
        'principal INTEGER NOT NULL DEFAULT 0, '
        'criado_em INTEGER NOT NULL DEFAULT (strftime(\'%s\', \'now\')), '
        'atualizado_em INTEGER NOT NULL DEFAULT (strftime(\'%s\', \'now\'))'
        ')',
      );
      await b.customStatement("INSERT INTO veiculos (id) VALUES ('legado-v1')");
      await b.customStatement('PRAGMA user_version = 1');
      await b.close();

      b = BancoLocal.comExecutor(NativeDatabase(arquivo));
      final veiculo = await b.buscarVeiculoPorId('legado-v1');
      final lembretesLinhas = await b.select(b.lembretes).get();
      final versao = (await b.customSelect('PRAGMA user_version').getSingle())
          .data
          .values
          .first;
      await b.close();

      expect(versao, 8);
      expect(veiculo, isNotNull);
      expect(veiculo!.id, 'legado-v1');
      expect(lembretesLinhas, isEmpty);
    });
  });

  // ATENCAO (D-06): a fixture abaixo e SINTETICA e ISOLADA do schema real de
  // producao. O BancoLocal permanece em schemaVersion = 1, sem nenhuma versao
  // anterior inventada. As versoes "anterior" (1) e "seguinte" (2) existem
  // apenas dentro de BaseFixtureMigracao e servem para comprovar que a
  // infraestrutura de migracao (criar, versionar, preservar dados, reabrir)
  // funciona antes de uma primeira migracao real de producao ser necessaria.
  group('Mecanismo de migracao via fixture sintetica isolada', () {
    late SchemaVerifier verifier;

    setUpAll(() {
      verifier = SchemaVerifier(GeneratedHelper());
    });

    Future<InitializedSchema> prepararBaseNaVersaoAnterior() async {
      final esquema = await verifier.schemaAt(1);
      final bancoAntigo = v1.DatabaseAtV1(esquema.newConnection());
      await bancoAntigo
          .into(bancoAntigo.itensFixtureMigracao)
          .insert(
            v1.ItensFixtureMigracaoCompanion.insert(
              id: 'id-opaco-fixo',
              descricao: 'registro anterior a migracao',
            ),
          );
      await bancoAntigo.close();
      return esquema;
    }

    test(
      'DeveMigrarDaVersaoAnteriorParaASeguintePreservandoIdEDados',
      () async {
        final esquema = await prepararBaseNaVersaoAnterior();

        final banco = BaseFixtureMigracao(esquema.newConnection());
        await verifier.migrateAndValidate(banco, 2);
        await banco.close();

        final verificacao = v2.DatabaseAtV2(esquema.newConnection());
        final itens = await verificacao
            .select(verificacao.itensFixtureMigracao)
            .get();
        await verificacao.close();

        expect(itens, hasLength(1));
        expect(itens.single.id, 'id-opaco-fixo');
        expect(itens.single.descricao, 'registro anterior a migracao');
        expect(itens.single.observacao, isNull);
      },
    );

    test('NaoDeveReexecutarMigracaoDestrutivaAoReabrirBaseJaMigrada', () async {
      final esquema = await prepararBaseNaVersaoAnterior();

      final migrado = BaseFixtureMigracao(esquema.newConnection());
      await verifier.migrateAndValidate(migrado, 2);
      // Grava um valor na coluna nova: se a reabertura refizesse a migracao
      // de forma destrutiva, este valor (ou o registro) se perderia.
      await migrado
          .update(migrado.itensFixtureMigracao)
          .write(
            const ItensFixtureMigracaoCompanion(
              observacao: Value('anotacao pos-migracao'),
            ),
          );
      await migrado.close();

      final reaberto = BaseFixtureMigracao(esquema.newConnection());
      final itens = await reaberto.select(reaberto.itensFixtureMigracao).get();
      final versaoNoArquivo = esquema.rawDatabase
          .select('PRAGMA user_version')
          .first
          .values
          .first;
      await reaberto.close();

      expect(versaoNoArquivo, 2);
      expect(itens, hasLength(1));
      expect(itens.single.id, 'id-opaco-fixo');
      expect(itens.single.descricao, 'registro anterior a migracao');
      expect(itens.single.observacao, 'anotacao pos-migracao');
    });
  });
}
