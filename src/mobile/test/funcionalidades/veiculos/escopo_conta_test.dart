import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart';

void main() {
  test('conflito de placa reverte integralmente a vinculação', () async {
    final banco = BancoLocal.comExecutor(NativeDatabase.memory());
    addTearDown(banco.close);
    await banco
        .into(banco.veiculos)
        .insert(
          VeiculosCompanion.insert(
            id: 'legado',
            placaNormalizada: const Value('ABC1234'),
          ),
        );
    await banco
        .into(banco.veiculos)
        .insert(
          VeiculosCompanion.insert(
            id: 'conta',
            issuer: const Value('https://id.invalid'),
            subject: const Value('a'),
            placaNormalizada: const Value('ABC1234'),
          ),
        );
    final conta = VeiculoRepositorioLocal(
      banco,
      issuer: 'https://id.invalid',
      subject: 'a',
    );
    await expectLater(
      conta.vincularLegados(confirmado: true),
      throwsA(anything),
    );
    expect((await banco.buscarVeiculoPorId('legado'))!.issuer, isNull);
    expect((await conta.listarAtivos()).single.id, 'conta');
  });

  test('migra v2 preservando legado e isola as contas', () async {
    final executor = NativeDatabase.memory(
      setup: (db) {
        db.execute(
          'CREATE TABLE veiculos (id TEXT NOT NULL PRIMARY KEY, ativo INTEGER NOT NULL DEFAULT 1, principal INTEGER NOT NULL DEFAULT 0, criado_em INTEGER NOT NULL DEFAULT (CAST(strftime(\'%s\', CURRENT_TIMESTAMP) AS INTEGER)), atualizado_em INTEGER NOT NULL DEFAULT (CAST(strftime(\'%s\', CURRENT_TIMESTAMP) AS INTEGER)), apelido TEXT, marca TEXT, modelo TEXT, ano INTEGER, odometro_inicial_km INTEGER, placa_normalizada TEXT)',
        );
        db.execute(
          'CREATE UNIQUE INDEX veiculos_placa_normalizada_unica ON veiculos (placa_normalizada)',
        );
        db.execute(
          "INSERT INTO veiculos (id, placa_normalizada) VALUES ('legado', 'ABC1234')",
        );
        db.execute('PRAGMA user_version = 2');
      },
    );
    final banco = BancoLocal.comExecutor(executor);
    addTearDown(banco.close);
    final a = VeiculoRepositorioLocal(
      banco,
      issuer: 'https://id.invalid',
      subject: 'a',
    );
    final b = VeiculoRepositorioLocal(
      banco,
      issuer: 'https://id.invalid',
      subject: 'b',
    );
    expect(await a.listarAtivos(), isEmpty);
    expect(await b.listarAtivos(), isEmpty);
    expect((await banco.buscarVeiculoPorId('legado'))!.issuer, isNull);
    await expectLater(a.vincularLegados(confirmado: false), throwsStateError);
    expect(await a.vincularLegados(confirmado: true), 1);
    expect(await a.vincularLegados(confirmado: true), 0);
    expect((await a.listarAtivos()).single.id, 'legado');
    expect(await b.listarAtivos(), isEmpty);
    await expectLater(b.inativar('legado'), throwsStateError);
    await banco
        .into(banco.veiculos)
        .insert(
          VeiculosCompanion.insert(
            id: 'outro',
            issuer: const Value('https://id.invalid'),
            subject: const Value('b'),
            placaNormalizada: const Value('ABC1234'),
          ),
        );
    await a.definirPrincipal('legado');
    await b.definirPrincipal('outro');
    expect((await a.listarAtivos()).single.principal, isTrue);
    expect((await b.listarAtivos()).single.principal, isTrue);
  });
}
