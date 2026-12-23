import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/backup/dados/backup_local.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/manutencoes_locais.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/registros_locais.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/registros.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart'
    hide Veiculo;

import 'veiculos/manutencoes_locais_test.dart' show servico;
import 'veiculos/registros_test.dart' show bancoVazio, flex, lancamento;

DateTime dia(int d) => DateTime(2026, 12, d, 12);

Uint8List bytes(Object json) =>
    Uint8List.fromList(utf8.encode(jsonEncode(json)));

Future<String> estado(BancoLocal b) async {
  final partes = <String>[];
  for (final t in [
    'veiculos',
    'leituras_odometro',
    'abastecimentos',
    'manutencoes',
    'postos',
  ]) {
    for (final l
        in await b.customSelect('SELECT * FROM $t ORDER BY id').get()) {
      partes.add('$t:${jsonEncode(l.data)}');
    }
  }
  return partes.join('\n');
}

void main() {
  late BancoLocal banco;
  late VeiculoRepositorioLocal veiculos;
  late RegistrosLocais registros;
  late ManutencoesLocais manutencoes;
  late BackupLocal backup;
  late String carro;

  setUp(() async {
    banco = bancoVazio();
    veiculos = VeiculoRepositorioLocal(banco);
    registros = RegistrosLocais(veiculos);
    manutencoes = ManutencoesLocais(registros);
    backup = BackupLocal(veiculos);
    carro = await veiculos.cadastrar(flex());
    await registros.ajustarDataLeituraInicial(carro, DateTime(2026, 11, 1));
  });
  tearDown(() => banco.close());

  Future<Map<String, dynamic>> exportado() async =>
      jsonDecode(utf8.decode((await backup.exportar()).bytes))
          as Map<String, dynamic>;

  /// Arquivo com um abastecimento e uma manutenção válidos.
  Future<Map<String, dynamic>> arquivoBase() async {
    await registros.salvarAbastecimento(
      carro,
      lancamento(km: 10400, dataHora: dia(1)),
    );
    await manutencoes.salvar(carro, servico(km: 10500, dataHora: dia(2)));
    return exportado();
  }

  /// Restaura em um banco vazio e devolve (resultado da prévia, bloqueou?, banco).
  Future<({ResumoRestauracao previa, BancoLocal alvo, Object? erro})> tentar(
    Map<String, dynamic> arquivo,
  ) async {
    final alvo = bancoVazio();
    addTearDown(alvo.close);
    final repo = VeiculoRepositorioLocal(alvo);
    final bk = BackupLocal(repo);
    final original = bytes(arquivo);
    final conteudo = bk.ler(original);
    final previa = await bk.prever(conteudo);
    Object? erro;
    try {
      await bk.restaurar(conteudo);
    } catch (e) {
      erro = e;
    }
    expect(bytes(arquivo), original, reason: 'o arquivo não é modificado');
    return (previa: previa, alvo: alvo, erro: erro);
  }

  group('restauração bloqueada', () {
    test('registro incompatível bloqueia tudo e lista o motivo', () async {
      final j = await arquivoBase();
      // A manutenção passa a 100 km em 5/12, depois de 10.500 km em 2/12.
      final m = (j['manutencoes'] as List).first as Map<String, dynamic>;
      final l = (j['leituras'] as List).firstWhere(
        (x) => x['manutencaoId'] == m['id'],
      );
      l['km'] = 100;
      l['dataHora'] = dia(5).millisecondsSinceEpoch ~/ 1000;
      m['dataHora'] = l['dataHora'];

      final r = await tentar(j);
      expect(r.erro, isA<RestauracaoBloqueada>());
      expect(r.previa.bloqueada, isTrue);
      expect(r.previa.recusados, hasLength(1));
      final x = r.previa.recusados.single;
      expect(x.veiculo, 'Carro');
      expect(x.origem, 'Manutenção');
      expect(x.km, 100);
      expect(
        x.dataHora,
        DateTime.fromMillisecondsSinceEpoch((l['dataHora'] as int) * 1000),
      );
      expect(x.motivo, contains('menor que a leitura anterior'));
      expect(r.previa.validos, greaterThanOrEqualTo(2));
      // Nada foi gravado, nem os registros válidos.
      expect(await estado(r.alvo), '');
    });

    test('banco local é preservado quando a restauração é bloqueada', () async {
      final j = await arquivoBase();
      final m = (j['manutencoes'] as List).first as Map<String, dynamic>;
      final l = (j['leituras'] as List).firstWhere(
        (x) => x['manutencaoId'] == m['id'],
      );
      l['km'] = 100;
      l['dataHora'] = dia(5).millisecondsSinceEpoch ~/ 1000;

      final alvo = bancoVazio();
      addTearDown(alvo.close);
      final repo = VeiculoRepositorioLocal(alvo);
      final idLocal = await repo.cadastrar(flex('Local', 'LOC1A11'));
      await RegistrosLocais(repo)
          .registrarLeitura(idLocal, km: 10500, dataHora: DateTime.now());
      final antes = await estado(alvo);
      final bk = BackupLocal(repo);
      await expectLater(
        bk.restaurar(bk.ler(bytes(j)), substituir: true),
        throwsA(isA<RestauracaoBloqueada>()),
      );
      expect(await estado(alvo), antes);
    });

    test('vínculo com leitura de outro veículo é recusado', () async {
      final j = await arquivoBase();
      final outro = await veiculos.cadastrar(flex('Outro', 'OUT1A11'));
      final j2 = await exportado();
      final m = (j['manutencoes'] as List).first as Map<String, dynamic>;
      final l = (j['leituras'] as List).firstWhere(
        (x) => x['manutencaoId'] == m['id'],
      );
      l['veiculoId'] = outro;
      j['veiculos'] = j2['veiculos'];
      j['leituras'] = [...(j['leituras'] as List)];
      final r = await tentar(j);
      expect(r.erro, isA<RestauracaoBloqueada>());
      expect(
        r.previa.recusados.map((x) => x.motivo),
        contains(contains('outro veículo')),
      );
      expect(await estado(r.alvo), '');
    });

    test(
      'estado de exclusão divergente é recusado (manutenção e abastecimento)',
      () async {
        for (final tipo in ['manutencoes', 'abastecimentos']) {
          final j = await arquivoBase();
          final item = (j[tipo] as List).first as Map<String, dynamic>;
          item['excluidoEm'] = dia(3).millisecondsSinceEpoch ~/ 1000;
          final r = await tentar(j);
          expect(r.erro, isA<RestauracaoBloqueada>(), reason: tipo);
          expect(
            r.previa.recusados.single.motivo,
            contains('Estado de exclusão'),
            reason: tipo,
          );
          expect(await estado(r.alvo), '', reason: tipo);
          await banco.customStatement('DELETE FROM manutencoes');
          await banco.customStatement('DELETE FROM abastecimentos');
          await banco.customStatement(
            "DELETE FROM leituras_odometro WHERE origem != 'inicial'",
          );
        }
      },
    );

    test('lançamento sem leitura vinculada é recusado', () async {
      final j = await arquivoBase();
      final m = (j['manutencoes'] as List).first as Map<String, dynamic>;
      (j['leituras'] as List).removeWhere((x) => x['manutencaoId'] == m['id']);
      final r = await tentar(j);
      expect(r.erro, isA<RestauracaoBloqueada>());
      expect(r.previa.recusados.single.motivo, contains('Sem leitura'));
    });

    test('vínculo com registro de outra conta é recusado', () async {
      final conta = VeiculoRepositorioLocal(
        banco,
        issuer: 'https://x',
        subject: 'a',
      );
      final va = await conta.cadastrar(flex('Da conta', 'AAA1A11'));
      await RegistrosLocais(conta)
          .ajustarDataLeituraInicial(va, DateTime(2026, 11, 1));
      final id = await ManutencoesLocais(RegistrosLocais(conta))
          .salvar(va, servico(km: 10500, dataHora: dia(2)));
      await manutencoes.salvar(carro, servico(km: 10500, dataHora: dia(2)));
      final j = await exportado();
      final m = (j['manutencoes'] as List).first as Map<String, dynamic>;
      for (final l in j['leituras'] as List) {
        if (l['manutencaoId'] == m['id']) l['manutencaoId'] = id;
      }
      m['id'] = id;
      final antes = await estado(banco);
      await expectLater(
        backup.restaurar(backup.ler(bytes(j)), substituir: true),
        throwsA(isA<RestauracaoBloqueada>()),
      );
      expect(await estado(banco), antes);
    });

    test(
      'backups válidos dos formatos 1, 2 e 3 continuam restaurando',
      () async {
        final j = await arquivoBase();
        final v2 = jsonDecode(jsonEncode(j)) as Map<String, dynamic>;
        v2['versao'] = 2;
        v2
          ..remove('manutencoes')
          ..remove('categoriasFinanceiras')
          ..remove('despesas')
          ..remove('receitas');
        v2['leituras'] = [
          for (final l in v2['leituras'] as List)
            if (l['manutencaoId'] == null) l..remove('manutencaoId'),
        ];
        final v1 = {
          'formato': formatoBackup,
          'versao': 1,
          'veiculos': j['veiculos'],
        };
        for (final arquivo in [j, v2, v1]) {
          final r = await tentar(arquivo);
          expect(r.erro, isNull, reason: 'versão ${arquivo['versao']}');
          expect(r.previa.recusados, isEmpty);
        }
      },
    );
  });

  group('vínculos duplicados e substituição', () {
    test('duas leituras para o mesmo lançamento são recusadas', () async {
      final j = await arquivoBase();
      final m = (j['manutencoes'] as List).first as Map<String, dynamic>;
      final l = (j['leituras'] as List).firstWhere(
        (x) => x['manutencaoId'] == m['id'],
      );
      (j['leituras'] as List).add({
        ...(l as Map<String, dynamic>),
        'id': 'dup',
      });
      final r = await tentar(j);
      expect(r.erro, isA<RestauracaoBloqueada>());
      expect(r.previa.recusados.single.motivo, contains('Mais de uma leitura'));
    });

    test('leitura vinculada de outra conta é recusada', () async {
      final conta = VeiculoRepositorioLocal(
        banco,
        issuer: 'https://x',
        subject: 'a',
      );
      final va = await conta.cadastrar(flex('Da conta', 'AAA1A11'));
      final lc = (await banco.select(banco.leiturasOdometro).get()).firstWhere(
        (l) => l.veiculoId == va,
      );
      final j = await arquivoBase();
      final m = (j['manutencoes'] as List).first as Map<String, dynamic>;
      final l = (j['leituras'] as List).firstWhere(
        (x) => x['manutencaoId'] == m['id'],
      );
      l['id'] = lc.id;
      final antes = await estado(banco);
      await expectLater(
        backup.restaurar(backup.ler(bytes(j)), substituir: true),
        throwsA(isA<RestauracaoBloqueada>()),
      );
      expect(await estado(banco), antes);
    });

    test('substituir também confere a ordem dos existentes', () async {
      final j = await arquivoBase();
      final m = (j['manutencoes'] as List).first as Map<String, dynamic>;
      final l = (j['leituras'] as List).firstWhere(
        (x) => x['manutencaoId'] == m['id'],
      );
      l['km'] = 50; // abaixo do abastecimento anterior
      final antes = await estado(banco);
      await expectLater(
        backup.restaurar(backup.ler(bytes(j)), substituir: true),
        throwsA(isA<RestauracaoBloqueada>()),
      );
      expect(await estado(banco), antes);
      // Sem substituir, o existente é mantido e o arquivo não é aplicado.
      await backup.restaurar(backup.ler(bytes(j)));
      expect(await estado(banco), antes);
    });
  });

  group('desfazer exclusão reavalia o odômetro', () {
    test(
      'manutenção: sem conflito volta; com conflito continua excluída',
      () async {
        final id = await manutencoes.salvar(
          carro,
          servico(km: 10500, dataHora: dia(2)),
        );
        await manutencoes.excluir(id);
        await manutencoes.desfazerExclusao(id);
        expect(await manutencoes.listar(carro), hasLength(1));

        await manutencoes.excluir(id);
        // Enquanto excluída, outro lançamento ocupa a sequência.
        await registros.registrarLeitura(carro, km: 10300, dataHora: dia(3));
        final antes = await estado(banco);
        await expectLater(
          manutencoes.desfazerExclusao(id),
          throwsA(isA<OdometroRecusado>()),
        );
        expect(await estado(banco), antes, reason: 'atômico: nada mudou');
        expect(await manutencoes.listar(carro), isEmpty);
        final leituras = await banco.select(banco.leiturasOdometro).get();
        expect(
          leituras.where((l) => l.manutencaoId == id).single.excluidoEm,
          isNotNull,
        );
        expect(
          leituras.where((l) => l.manutencaoId == id).single.motivoCorrecao,
          isNull,
          reason: 'não vira correção',
        );
      },
    );

    test(
      'abastecimento: sem conflito volta; com conflito continua excluído',
      () async {
        final id = await registros.salvarAbastecimento(
          carro,
          lancamento(km: 10400, dataHora: dia(2)),
        );
        await registros.excluirAbastecimento(id);
        await registros.desfazerExclusao(id);
        expect(await registros.listarAbastecimentos(carro), hasLength(1));

        await registros.excluirAbastecimento(id);
        await registros.registrarLeitura(carro, km: 10300, dataHora: dia(3));
        final antes = await estado(banco);
        await expectLater(
          registros.desfazerExclusao(id),
          throwsA(isA<OdometroRecusado>()),
        );
        expect(await estado(banco), antes);
        expect(await registros.listarAbastecimentos(carro), isEmpty);
      },
    );

    test('correção original continua válida ao desfazer', () async {
      final id = await manutencoes.salvar(
        carro,
        servico(km: 500, dataHora: dia(2), motivo: 'Painel trocado'),
      );
      await manutencoes.excluir(id);
      await manutencoes.desfazerExclusao(id);
      expect(await manutencoes.listar(carro), hasLength(1));
    });
  });
}
