import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/registros_locais.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/registros.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart'
    hide Veiculo;

/// Banco como o gravado pelo app 1.0 (schema 2) e 1.1.0 (schema 3).
NativeDatabase instalado(int versao, [File? arquivo]) {
  void preparar(dynamic db) {
    if (db.select('PRAGMA user_version').first.values.first != 0) return;
    final conta = versao >= 3 ? ', issuer TEXT, subject TEXT' : '';
    db.execute(
      'CREATE TABLE veiculos (id TEXT NOT NULL PRIMARY KEY, ativo INTEGER NOT NULL DEFAULT 1, principal INTEGER NOT NULL DEFAULT 0, criado_em INTEGER NOT NULL DEFAULT 0, atualizado_em INTEGER NOT NULL DEFAULT 0, apelido TEXT, marca TEXT, modelo TEXT, ano INTEGER, odometro_inicial_km INTEGER, placa_normalizada TEXT$conta)',
    );
    if (versao == 2) {
      db.execute(
        'CREATE UNIQUE INDEX veiculos_placa_normalizada_unica ON veiculos (placa_normalizada)',
      );
    } else {
      db.execute(
        'CREATE UNIQUE INDEX veiculos_placa_legado ON veiculos (placa_normalizada) WHERE issuer IS NULL AND subject IS NULL',
      );
      db.execute(
        'CREATE UNIQUE INDEX veiculos_placa_conta ON veiculos (issuer, subject, placa_normalizada) WHERE issuer IS NOT NULL AND subject IS NOT NULL',
      );
    }
    const colunas =
        'id, ativo, principal, criado_em, atualizado_em, apelido, marca, modelo, ano, odometro_inicial_km, placa_normalizada';
    db.execute(
      "INSERT INTO veiculos ($colunas) VALUES ('carro', 1, 1, 1700000000, 1700000100, 'Carro', 'honda', 'Civic', 2020, 41000, 'QWE4R56')",
    );
    db.execute(
      "INSERT INTO veiculos ($colunas) VALUES ('moto', 0, 0, 1700000200, 1700000300, 'Moto', 'Honda', 'CB', 2012, 42000, NULL)",
    );
    db.execute(
      "INSERT INTO veiculos ($colunas) VALUES ('incompleto', 1, 0, 1700000400, 1700000400, NULL, NULL, NULL, NULL, NULL, NULL)",
    );
    db.execute('PRAGMA user_version = $versao');
  }

  return arquivo == null
      ? NativeDatabase.memory(setup: preparar)
      : NativeDatabase(arquivo, setup: preparar);
}

const colunasAntigas =
    'id, ativo, principal, criado_em, atualizado_em, apelido, marca, modelo, ano, odometro_inicial_km, placa_normalizada';

void main() {
  for (final versao in [2, 3]) {
    test(
      'schema $versao → 4 preserva os valores e cria a leitura inicial',
      () async {
        final banco = BancoLocal.comExecutor(instalado(versao));
        addTearDown(banco.close);

        final linhas = await banco
            .customSelect('SELECT $colunasAntigas FROM veiculos ORDER BY id')
            .get();
        expect(linhas.map((l) => l.data.values.toList()), [
          [
            'carro',
            1,
            1,
            1700000000,
            1700000100,
            'Carro',
            'honda',
            'Civic',
            2020,
            41000,
            'QWE4R56',
          ],
          [
            'incompleto',
            1,
            0,
            1700000400,
            1700000400,
            null,
            null,
            null,
            null,
            null,
            null,
          ],
          [
            'moto',
            0,
            0,
            1700000200,
            1700000300,
            'Moto',
            'Honda',
            'CB',
            2012,
            42000,
            null,
          ],
        ]);

        final veiculos = VeiculoRepositorioLocal(banco);
        final registros = RegistrosLocais(veiculos);
        final carro = (await veiculos.listarAtivos()).firstWhere(
          (v) => v.id == 'carro',
        );
        expect(carro.tipo, isNull);
        expect(carro.combustiveis, isEmpty);
        expect(carro.odometroAtualKm, 41000);
        final leitura = (await registros.listarLeituras('carro')).single;
        expect(leitura.km, 41000);
        expect(leitura.origem, OrigemLeitura.inicial);
        expect(leitura.dataHora.millisecondsSinceEpoch, 1700000000000);
        expect((await registros.listarLeituras('moto')).single.km, 42000);
        expect(await registros.listarLeituras('incompleto'), isEmpty);
      },
    );
  }

  test('reabrir o banco migrado não repete nem perde nada', () async {
    final pasta = Directory.systemTemp.createTempSync('mv_schema4_');
    addTearDown(() => pasta.deleteSync(recursive: true));
    final arquivo = File('${pasta.path}/banco.sqlite');

    for (var abertura = 0; abertura < 2; abertura++) {
      final banco = BancoLocal.comExecutor(instalado(3, arquivo));
      final leituras = await banco.select(banco.leiturasOdometro).get();
      expect(leituras, hasLength(2));
      await banco.close();
    }
  });
}
