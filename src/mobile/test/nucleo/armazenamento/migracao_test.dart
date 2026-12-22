import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/manutencoes_locais.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/registros_locais.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/manutencoes.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/registros.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo_repositorio.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart';

import 'fixtures/base_fixture_migracao.dart';
import 'fixtures/generated_migrations/schema.dart';
import 'fixtures/generated_migrations/schema_v1.dart' as v1;
import 'fixtures/generated_migrations/schema_v2.dart' as v2;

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
        expect(primeiro.schemaVersion, 7);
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

    test('DeveMigrarDoSchema6Para7PreservandoTodosOsRegistrosExistentes', () async {
      final arquivo = File('${diretorioTemporario.path}/mig_6_7.sqlite');
      var b = BancoLocal.comExecutor(NativeDatabase(arquivo));
      try {
        final v = VeiculoRepositorioLocal(b);
        final r = RegistrosLocais(v, agora: () => DateTime(2026, 12, 22, 12));
        final m = ManutencoesLocais(r);
        final veiculoId = await v.cadastrar(
          CadastroVeiculo(
            apelido: 'Carro',
            marca: 'Fiat',
            modelo: 'Pulse',
            ano: 2024,
            placaNormalizada: 'ABC1D23',
            odometroInicialKm: 10000,
            dataLeituraInicial: DateTime(2026, 12, 20),
            combustiveis: {Combustivel.gasolinaComum, Combustivel.etanol},
          ),
        );
        final postoId = await r.salvarPosto(nome: 'Posto Central');
        await r.salvarAbastecimento(
          veiculoId,
          DadosAbastecimento(
            dataHora: DateTime(2026, 12, 21, 9),
            km: 10300,
            combustivel: Combustivel.gasolinaComum,
            quantidadeMilesimos: 30000,
            precoMilesimos: 6000,
            totalCentavos: 18000,
            tanqueCheio: true,
            postoId: postoId,
          ),
        );
        await m.salvar(
          veiculoId,
          DadosManutencao(
            dataHora: DateTime(2026, 12, 22, 10),
            km: 10500,
            tipo: TipoManutencao.preventiva,
            categoria: CategoriaManutencao.oleo,
            totalCentavos: 20000,
          ),
        );

        Future<Map<String, List<String>>> despejo(BancoLocal db) async {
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
                for (final row in await db
                    .customSelect('SELECT * FROM $t ORDER BY id')
                    .get())
                  jsonEncode(row.data),
              ],
          };
        }

        final antes = await despejo(b);
        expect(antes['veiculos'], hasLength(1));
        expect(antes['veiculo_combustiveis'], hasLength(2));
        expect(antes['leituras_odometro'], hasLength(3));
        expect(antes['abastecimentos'], hasLength(1));
        expect(antes['postos'], hasLength(1));
        expect(antes['manutencoes'], hasLength(1));
        await b.customStatement('DROP TABLE notificacoes_lembretes');
        await b.customStatement('DROP TABLE lembretes');
        await b.customStatement('PRAGMA user_version = 6');
        await b.close();

        b = BancoLocal.comExecutor(NativeDatabase(arquivo));
        final depois = await despejo(b);
        final lembretesLinhas = await b.select(b.lembretes).get();
        final notifLinhas = await b.select(b.notificacoesLembretes).get();
        final versao = (await b.customSelect('PRAGMA user_version').getSingle())
            .data
            .values
            .first;

        expect(versao, 7);
        expect(depois, antes);
        expect(lembretesLinhas, isEmpty);
        expect(notifLinhas, isEmpty);
      } finally {
        await b.close();
      }
    });

    test('DeveMigrarDoSchema1Para7PreservandoVeiculoExistente', () async {
      final arquivo = File('${diretorioTemporario.path}/mig_1_7.sqlite');
      var b = BancoLocal.comExecutor(NativeDatabase(arquivo));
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

      expect(versao, 7);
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
