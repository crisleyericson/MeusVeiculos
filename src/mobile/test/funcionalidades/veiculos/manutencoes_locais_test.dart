import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/manutencoes_locais.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/registros_locais.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/manutencoes.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/registros.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart'
    hide Veiculo;

import 'registros_test.dart' show bancoVazio, flex, lancamento;
import '../../suporte/schema_anterior.dart';

DadosManutencao servico({
  required int km,
  DateTime? dataHora,
  int total = 20000,
  int? pecas,
  int? maoDeObra,
  CategoriaManutencao categoria = CategoriaManutencao.oleo,
  String? descricao,
  String? motivo,
}) => DadosManutencao(
  dataHora: dataHora ?? DateTime.now(),
  km: km,
  tipo: TipoManutencao.preventiva,
  categoria: categoria,
  totalCentavos: total,
  pecasCentavos: pecas,
  maoDeObraCentavos: maoDeObra,
  descricao: descricao,
  motivoCorrecao: motivo,
);

void main() {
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
  });
  tearDown(() => banco.close());

  Future<int?> atual() async =>
      (await veiculos.listarAtivos()).single.odometroAtualKm;

  test('salva em centavos, gera a leitura vinculada e lista', () async {
    final id = await manutencoes.salvar(
      carro,
      servico(km: 10500, pecas: 12010, maoDeObra: 7990, descricao: 'Óleo 5W30'),
    );
    final m = (await manutencoes.listar(carro)).single;
    expect(m.id, id);
    expect(m.km, 10500);
    expect(m.totalCentavos, 20000);
    expect(m.somaCentavos, 20000);
    expect(m.divergente, isFalse);
    expect(await atual(), 10500);
    final leitura = (await registros.listarLeituras(carro))
        .firstWhere((l) => l.origem == OrigemLeitura.manutencao);
    expect(leitura.km, 10500);
  });

  test(
    'aceita total zero e recusa negativos e "outros" sem descrição',
    () async {
      await manutencoes.salvar(carro, servico(km: 10100, total: 0));
      await expectLater(
        manutencoes.salvar(carro, servico(km: 10200, total: -1)),
        throwsA(isA<RegistroInvalido>()),
      );
      await expectLater(
        manutencoes.salvar(
          carro,
          servico(km: 10200, categoria: CategoriaManutencao.outros),
        ),
        throwsA(isA<RegistroInvalido>()),
      );
      expect(await manutencoes.listar(carro), hasLength(1));
      expect(await registros.listarLeituras(carro), hasLength(2));
    },
  );

  test('aviso de divergência acima de R\$ 0,05', () {
    expect(totalDivergente(10000, 5000, 15005), isFalse);
    expect(totalDivergente(10000, 5000, 15006), isTrue);
    expect(totalDivergente(null, null, 100), isFalse);
  });

  test(
    'regressão recusada sem gravar nada; correção com motivo aceita',
    () async {
      await manutencoes.salvar(carro, servico(km: 10500));
      await expectLater(
        manutencoes.salvar(carro, servico(km: 10100)),
        throwsA(isA<OdometroRecusado>()),
      );
      expect(await manutencoes.listar(carro), hasLength(1));
      await manutencoes.salvar(
        carro,
        servico(km: 10100, motivo: 'Painel trocado'),
      );
      expect(await manutencoes.listar(carro), hasLength(2));
    },
  );

  test('retroativo coerente entre leituras', () async {
    final base = DateTime.now().subtract(const Duration(days: 10));
    await registros.ajustarDataLeituraInicial(
      carro,
      base.subtract(const Duration(days: 5)),
    );
    await registros.registrarLeitura(
      carro,
      km: 11000,
      dataHora: DateTime.now(),
    );
    await manutencoes.salvar(
      carro,
      servico(km: 10500, dataHora: base.add(const Duration(days: 5))),
    );
    expect(await manutencoes.listar(carro), hasLength(1));
  });

  test('abastecimento posterior respeita a leitura da manutenção', () async {
    await registros.ajustarDataLeituraInicial(
      carro,
      DateTime.now().subtract(const Duration(days: 1)),
    );
    await manutencoes.salvar(
      carro,
      servico(
        km: 10800,
        dataHora: DateTime.now().subtract(const Duration(hours: 2)),
      ),
    );
    await expectLater(
      registros.salvarAbastecimento(carro, lancamento(km: 10700)),
      throwsA(isA<OdometroRecusado>()),
    );
  });

  test('editar outro campo não reavalia a leitura; editar km sim', () async {
    final id = await manutencoes.salvar(carro, servico(km: 10500));
    await registros.registrarLeitura(
      carro,
      km: 10900,
      dataHora: DateTime.now().add(const Duration(seconds: 30)),
    );
    // Só a observação muda: aceita mesmo com a leitura seguinte já maior.
    await manutencoes.salvar(
      carro,
      DadosManutencao(
        dataHora: (await manutencoes.listar(carro)).single.dataHora,
        km: 10500,
        tipo: TipoManutencao.corretiva,
        categoria: CategoriaManutencao.freios,
        totalCentavos: 20000,
        observacao: 'Pastilhas',
      ),
      id: id,
    );
    final m = (await manutencoes.listar(carro)).single;
    expect(m.observacao, 'Pastilhas');
    expect(m.tipo, TipoManutencao.corretiva);
    await expectLater(
      manutencoes.salvar(
        carro,
        servico(km: 11500, dataHora: m.dataHora),
        id: id,
      ),
      throwsA(isA<OdometroRecusado>()),
    );
  });

  test('exclui e desfaz junto com a leitura, sem tocar nas demais', () async {
    final id = await manutencoes.salvar(carro, servico(km: 10500));
    final antes = (await registros.listarLeituras(carro)).length;
    await manutencoes.excluir(id);
    expect(await manutencoes.listar(carro), isEmpty);
    expect(await registros.listarLeituras(carro), hasLength(antes - 1));
    expect(await atual(), 10000);
    await manutencoes.desfazerExclusao(id);
    expect(await manutencoes.listar(carro), hasLength(1));
    expect(await atual(), 10500);
  });

  test('isola por conta', () async {
    final id = await manutencoes.salvar(carro, servico(km: 10500));
    final outra = ManutencoesLocais(
      RegistrosLocais(
        VeiculoRepositorioLocal(banco, issuer: 'a', subject: 'b'),
      ),
    );
    expect(await outra.listar(carro), isEmpty);
    await expectLater(outra.excluir(id), throwsA(isA<RegistroInvalido>()));
    await expectLater(
      outra.salvar(carro, servico(km: 10600)),
      throwsA(isA<RegistroInvalido>()),
    );
  });

  test('falha ao gravar a leitura desfaz a manutenção (atomicidade)', () async {
    await banco.customStatement(
      'CREATE TRIGGER falha BEFORE INSERT ON leituras_odometro '
      "WHEN NEW.origem = 'manutencao' BEGIN SELECT RAISE(ABORT, 'falha'); END",
    );
    await expectLater(
      manutencoes.salvar(carro, servico(km: 10500)),
      throwsA(anything),
    );
    expect(await manutencoes.listar(carro), isEmpty);
    expect(await banco.select(banco.manutencoes).get(), isEmpty);
  });

  test('migração 5 → 6 só acrescenta e preserva os dados', () async {
    final dir = Directory.systemTemp.createTempSync('mig6');
    addTearDown(() => dir.deleteSync(recursive: true));
    final arquivo = File('${dir.path}/b.db');
    var b = BancoLocal.comExecutor(NativeDatabase(arquivo));
    final v = VeiculoRepositorioLocal(b);
    final id = await v.cadastrar(flex());
    final r = RegistrosLocais(v);
    await r.salvarAbastecimento(id, lancamento(km: 10400));
    await removerEstruturaSchema8(b);
    await b.customStatement('DROP TABLE manutencoes');
    await b.customStatement(
      'ALTER TABLE leituras_odometro DROP COLUMN manutencao_id',
    );
    await b.customStatement('PRAGMA user_version = 5');
    await b.close();

    b = BancoLocal.comExecutor(NativeDatabase(arquivo));
    addTearDown(b.close);
    final v2 = VeiculoRepositorioLocal(b);
    final r2 = RegistrosLocais(v2);
    expect(await r2.listarAbastecimentos(id), hasLength(1));
    expect(await r2.listarLeituras(id), hasLength(2));
    expect(await ManutencoesLocais(r2).listar(id), isEmpty);
    await ManutencoesLocais(r2).salvar(id, servico(km: 10500));
    expect(await ManutencoesLocais(r2).listar(id), hasLength(1));
  });
}
