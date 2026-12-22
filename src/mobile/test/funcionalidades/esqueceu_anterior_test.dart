import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/backup/dados/backup_local.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/registros_locais.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/registros.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart'
    hide Veiculo;

import 'veiculos/registros_test.dart' show bancoVazio, flex;

DadosAbastecimento dados(int km, {bool esqueceu = false}) => DadosAbastecimento(
  dataHora: DateTime.now(),
  km: km,
  combustivel: Combustivel.etanol,
  quantidadeMilesimos: 40000,
  precoMilesimos: 5899,
  totalCentavos: 23596,
  tanqueCheio: true,
  esqueceuAnterior: esqueceu,
);

/// Banco gravado pela 1.2.0 (schema 4): sem a coluna `esqueceu_anterior`.
BancoLocal bancoSchema4() => BancoLocal.comExecutor(
  NativeDatabase.memory(
    setup: (db) {
      db.execute(
        'CREATE TABLE abastecimentos (id TEXT NOT NULL PRIMARY KEY, issuer TEXT, subject TEXT, criado_em INTEGER NOT NULL DEFAULT 0, atualizado_em INTEGER NOT NULL DEFAULT 0, excluido_em INTEGER, veiculo_id TEXT NOT NULL, data_hora INTEGER NOT NULL, combustivel TEXT NOT NULL, quantidade_milesimos INTEGER NOT NULL, preco_milesimos INTEGER NOT NULL, total_centavos INTEGER NOT NULL, tanque_cheio INTEGER NOT NULL, posto_id TEXT, observacao TEXT)',
      );
      db.execute(
        'CREATE TABLE leituras_odometro (id TEXT NOT NULL PRIMARY KEY, issuer TEXT, subject TEXT, criado_em INTEGER NOT NULL DEFAULT 0, atualizado_em INTEGER NOT NULL DEFAULT 0, excluido_em INTEGER, veiculo_id TEXT NOT NULL, data_hora INTEGER NOT NULL, km INTEGER NOT NULL, origem TEXT NOT NULL, abastecimento_id TEXT, motivo_correcao TEXT, observacao TEXT)',
      );
      db.execute(
        "INSERT INTO abastecimentos (id, veiculo_id, data_hora, combustivel, quantidade_milesimos, preco_milesimos, total_centavos, tanque_cheio) VALUES ('a1', 'v', 1700000000, 'etanol', 40000, 5899, 23596, 1)",
      );
      db.execute('PRAGMA user_version = 4');
    },
  ),
);

void main() {
  test(
    'schema 4 → 5 preserva abastecimentos e nenhum vira esquecido',
    () async {
      final banco = bancoSchema4();
      addTearDown(banco.close);
      final linhas = await banco
          .customSelect(
            'SELECT id, total_centavos, tanque_cheio, esqueceu_anterior FROM abastecimentos',
          )
          .get();
      expect(linhas.single.data, {
        'id': 'a1',
        'total_centavos': 23596,
        'tanque_cheio': 1,
        'esqueceu_anterior': 0,
      });
    },
  );

  group('esqueci o abastecimento anterior', () {
    late BancoLocal banco;
    late RegistrosLocais registros;
    late String carro;

    setUp(() async {
      banco = bancoVazio();
      final repositorio = VeiculoRepositorioLocal(banco);
      registros = RegistrosLocais(repositorio);
      carro = await repositorio.cadastrar(flex());
    });
    tearDown(() => banco.close());

    test('grava, lista e edita a marca', () async {
      final id = await registros.salvarAbastecimento(
        carro,
        dados(10400, esqueceu: true),
      );
      expect(
        (await registros.listarAbastecimentos(carro)).single.esqueceuAnterior,
        isTrue,
      );
      await registros.salvarAbastecimento(carro, dados(10400), id: id);
      expect(
        (await registros.listarAbastecimentos(carro)).single.esqueceuAnterior,
        isFalse,
      );
    });

    test('vai e volta no backup, que continua no formato 3', () async {
      await registros.salvarAbastecimento(carro, dados(10400, esqueceu: true));
      final exportado = await BackupLocal(VeiculoRepositorioLocal(banco))
          .exportar();
      expect(jsonDecode(utf8.decode(exportado.bytes))['versao'], versaoBackup);

      final destino = bancoVazio();
      addTearDown(destino.close);
      final repositorioDestino = VeiculoRepositorioLocal(destino);
      final backup = BackupLocal(repositorioDestino);
      await backup.restaurar(backup.ler(exportado.bytes));
      final restaurado = (await repositorioDestino.listarAtivos()).single;
      expect(
        (await RegistrosLocais(repositorioDestino)
                .listarAbastecimentos(restaurado.id))
            .single
            .esqueceuAnterior,
        isTrue,
      );
    });

    test('backup anterior à 1.3.0, sem o campo, restaura como falso', () async {
      await registros.salvarAbastecimento(carro, dados(10400));
      final exportado = await BackupLocal(VeiculoRepositorioLocal(banco))
          .exportar();
      final json = jsonDecode(utf8.decode(exportado.bytes)) as Map;
      for (final a in json['abastecimentos'] as List) {
        (a as Map).remove('esqueceuAnterior');
      }
      final antigo = Uint8List.fromList(utf8.encode(jsonEncode(json)));

      final destino = bancoVazio();
      addTearDown(destino.close);
      final repositorioDestino = VeiculoRepositorioLocal(destino);
      final backup = BackupLocal(repositorioDestino);
      await backup.restaurar(backup.ler(antigo));
      final restaurado = (await repositorioDestino.listarAtivos()).single;
      expect(
        (await RegistrosLocais(repositorioDestino)
                .listarAbastecimentos(restaurado.id))
            .single
            .esqueceuAnterior,
        isFalse,
      );
    });
  });
}
