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
  ]) {
    for (final l
        in await b.customSelect('SELECT * FROM $t ORDER BY id').get()) {
      partes.add('$t:${jsonEncode(l.data)}');
    }
  }
  return partes.join('\n');
}

/// Troca o identificador do veículo do arquivo, mantendo-o consistente.
void trocarVeiculo(Map<String, dynamic> j, String novo) {
  (j['veiculos'] as List).first['id'] = novo;
  for (final chave in ['leituras', 'abastecimentos', 'manutencoes']) {
    for (final r in j[chave] as List) {
      (r as Map<String, dynamic>)['veiculoId'] = novo;
      if (r['origem'] == OrigemLeitura.inicial.name) r['id'] = 'inicial-$novo';
    }
  }
  for (final r in (j['combustiveis'] as List? ?? [])) {
    (r as Map<String, dynamic>)['veiculoId'] = novo;
  }
}

void main() {
  late BancoLocal banco;
  late VeiculoRepositorioLocal veiculos;
  late RegistrosLocais registros;
  late ManutencoesLocais manutencoes;
  late BackupLocal backup;
  late String carro;
  late String abastecimento;

  setUp(() async {
    banco = bancoVazio();
    veiculos = VeiculoRepositorioLocal(banco);
    registros = RegistrosLocais(veiculos);
    manutencoes = ManutencoesLocais(registros);
    backup = BackupLocal(veiculos);
    carro = await veiculos.cadastrar(flex('Carro', 'ABC1D23'));
    await registros.ajustarDataLeituraInicial(carro, DateTime(2026, 11, 1));
    abastecimento = await registros.salvarAbastecimento(
      carro,
      lancamento(km: 10400, dataHora: dia(1)),
    );
    await manutencoes.salvar(carro, servico(km: 10500, dataHora: dia(2)));
  });
  tearDown(() => banco.close());

  Future<Map<String, dynamic>> exportado() async =>
      jsonDecode(utf8.decode((await backup.exportar()).bytes))
          as Map<String, dynamic>;

  /// Restaura no mesmo banco nos dois modos; devolve os resultados.
  Future<void> bloqueia(
    Map<String, dynamic> arquivo, {
    required String motivo,
    String origem = 'Veículo',
    List<bool> modos = const [false, true],
  }) async {
    for (final substituir in modos) {
      final antes = await estado(banco);
      final conteudo = backup.ler(bytes(arquivo));
      final previa = await backup.prever(conteudo, substituir: substituir);
      expect(previa.bloqueada, isTrue, reason: 'substituir=$substituir');
      expect(previa.recusados.first.origem, origem);
      expect(previa.recusados.first.motivo, contains(motivo));
      await expectLater(
        backup.restaurar(conteudo, substituir: substituir),
        throwsA(isA<RestauracaoBloqueada>()),
      );
      expect(await estado(banco), antes, reason: 'banco intacto');
    }
  }

  group('conflitos de veículo bloqueiam', () {
    test('mesma placa com outro identificador, nos dois modos', () async {
      final j = await exportado();
      expect((j['veiculos'] as List).first['placaNormalizada'], isNotNull);
      trocarVeiculo(j, 'outro-id');
      await bloqueia(j, motivo: 'identificador diferente');
    });

    test('veículo de outra conta bloqueia sem expor a outra conta', () async {
      final outraConta = VeiculoRepositorioLocal(
        banco,
        issuer: 'https://id.invalid',
        subject: 'segredo',
      );
      final j = await exportado();
      // O id do arquivo passa a ser de um veículo de outra conta.
      trocarVeiculo(j, await outraConta.cadastrar(flex('Alheio')));
      final conteudo = backup.ler(bytes(j));
      final previa = await backup.prever(conteudo);
      expect(previa.bloqueada, isTrue);
      final texto = previa.recusados
          .map((r) => '${r.veiculo} ${r.origem} ${r.motivo}')
          .join();
      expect(texto, isNot(contains('segredo')));
      expect(texto, isNot(contains('Alheio')));
      await bloqueia(j, motivo: 'já em uso');
    });

    test('registros idênticos já existentes seguem permitidos', () async {
      final j = await exportado();
      final antes = await estado(banco);
      for (final substituir in [false, true]) {
        final previa = await backup.prever(
          backup.ler(bytes(j)),
          substituir: substituir,
        );
        expect(previa.bloqueada, isFalse, reason: 'substituir=$substituir');
        await backup.restaurar(backup.ler(bytes(j)), substituir: substituir);
        expect(await estado(banco), antes, reason: 'idempotente');
      }
    });
  });

  group('vínculos de lançamentos existentes', () {
    test('lançamento novo não pode tomar a leitura de outro', () async {
      final j = await exportado();
      final a = (j['abastecimentos'] as List).first as Map<String, dynamic>;
      final copia = Map<String, dynamic>.from(a)..['id'] = 'novo-abast';
      (j['abastecimentos'] as List)
        ..clear()
        ..add(copia);
      final leitura = (j['leituras'] as List).firstWhere(
        (l) => l['abastecimentoId'] == abastecimento,
      );
      leitura['abastecimentoId'] = 'novo-abast';
      await bloqueia(j, origem: 'Abastecimento', motivo: 'outro lançamento');
    });

    test('leitura avulsa não solta a de um lançamento existente', () async {
      final j = await exportado();
      (j['abastecimentos'] as List).clear();
      final leitura = (j['leituras'] as List).firstWhere(
        (l) => l['abastecimentoId'] == abastecimento,
      );
      leitura['abastecimentoId'] = null;
      leitura['origem'] = OrigemLeitura.avulsa.name;
      await bloqueia(j, origem: 'Leitura avulsa', motivo: 'já está vinculada');
    });
  });

  group('desfazer exclusão sem leitura vinculada', () {
    test('abastecimento continua excluído', () async {
      await registros.excluirAbastecimento(abastecimento);
      await (banco.delete(
        banco.leiturasOdometro,
      )..where((t) => t.abastecimentoId.equals(abastecimento))).go();
      await expectLater(
        registros.desfazerExclusao(abastecimento),
        throwsA(isA<RegistroInvalido>()),
      );
      final a = await (banco.select(
        banco.abastecimentos,
      )..where((t) => t.id.equals(abastecimento))).getSingle();
      expect(a.excluidoEm, isNotNull);
    });

    test('manutenção continua excluída', () async {
      final id = await manutencoes.salvar(
        carro,
        servico(km: 10600, dataHora: dia(3)),
      );
      await manutencoes.excluir(id);
      await (banco.delete(
        banco.leiturasOdometro,
      )..where((t) => t.manutencaoId.equals(id))).go();
      await expectLater(
        manutencoes.desfazerExclusao(id),
        throwsA(isA<RegistroInvalido>()),
      );
      final m = await (banco.select(
        banco.manutencoes,
      )..where((t) => t.id.equals(id))).getSingle();
      expect(m.excluidoEm, isNotNull);
    });
  });

  group('outras recusas', () {
    test(
      'formato 1 em "substituir" não inverte o odômetro em silêncio',
      () async {
        final j = await exportado();
        final v = (j['veiculos'] as List).first as Map<String, dynamic>;
        v['odometroInicialKm'] = 99999;
        final v1 = {
          'formato': j['formato'],
          'versao': 1,
          'veiculos': [v],
        };
        final antes = await estado(banco);
        final conteudo = backup.ler(bytes(v1));
        expect((await backup.prever(conteudo)).bloqueada, isFalse);
        final previa = await backup.prever(conteudo, substituir: true);
        expect(previa.bloqueada, isTrue);
        expect(previa.recusados.single.origem, 'Leitura inicial');
        await expectLater(
          backup.restaurar(conteudo, substituir: true),
          throwsA(isA<RestauracaoBloqueada>()),
        );
        expect(await estado(banco), antes);
      },
    );

    test('posto de outra conta bloqueia em vez de perder o posto', () async {
      final posto = await registros.salvarPosto(nome: 'Posto X');
      final j = await exportado();
      await banco.customStatement(
        "UPDATE postos SET issuer = 'https://id.invalid', subject = 'x' "
        "WHERE id = '$posto'",
      );
      await bloqueia(j, origem: 'Posto', motivo: 'já em uso');
    });
  });
}
