import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/backup/dados/backup_local.dart';
import 'package:meus_veiculos/funcionalidades/inicio/dominio/consumo.dart';
import 'package:meus_veiculos/funcionalidades/inicio/dominio/historico.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/manutencoes_locais.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/registros_locais.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/registros.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart'
    hide Veiculo;

import 'veiculos/manutencoes_locais_test.dart' show servico;
import 'veiculos/registros_test.dart' show bancoVazio, flex, lancamento;
import '../suporte/schema_anterior.dart';

DateTime dia(int d) => DateTime(2026, 12, d, 12);

/// Todas as linhas de todas as tabelas de dados, em texto, para comparar.
Future<Map<String, List<String>>> despejo(BancoLocal b) async {
  final tabelas = [
    'veiculos',
    'veiculo_combustiveis',
    'leituras_odometro',
    'abastecimentos',
    'postos',
  ];
  return {
    for (final t in tabelas)
      t: [
        for (final l
            in await b.customSelect('SELECT * FROM $t ORDER BY id').get())
          jsonEncode(
            Map.fromEntries(
              l.data.entries.where(
                (e) => e.key != 'manutencao_id' && e.key != 'despesa_id',
              ),
            ),
          ),
      ],
  };
}

void main() {
  test('migração 5 → 6 de base populada não perde nem altera nada', () async {
    final dir = Directory.systemTemp.createTempSync('aud6');
    addTearDown(() => dir.deleteSync(recursive: true));
    final arquivo = File('${dir.path}/b.db');
    var b = BancoLocal.comExecutor(NativeDatabase(arquivo));
    final v = VeiculoRepositorioLocal(b);
    final r = RegistrosLocais(v);
    final carro = await v.cadastrar(flex());
    await r.ajustarDataLeituraInicial(carro, DateTime(2026, 11, 20, 8));
    await v.cadastrar(flex('Moto', 'ABC1D23'));
    final posto = await r.salvarPosto(nome: 'Posto Ipiranga', cidade: 'Lins');
    await r.salvarAbastecimento(
      carro,
      lancamento(km: 10400, dataHora: dia(1), postoId: posto),
    );
    await r.salvarAbastecimento(carro, lancamento(km: 10800, dataHora: dia(5)));
    await r.registrarLeitura(
      carro,
      km: 10100,
      dataHora: dia(7),
      motivoCorrecao: 'Painel trocado',
    );
    await r.registrarLeitura(carro, km: 10150, dataHora: dia(8));
    final ex = await r.salvarAbastecimento(
      carro,
      lancamento(km: 10200, dataHora: dia(9)),
    );
    await r.excluirAbastecimento(ex);
    final antes = await despejo(b);
    expect(antes['leituras_odometro'], hasLength(greaterThan(5)));

    // Banco como gravado pela 1.3.1 (schema 5).
    await removerEstruturaSchema8(b);
    await b.customStatement('DROP TABLE lembretes');
    await b.customStatement('DROP TABLE manutencoes');
    await b.customStatement(
      'ALTER TABLE leituras_odometro DROP COLUMN manutencao_id',
    );
    await b.customStatement('PRAGMA user_version = 5');
    await b.close();

    b = BancoLocal.comExecutor(NativeDatabase(arquivo));
    addTearDown(b.close);
    // Qualquer consulta dispara a migração.
    final depois = await despejo(b);
    expect(depois, antes);
    final nulos = await b
        .customSelect(
          'SELECT COUNT(*) AS n FROM leituras_odometro WHERE manutencao_id IS NOT NULL',
        )
        .getSingle();
    expect(nulos.data['n'], 0);
    expect(await b.select(b.manutencoes).get(), isEmpty);
    final versao = await b.customSelect('PRAGMA user_version').getSingle();
    expect(versao.data.values.first, b.schemaVersion);
  });

  group('odômetro e consumo', () {
    late BancoLocal banco;
    late VeiculoRepositorioLocal veiculos;
    late RegistrosLocais registros;
    late ManutencoesLocais manutencoes;
    late String carro;

    setUp(() async {
      banco = bancoVazio();
      veiculos = VeiculoRepositorioLocal(banco);
      registros = RegistrosLocais(veiculos);
      manutencoes = ManutencoesLocais(registros);
      carro = await veiculos.cadastrar(flex());
      await registros.ajustarDataLeituraInicial(carro, DateTime(2026, 11, 1));
    });
    tearDown(() => banco.close());

    test('manutenção não vira abastecimento e não altera o consumo', () async {
      await registros.salvarAbastecimento(
        carro,
        lancamento(km: 10100, dataHora: dia(1)),
      );
      await manutencoes.salvar(carro, servico(km: 10300, dataHora: dia(2)));
      await registros.salvarAbastecimento(
        carro,
        lancamento(km: 10500, dataHora: dia(3)),
      );
      final abastecimentos = await registros.listarAbastecimentos(carro);
      expect(abastecimentos, hasLength(2));
      final intervalos = intervalosDeConsumo(abastecimentos);
      expect(intervalos.single.distanciaKm, 400);
      final historico = montarHistorico(
        abastecimentos,
        await registros.listarLeituras(carro),
        await manutencoes.listar(carro),
      );
      expect(historico.whereType<EventoManutencao>(), hasLength(1));
      expect(historico.whereType<EventoLeitura>().length, 1); // só a inicial
    });

    test(
      'mesmo km de outro lançamento é aceito; regressão exige correção',
      () async {
        await registros.salvarAbastecimento(
          carro,
          lancamento(km: 10400, dataHora: dia(1)),
        );
        await manutencoes.salvar(carro, servico(km: 10400, dataHora: dia(2)));
        await expectLater(
          manutencoes.salvar(carro, servico(km: 10300, dataHora: dia(3))),
          throwsA(isA<OdometroRecusado>()),
        );
        await manutencoes.salvar(
          carro,
          servico(km: 10300, dataHora: dia(3), motivo: 'Painel trocado'),
        );
        expect(await manutencoes.listar(carro), hasLength(2));
      },
    );

    test('editar km e excluir não deixam leituras órfãs', () async {
      final id = await manutencoes.salvar(carro, servico(km: 10500));
      await manutencoes.salvar(carro, servico(km: 10600), id: id);
      Future<List<LeituraLinha>> doVinculo() async =>
          (await banco.select(banco.leiturasOdometro).get())
              .where((l) => l.manutencaoId != null)
              .toList();
      expect(await doVinculo(), hasLength(1));
      expect((await doVinculo()).single.km, 10600);
      await manutencoes.excluir(id);
      expect((await doVinculo()).single.excluidoEm, isNotNull);
      expect((await registros.listarLeituras(carro)).length, 1);
      await manutencoes.desfazerExclusao(id);
      expect((await doVinculo()).single.excluidoEm, isNull);
      expect((await registros.listarLeituras(carro)).length, 2);
    });

    test('valores monetários não passam por ponto flutuante', () async {
      final id = await manutencoes.salvar(
        carro,
        servico(km: 10500, pecas: 12010, maoDeObra: 7990, total: 20000),
      );
      final m = (await manutencoes.listar(carro)).single;
      expect(m.id, id);
      expect(m.pecasCentavos! + m.maoDeObraCentavos!, m.totalCentavos);
    });
  });

  group('isolamento por conta', () {
    test(
      'outra conta não lê, edita, exclui nem restaura manutenção alheia',
      () async {
        final banco = bancoVazio();
        addTearDown(banco.close);
        final a = VeiculoRepositorioLocal(
          banco,
          issuer: 'https://x',
          subject: 'a',
        );
        final c = VeiculoRepositorioLocal(
          banco,
          issuer: 'https://x',
          subject: 'c',
        );
        final ma = ManutencoesLocais(RegistrosLocais(a));
        final mc = ManutencoesLocais(RegistrosLocais(c));
        final va = await a.cadastrar(flex());
        final vc = await c.cadastrar(flex('Outro', 'ZZZ9Z99'));
        final id = await ma.salvar(va, servico(km: 10500));

        expect(await mc.listar(va), isEmpty);
        await expectLater(mc.excluir(id), throwsA(isA<RegistroInvalido>()));
        await expectLater(
          mc.desfazerExclusao(id),
          throwsA(isA<RegistroInvalido>()),
        );
        await expectLater(
          mc.salvar(vc, servico(km: 10700), id: id),
          throwsA(isA<RegistroInvalido>()),
        );
        await expectLater(
          mc.salvar(va, servico(km: 10700)),
          throwsA(isA<RegistroInvalido>()),
        );
        // Veículo e id certos, mas a manutenção é de outro veículo da mesma conta.
        final outro = await a.cadastrar(flex('Dois', 'DDD1D11'));
        await expectLater(
          ma.salvar(outro, servico(km: 10700), id: id),
          throwsA(isA<RegistroInvalido>()),
        );
        final m = (await ma.listar(va)).single;
        expect(m.km, 10500);
      },
    );
  });

  group('backup formato 3', () {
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

    test('ida e volta com correção de odômetro restaura tudo', () async {
      await registros.salvarAbastecimento(
        carro,
        lancamento(km: 10400, dataHora: dia(1)),
      );
      await registros.registrarLeitura(
        carro,
        km: 100,
        dataHora: dia(3),
        motivoCorrecao: 'Painel trocado',
      );
      await registros.salvarAbastecimento(
        carro,
        lancamento(km: 300, dataHora: dia(5)),
      );
      await manutencoes.salvar(carro, servico(km: 500, dataHora: dia(6)));
      await registros.registrarLeitura(carro, km: 600, dataHora: dia(7));
      final arquivo = (await backup.exportar()).bytes;

      final outro = bancoVazio();
      addTearDown(outro.close);
      final repo = VeiculoRepositorioLocal(outro);
      final resumo = await BackupLocal(repo)
          .restaurar(BackupLocal(repo).ler(arquivo));
      expect(resumo.recusados, isEmpty, reason: 'dados válidos não podem cair');
      final r2 = RegistrosLocais(repo);
      expect(await r2.listarAbastecimentos(carro), hasLength(2));
      expect(await ManutencoesLocais(r2).listar(carro), hasLength(1));
      expect(
        (await r2.listarLeituras(carro)).length,
        (await registros.listarLeituras(carro)).length,
      );
    });

    test('formatos 1 e 2 são aceitos e restauram sem manutenções', () async {
      await registros.salvarAbastecimento(
        carro,
        lancamento(km: 10400, dataHora: dia(1)),
      );
      final j = jsonDecode(
        utf8.decode((await backup.exportar()).bytes),
      ) as Map<String, dynamic>;
      j['versao'] = 2;
      j
        ..remove('manutencoes')
        ..remove('categoriasFinanceiras')
        ..remove('despesas')
        ..remove('receitas');
      for (final l in j['leituras'] as List) {
        (l as Map).remove('manutencaoId');
      }
      final v1 = {
        'formato': formatoBackup,
        'versao': 1,
        'veiculos': j['veiculos'],
      };
      for (final arquivo in [j, v1]) {
        final alvo = bancoVazio();
        addTearDown(alvo.close);
        final repo = VeiculoRepositorioLocal(alvo);
        final bk = BackupLocal(repo);
        final c = bk.ler(utf8.encode(jsonEncode(arquivo)));
        expect(c.manutencoes, isEmpty);
        await bk.restaurar(c);
        expect(await alvo.select(alvo.veiculos).get(), hasLength(1));
        expect(await alvo.select(alvo.manutencoes).get(), isEmpty);
        expect(
          await ManutencoesLocais(RegistrosLocais(repo)).listar(carro),
          isEmpty,
        );
      }
    });

    test(
      'restauração com lixo no meio não deixa alterações parciais',
      () async {
        final base = jsonDecode(
          utf8.decode((await backup.exportar()).bytes),
        ) as Map<String, dynamic>;
        await manutencoes.salvar(carro, servico(km: 10500));
        final cheio = jsonDecode(
          utf8.decode((await backup.exportar()).bytes),
        ) as Map<String, dynamic>;
        final casos = <String, void Function(Map<String, dynamic>)>{
          'tipo desconhecido': (j) =>
              (j['manutencoes'] as List).first['tipo'] = 'x',
          'categoria desconhecida': (j) =>
              (j['manutencoes'] as List).first['categoria'] = 'x',
          'total negativo': (j) =>
              (j['manutencoes'] as List).first['totalCentavos'] = -1,
          'total decimal': (j) =>
              (j['manutencoes'] as List).first['totalCentavos'] = 1.5,
          'veículo inexistente': (j) =>
              (j['manutencoes'] as List).first['veiculoId'] = 'nao-existe',
          'id duplicado': (j) => (j['manutencoes'] as List).add(
            Map.of((j['manutencoes'] as List).first),
          ),
          'leitura aponta manutenção inexistente': (j) =>
              (j['leituras'] as List).last['manutencaoId'] = 'fantasma',
          'leitura de manutenção sem vínculo': (j) =>
              (j['leituras'] as List).last['manutencaoId'] = null,
          'vínculo em leitura avulsa': (j) =>
              (j['leituras'] as List).first['manutencaoId'] =
                  (j['manutencoes'] as List).first['id'],
          'versão futura': (j) => j['versao'] = versaoBackup + 1,
        };
        for (final MapEntry(:key, :value) in casos.entries) {
          final j = jsonDecode(jsonEncode(cheio)) as Map<String, dynamic>;
          value(j);
          final alvo = bancoVazio();
          addTearDown(alvo.close);
          final repo = VeiculoRepositorioLocal(alvo);
          final bk = BackupLocal(repo);
          await expectLater(
            () async => bk.restaurar(bk.ler(utf8.encode(jsonEncode(j)))),
            throwsA(isA<BackupInvalido>()),
            reason: key,
          );
          expect(await alvo.select(alvo.veiculos).get(), isEmpty, reason: key);
          expect(
            await alvo.select(alvo.manutencoes).get(),
            isEmpty,
            reason: key,
          );
          expect(
            await alvo.select(alvo.leiturasOdometro).get(),
            isEmpty,
            reason: key,
          );
        }
        expect(base['manutencoes'], isEmpty);
      },
    );

    test('arquivo com veículo de outra conta não altera dados dela', () async {
      final conta = VeiculoRepositorioLocal(
        banco,
        issuer: 'https://x',
        subject: 'a',
      );
      final va = await conta.cadastrar(flex('Da conta', 'AAA1A11'));
      final mc = ManutencoesLocais(RegistrosLocais(conta));
      final id = await mc.salvar(va, servico(km: 10500));
      final antes = (await mc.listar(va)).single;

      // Arquivo (modo local) que reaproveita os ids da conta.
      final j = jsonDecode(
        utf8.decode((await backup.exportar()).bytes),
      ) as Map<String, dynamic>;
      final m = ((await manutencoes.salvar(carro, servico(km: 10500))));
      final j2 = jsonDecode(
        utf8.decode((await backup.exportar()).bytes),
      ) as Map<String, dynamic>;
      final primeira =
          (j2['manutencoes'] as List).first as Map<String, dynamic>;
      primeira['id'] = id;
      for (final l in j2['leituras'] as List) {
        if (l['manutencaoId'] != null) l['manutencaoId'] = id;
      }
      primeira['totalCentavos'] = 1;
      await expectLater(
        backup.restaurar(
          backup.ler(utf8.encode(jsonEncode(j2))),
          substituir: true,
        ),
        throwsA(isA<RestauracaoBloqueada>()),
      );
      final depois = (await mc.listar(va)).single;
      expect(depois.totalCentavos, antes.totalCentavos);
      expect(m, isNotEmpty);
      expect(j['versao'], versaoBackup);
    });
  });
}
