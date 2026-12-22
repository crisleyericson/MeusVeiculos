import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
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
        expect(primeiro.schemaVersion, 6);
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
