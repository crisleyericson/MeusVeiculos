import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/backup/dados/backup_local.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/registros_locais.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/registros.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart'
    hide Veiculo;

import 'veiculos/registros_test.dart' show bancoVazio, flex;

DadosAbastecimento abast(int km, DateTime data) => DadosAbastecimento(
  dataHora: data,
  km: km,
  combustivel: Combustivel.etanol,
  quantidadeMilesimos: 40000,
  precoMilesimos: 5899,
  totalCentavos: 23596,
  tanqueCheio: true,
);

Uint8List bytes(Map<String, dynamic> json) =>
    Uint8List.fromList(utf8.encode(jsonEncode(json)));

void main() {
  late BancoLocal banco;
  late VeiculoRepositorioLocal veiculos;
  late RegistrosLocais registros;
  late BackupLocal backup;
  late String carro;

  setUp(() async {
    banco = bancoVazio();
    veiculos = VeiculoRepositorioLocal(banco);
    registros = RegistrosLocais(veiculos);
    backup = BackupLocal(veiculos);
    carro = await veiculos.cadastrar(flex());
  });
  tearDown(() => banco.close());

  Future<Map<String, dynamic>> exportado() async =>
      jsonDecode(utf8.decode((await backup.exportar()).bytes))
          as Map<String, dynamic>;

  test(
    '1. substituir com backup v1 sem odômetro inicial remove a leitura inicial',
    () async {
      final v = (await exportado())['veiculos'] as List;
      (v.single as Map)['odometroInicialKm'] = null;
      await backup.restaurar(
        backup.ler(
          bytes({'formato': 'meusveiculos-backup', 'versao': 1, 'veiculos': v}),
        ),
        substituir: true,
      );
      expect(await registros.listarLeituras(carro), isEmpty);
    },
  );

  test(
    '1b. substituir com backup v1 com odômetro atualiza a leitura inicial',
    () async {
      final v = (await exportado())['veiculos'] as List;
      (v.single as Map)['odometroInicialKm'] = 9000;
      await backup.restaurar(
        backup.ler(
          bytes({'formato': 'meusveiculos-backup', 'versao': 1, 'veiculos': v}),
        ),
        substituir: true,
      );
      expect((await registros.listarLeituras(carro)).single.km, 9000);
    },
  );

  group('2. ordem cronológica na mesclagem', () {
    test(
      'leitura avulsa fora de ordem bloqueia a restauração inteira',
      () async {
        final hoje = DateTime.now();
        await registros.registrarLeitura(carro, km: 12000, dataHora: hoje);
        final arquivo = await exportado();
        final outro = bancoVazio();
        addTearDown(outro.close);
        // Arquivo com leitura de km menor em data posterior à leitura de 12000.
        (arquivo['leituras'] as List).add({
          ...((arquivo['leituras'] as List).last as Map)
              .cast<String, dynamic>(),
          'id': 'ruim',
          'km': 11000,
          'dataHora':
              hoje.add(const Duration(days: 1)).millisecondsSinceEpoch ~/ 1000,
          'origem': 'avulsa',
          'motivoCorrecao': null,
        });
        (arquivo['leituras'] as List).add({
          ...((arquivo['leituras'] as List).first as Map)
              .cast<String, dynamic>(),
          'id': 'boa',
          'km': 12500,
          'dataHora':
              hoje.add(const Duration(days: 2)).millisecondsSinceEpoch ~/ 1000,
          'origem': 'avulsa',
          'motivoCorrecao': null,
        });
        final previa = await backup.prever(backup.ler(bytes(arquivo)));
        expect(previa.recusados, hasLength(1));
        expect(previa.recusados.single.km, 11000);
        await expectLater(
          backup.restaurar(backup.ler(bytes(arquivo))),
          throwsA(isA<RestauracaoBloqueada>()),
        );
        final kms = (await registros.listarLeituras(carro)).map((l) => l.km);
        expect(kms, contains(12000));
        expect(kms, isNot(contains(11000)));
        expect(kms, isNot(contains(12500)), reason: 'sem restauração parcial');
      },
    );

    test(
      'abastecimento fora de ordem bloqueia a restauração inteira',
      () async {
        final hoje = DateTime.now();
        await registros.registrarLeitura(carro, km: 12000, dataHora: hoje);
        // Origem separada produz um arquivo com um abastecimento a 11.000 km,
        // depois da leitura de 12.000 km.
        final origem = bancoVazio();
        addTearDown(origem.close);
        final repoOrigem = VeiculoRepositorioLocal(origem);
        final idOrigem = await repoOrigem.cadastrar(flex('Outro', 'ABC1D23'));
        await RegistrosLocais(repoOrigem)
            .salvarAbastecimento(idOrigem, abast(11000, DateTime.now()));
        final arquivo = jsonDecode(
          utf8.decode((await BackupLocal(repoOrigem).exportar()).bytes),
        ) as Map<String, dynamic>;
        for (final v in arquivo['veiculos'] as List) {
          (v as Map)['id'] = carro;
          v['placaNormalizada'] = null;
        }
        for (final k in ['leituras', 'abastecimentos', 'combustiveis']) {
          for (final r in arquivo[k] as List) {
            (r as Map)['veiculoId'] = carro;
            if (r['origem'] == 'inicial') r['id'] = 'inicial-$carro';
          }
        }
        await expectLater(
          backup.restaurar(backup.ler(bytes(arquivo))),
          throwsA(isA<RestauracaoBloqueada>()),
        );
        expect(await registros.listarAbastecimentos(carro), isEmpty);
      },
    );
  });

  test('3. postos que só diferem por maiúsculas são unificados', () async {
    await registros.salvarPosto(nome: 'Shell');
    final arquivo = await exportado();
    final postos = arquivo['postos'] as List;
    postos.add({
      ...(postos.single as Map).cast<String, dynamic>(),
      'id': 'p2',
      'nome': 'SHELL',
    });
    final destino = bancoVazio();
    addTearDown(destino.close);
    final repo = VeiculoRepositorioLocal(destino);
    final b = BackupLocal(repo);
    await b.restaurar(b.ler(bytes(arquivo)));
    expect(await RegistrosLocais(repo).listarPostos(), hasLength(1));
  });
}
