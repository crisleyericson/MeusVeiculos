import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/backup/dados/backup_local.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo_repositorio.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart';

/// Banco no formato do app instalado (schema 2), com todas as colunas.
BancoLocal bancoInstalado() => BancoLocal.comExecutor(
  NativeDatabase.memory(
    setup: (db) {
      db.execute(
        'CREATE TABLE veiculos (id TEXT NOT NULL PRIMARY KEY, ativo INTEGER NOT NULL DEFAULT 1, principal INTEGER NOT NULL DEFAULT 0, criado_em INTEGER NOT NULL DEFAULT (CAST(strftime(\'%s\', CURRENT_TIMESTAMP) AS INTEGER)), atualizado_em INTEGER NOT NULL DEFAULT (CAST(strftime(\'%s\', CURRENT_TIMESTAMP) AS INTEGER)), apelido TEXT, marca TEXT, modelo TEXT, ano INTEGER, odometro_inicial_km INTEGER, placa_normalizada TEXT)',
      );
      db.execute(
        'CREATE UNIQUE INDEX veiculos_placa_normalizada_unica ON veiculos (placa_normalizada)',
      );
      db.execute(
        "INSERT INTO veiculos VALUES ('carro', 1, 1, 1700000000, 1700000100, 'Carro', 'Fiat', 'Uno', 2013, 100000, 'ABC1D23')",
      );
      db.execute(
        "INSERT INTO veiculos VALUES ('moto', 0, 0, 1700000200, 1700000300, 'Moto', 'Honda', 'CB', 2012, 42000, NULL)",
      );
      db.execute('PRAGMA user_version = 2');
    },
  ),
);

BancoLocal bancoVazio() => BancoLocal.comExecutor(NativeDatabase.memory());

CadastroVeiculo cadastro(String apelido, [String? placa]) => CadastroVeiculo(
  apelido: apelido,
  marca: 'Marca',
  modelo: 'Modelo',
  ano: 2020,
  odometroInicialKm: 10,
  placaNormalizada: placa,
);

Future<List<Map<String, dynamic>>> linhas(BancoLocal banco) async =>
    [for (final v in await banco.select(banco.veiculos).get()) v.toJson()]
      ..sort((a, b) => (a['id'] as String).compareTo(b['id'] as String));

Uint8List arquivo(Object conteudo) => utf8.encode(jsonEncode(conteudo));

void main() {
  late BancoLocal origem;
  late BackupLocal backup;

  setUp(() {
    origem = bancoInstalado();
    backup = BackupLocal(VeiculoRepositorioLocal(origem));
  });
  tearDown(() => origem.close());

  test('migração do banco instalado preserva todos os valores', () async {
    final dados = await linhas(origem);
    expect(dados, hasLength(2));
    expect(dados.first, {
      'id': 'carro',
      'issuer': null,
      'subject': null,
      'ativo': true,
      'principal': true,
      'criadoEm': 1700000000000,
      'atualizadoEm': 1700000100000,
      'apelido': 'Carro',
      'marca': 'Fiat',
      'modelo': 'Uno',
      'ano': 2013,
      'odometroInicialKm': 100000,
      'placaNormalizada': 'ABC1D23',
      'tipo': null,
      'capacidadeTanqueMl': null,
      'capacidadeGnvMilesimosM3': null,
    });
    expect(dados.last['ativo'], isFalse);
  });

  test('ida e volta em instalação vazia devolve os mesmos valores', () async {
    final exportado = await backup.exportar();
    expect(exportado.total, 2);
    final destino = bancoVazio();
    addTearDown(destino.close);
    final restauracao = BackupLocal(VeiculoRepositorioLocal(destino));
    final resumo = await restauracao.restaurar(
      restauracao.ler(exportado.bytes),
    );
    expect(resumo.adicionados, 2);
    expect(await linhas(destino), await linhas(origem));
  });

  test('não leva nem altera dados de conta', () async {
    final conta = VeiculoRepositorioLocal(
      origem,
      issuer: 'https://id.invalid',
      subject: 'segredo',
    );
    await conta.cadastrar(cadastro('Da conta', 'XYZ1234'));
    final exportado = await backup.exportar();
    final texto = utf8.decode(exportado.bytes);
    expect(exportado.total, 2);
    expect(texto, isNot(contains('Da conta')));
    expect(texto, isNot(contains('segredo')));

    // Um arquivo da conta restaurado no modo local não toca nos originais.
    final daConta = await BackupLocal(conta).exportar();
    final antes = await linhas(origem);
    for (final substituir in [false, true]) {
      await expectLater(
        backup.restaurar(backup.ler(daConta.bytes), substituir: substituir),
        throwsA(isA<RestauracaoBloqueada>()),
      );
    }
    expect(await linhas(origem), antes);
  });

  test('mantém existentes por padrão e substitui só se pedido', () async {
    final exportado = await backup.exportar();
    final repositorio = VeiculoRepositorioLocal(origem);
    await repositorio.atualizar('carro', cadastro('Editado', 'ABC1D23'));
    final registros = backup.ler(exportado.bytes);

    expect((await backup.prever(registros)).mantidos, 2);
    await backup.restaurar(registros);
    expect((await origem.buscarVeiculoPorId('carro'))!.apelido, 'Editado');

    final resumo = await backup.restaurar(registros, substituir: true);
    expect(resumo.substituidos, 2);
    final carro = (await origem.buscarVeiculoPorId('carro'))!;
    expect(carro.apelido, 'Carro');
    expect(carro.principal, isTrue);
  });

  test('placa igual com outro id bloqueia sem alterar o banco', () async {
    final exportado = await backup.exportar();
    final destino = bancoVazio();
    addTearDown(destino.close);
    final repositorio = VeiculoRepositorioLocal(destino);
    final outro = await repositorio.cadastrar(cadastro('Outro'));
    await repositorio.definirPrincipal(outro);
    final restauracao = BackupLocal(repositorio);

    await restauracao.restaurar(restauracao.ler(exportado.bytes));
    final ativos = await repositorio.listarAtivos();
    expect(ativos.map((v) => v.apelido), ['Carro', 'Outro']);
    expect(ativos.where((v) => v.principal).single.id, outro);

    await destino.delete(destino.veiculos).go();
    await repositorio.cadastrar(cadastro('Mesma placa', 'ABC1D23'));
    final antes = await linhas(destino);
    await expectLater(
      restauracao.restaurar(restauracao.ler(exportado.bytes)),
      throwsA(isA<RestauracaoBloqueada>()),
    );
    expect(await linhas(destino), antes);
  });

  test('falha no meio da gravação desfaz tudo', () async {
    final exportado = await backup.exportar();
    final destino = bancoVazio();
    addTearDown(destino.close);
    final restauracao = BackupLocal(VeiculoRepositorioLocal(destino));
    final registros = restauracao.ler(exportado.bytes);
    await destino.customStatement(
      "CREATE TRIGGER falha BEFORE INSERT ON veiculos WHEN NEW.id = 'moto' "
      "BEGIN SELECT RAISE(ABORT, 'falha simulada'); END",
    );
    await expectLater(restauracao.restaurar(registros), throwsA(anything));
    expect(await linhas(destino), isEmpty);
  });

  test('recusa arquivo inválido ou de versão futura', () async {
    final valido = jsonDecode(
      utf8.decode((await backup.exportar()).bytes),
    ) as Map<String, dynamic>;
    final veiculo = (valido['veiculos'] as List).first as Map<String, dynamic>;
    final invalidos = <Uint8List>[
      Uint8List.fromList([0xff, 0xfe, 0x00]),
      utf8.encode('{"formato":'),
      arquivo([]),
      arquivo({...valido, 'formato': 'outro'}),
      arquivo({...valido, 'versao': versaoBackup + 1}),
      arquivo({...valido, 'veiculos': null}),
      for (final troca in <Map<String, Object?>>[
        {'id': ''},
        {'ativo': 1},
        {'criadoEm': -1},
        {'odometroInicialKm': -5},
        {'placaNormalizada': 'abc-1d23'},
      ])
        arquivo({
          ...valido,
          'veiculos': [
            {...veiculo, ...troca},
          ],
        }),
      arquivo({
        ...valido,
        'veiculos': [veiculo, veiculo],
      }),
      Uint8List(tamanhoMaximoBackup + 1),
    ];
    for (final bytes in invalidos) {
      expect(() => backup.ler(bytes), throwsA(isA<BackupInvalido>()));
    }
  });

  test('registro legado incompleto também vai e volta', () async {
    await origem
        .into(origem.veiculos)
        .insert(VeiculosCompanion.insert(id: 'antigo', ano: const Value(null)));
    final exportado = await backup.exportar();
    expect(backup.ler(exportado.bytes).veiculos, hasLength(3));
  });
}
