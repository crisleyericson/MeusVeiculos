import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo_repositorio.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart'
    hide Veiculo;

/// Simula falha de leitura do armazenamento local.
class _FalhaNaLeitura extends QueryInterceptor {
  @override
  Future<List<Map<String, Object?>>> runSelect(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) => Future.error(StateError('falha simulada de leitura'));
}

void main() {
  late BancoLocal banco;
  late VeiculoRepositorioLocal repositorio;

  setUp(() {
    banco = BancoLocal.comExecutor(NativeDatabase.memory());
    repositorio = VeiculoRepositorioLocal(banco);
  });

  tearDown(() => banco.close());

  test('garagem sem registros devolve lista vazia sem lancar erro', () async {
    expect(await repositorio.listarAtivos(), isEmpty);
  });

  test('registros persistidos sao mapeados para o dominio', () async {
    final id = await banco.inserirVeiculo();

    final veiculos = await repositorio.listarAtivos();

    expect(veiculos, hasLength(1));
    expect(veiculos.single, isA<Veiculo>());
    expect(veiculos.single.id, id);
    expect(veiculos.single.ativo, isTrue);
    expect(veiculos.single.principal, isFalse);
  });

  test('veiculos inativos nao aparecem na garagem ativa', () async {
    await banco.inserirVeiculo();
    await banco
        .into(banco.veiculos)
        .insert(
          VeiculosCompanion.insert(id: 'inativo-1', ativo: const Value(false)),
        );

    final veiculos = await repositorio.listarAtivos();

    expect(veiculos.map((v) => v.id), isNot(contains('inativo-1')));
    expect(veiculos, hasLength(1));
  });

  test(
    'falha de leitura propaga excecao em vez de devolver lista vazia',
    () async {
      final bancoComFalha = BancoLocal.comExecutor(
        NativeDatabase.memory().interceptWith(_FalhaNaLeitura()),
      );
      addTearDown(bancoComFalha.close);

      expect(
        VeiculoRepositorioLocal(bancoComFalha).listarAtivos(),
        throwsA(isA<StateError>()),
      );
    },
  );

  test('placa duplicada gera erro de domínio inclusive em inativo', () async {
    await repositorio.cadastrar(
      CadastroVeiculo(
        apelido: 'A',
        marca: 'M',
        modelo: 'X',
        ano: 2026,
        odometroInicialKm: 0,
        placaNormalizada: 'ABC1234',
      ),
    );
    await banco
        .update(banco.veiculos)
        .write(const VeiculosCompanion(ativo: Value(false)));
    expect(
      () => repositorio.cadastrar(
        CadastroVeiculo(
          apelido: 'B',
          marca: 'M',
          modelo: 'X',
          ano: 2026,
          odometroInicialKm: 0,
          placaNormalizada: 'abc-1234',
        ),
      ),
      throwsA(isA<PlacaDuplicada>()),
    );
  });

  for (final variante in [
    'ABC1234',
    'abc1234',
    'ABC-1234',
    'abc-1234',
    'ABC 1234',
  ]) {
    test(
      'placa formato antigo duplicada ($variante) gera PlacaDuplicada',
      () async {
        await repositorio.cadastrar(
          CadastroVeiculo(
            apelido: 'A',
            marca: 'M',
            modelo: 'X',
            ano: 2026,
            odometroInicialKm: 0,
            placaNormalizada: 'ABC1234',
          ),
        );
        expect(
          () => repositorio.cadastrar(
            CadastroVeiculo(
              apelido: 'B',
              marca: 'M',
              modelo: 'X',
              ano: 2026,
              odometroInicialKm: 0,
              placaNormalizada: variante,
            ),
          ),
          throwsA(isA<PlacaDuplicada>()),
        );
      },
    );
  }

  for (final variante in ['ABC1D23', 'abc1d23', 'ABC 1D23', 'abc-1d23']) {
    test('placa Mercosul duplicada ($variante) gera PlacaDuplicada', () async {
      await repositorio.cadastrar(
        CadastroVeiculo(
          apelido: 'A',
          marca: 'M',
          modelo: 'X',
          ano: 2026,
          odometroInicialKm: 0,
          placaNormalizada: 'ABC1D23',
        ),
      );
      expect(
        () => repositorio.cadastrar(
          CadastroVeiculo(
            apelido: 'B',
            marca: 'M',
            modelo: 'X',
            ano: 2026,
            odometroInicialKm: 0,
            placaNormalizada: variante,
          ),
        ),
        throwsA(isA<PlacaDuplicada>()),
      );
    });
  }

  test('veiculos sem placa nao conflitam entre si', () async {
    await banco.inserirVeiculo();
    await banco.inserirVeiculo();

    final veiculos = await repositorio.listarAtivos();

    expect(veiculos, hasLength(2));
  });

  test('placa duplicada gera PlacaDuplicada mesmo atraves do isolate de fundo usado em producao', () async {
    final diretorioTemporario = Directory.systemTemp.createTempSync('qoe_db_');
    addTearDown(() => diretorioTemporario.deleteSync(recursive: true));
    final arquivoBanco = File(
      '${diretorioTemporario.path}${Platform.pathSeparator}db.sqlite',
    );

    final bancoReal = BancoLocal.comExecutor(
      NativeDatabase.createInBackground(arquivoBanco),
    );
    addTearDown(bancoReal.close);
    final repositorioReal = VeiculoRepositorioLocal(bancoReal);

    await repositorioReal.cadastrar(
      CadastroVeiculo(
        apelido: 'A',
        marca: 'M',
        modelo: 'X',
        ano: 2026,
        odometroInicialKm: 0,
        placaNormalizada: 'ABC1234',
      ),
    );

    expect(
      () => repositorioReal.cadastrar(
        CadastroVeiculo(
          apelido: 'B',
          marca: 'M',
          modelo: 'X',
          ano: 2026,
          odometroInicialKm: 0,
          placaNormalizada: 'abc-1234',
        ),
      ),
      throwsA(isA<PlacaDuplicada>()),
    );
  });

  test('define o primeiro principal e substitui somente ativos', () async {
    final primeiro = await banco.inserirVeiculo();
    final segundo = await banco.inserirVeiculo();
    await banco
        .into(banco.veiculos)
        .insert(
          VeiculosCompanion.insert(id: 'inativo', ativo: const Value(false)),
        );

    await repositorio.definirPrincipal(primeiro);
    await repositorio.definirPrincipal(segundo);

    final linhas = await banco.select(banco.veiculos).get();
    expect(linhas.singleWhere((l) => l.id == primeiro).principal, isFalse);
    expect(linhas.singleWhere((l) => l.id == segundo).principal, isTrue);
    expect(linhas.singleWhere((l) => l.id == 'inativo').principal, isFalse);
  });

  test('rollback preserva principal quando a marcação falha', () async {
    final primeiro = await banco.inserirVeiculo();
    final segundo = await banco.inserirVeiculo();
    await repositorio.definirPrincipal(primeiro);
    final comFalha = VeiculoRepositorioLocal(
      banco,
      antesDeMarcarPrincipal: () => throw StateError('falha injetada'),
    );

    expect(() => comFalha.definirPrincipal(segundo), throwsStateError);
    final linhas = await banco.select(banco.veiculos).get();
    expect(linhas.singleWhere((l) => l.id == primeiro).principal, isTrue);
    expect(linhas.singleWhere((l) => l.id == segundo).principal, isFalse);
  });

  test('schema de producao esta versionado desde a primeira versao', () {
    expect(banco.schemaVersion, 8);
  });
}
