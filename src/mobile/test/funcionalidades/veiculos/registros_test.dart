import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/backup/dados/backup_local.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/registros_locais.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/registros.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo_repositorio.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart'
    hide Veiculo;

BancoLocal bancoVazio() => BancoLocal.comExecutor(NativeDatabase.memory());

CadastroVeiculo flex([String apelido = 'Carro', String? placa]) =>
    CadastroVeiculo(
      apelido: apelido,
      marca: 'Honda',
      modelo: 'Civic',
      ano: 2020,
      odometroInicialKm: 10000,
      placaNormalizada: placa,
      tipo: TipoVeiculo.carro,
      combustiveis: const {Combustivel.gasolinaComum, Combustivel.etanol},
      capacidadeTanqueMl: 50000,
    );

/// Uma hora atrás, mais [minutos].
DateTime instante([int minutos = 0]) =>
    DateTime.now().subtract(Duration(minutes: 60 - minutos));

DadosAbastecimento lancamento({
  required int km,
  DateTime? dataHora,
  Combustivel combustivel = Combustivel.etanol,
  int total = 23596,
  String? postoId,
  String? motivo,
}) => DadosAbastecimento(
  dataHora: dataHora ?? DateTime.now(),
  km: km,
  combustivel: combustivel,
  quantidadeMilesimos: 40000,
  precoMilesimos: 5899,
  totalCentavos: total,
  tanqueCheio: true,
  postoId: postoId,
  motivoCorrecao: motivo,
);

void main() {
  late BancoLocal banco;
  late VeiculoRepositorioLocal veiculos;
  late RegistrosLocais registros;
  late String carro;

  setUp(() async {
    banco = bancoVazio();
    veiculos = VeiculoRepositorioLocal(banco);
    registros = RegistrosLocais(veiculos);
    carro = await veiculos.cadastrar(flex());
  });
  tearDown(() => banco.close());

  Future<int?> atual() async =>
      (await veiculos.listarAtivos()).single.odometroAtualKm;

  group('odômetro', () {
    test(
      'cadastro cria a leitura inicial e grava tipo e combustíveis',
      () async {
        final v = (await veiculos.listarAtivos()).single;
        expect(v.tipo, TipoVeiculo.carro);
        expect(v.combustiveis, {Combustivel.gasolinaComum, Combustivel.etanol});
        expect(v.capacidadeTanqueMl, 50000);
        expect(v.odometroAtualKm, 10000);
        final leitura = (await registros.listarLeituras(carro)).single;
        expect(leitura.origem, OrigemLeitura.inicial);
      },
    );

    test('recusa valor menor e aceita como correção com motivo', () async {
      await registros.registrarLeitura(
        carro,
        km: 10250,
        dataHora: DateTime.now(),
      );
      expect(await atual(), 10250);

      await expectLater(
        registros.registrarLeitura(carro, km: 10100, dataHora: DateTime.now()),
        throwsA(
          isA<OdometroRecusado>().having((e) => e.minimo, 'minimo', 10250),
        ),
      );
      await expectLater(
        registros.registrarLeitura(
          carro,
          km: 10100,
          dataHora: DateTime.now(),
          motivoCorrecao: '  ',
        ),
        throwsA(isA<OdometroRecusado>()),
      );
      expect(await registros.listarLeituras(carro), hasLength(2));

      await registros.registrarLeitura(
        carro,
        km: 10100,
        dataHora: DateTime.now(),
        motivoCorrecao: 'erro de digitação',
      );
      expect(await atual(), 10100);
    });

    test('data passada fica entre as vizinhas, igual incluído', () async {
      await registros.registrarLeitura(
        carro,
        km: 10500,
        dataHora: DateTime.now(),
      );
      final ontem = DateTime.now().subtract(const Duration(days: 1));
      // Antes do cadastro: só a leitura inicial limita por cima.
      await expectLater(
        registros.registrarLeitura(carro, km: 10001, dataHora: ontem),
        throwsA(
          isA<OdometroRecusado>().having((e) => e.maximo, 'maximo', 10000),
        ),
      );
      await registros.registrarLeitura(carro, km: 10000, dataHora: ontem);
      expect(await atual(), 10500);
    });

    test('data futura é recusada', () async {
      await expectLater(
        registros.registrarLeitura(
          carro,
          km: 11000,
          dataHora: DateTime.now().add(const Duration(days: 1)),
        ),
        throwsA(isA<RegistroInvalido>()),
      );
    });

    test('editar o cadastro não altera o odômetro inicial', () async {
      await veiculos.atualizar(
        carro,
        CadastroVeiculo(
          apelido: 'Novo',
          marca: 'Honda',
          modelo: 'Civic',
          ano: 2020,
          odometroInicialKm: 1,
        ),
      );
      final v = (await veiculos.listarAtivos()).single;
      expect(v.odometroInicialKm, 10000);
      // Sem tipo no cadastro, o que já existia é mantido.
      expect(v.tipo, TipoVeiculo.carro);
      expect(v.combustiveis, hasLength(2));
      expect(v.capacidadeTanqueMl, 50000);
    });
  });

  group('abastecimento', () {
    test(
      'salva, atualiza o odômetro, edita e exclui de forma reversível',
      () async {
        final id = await registros.salvarAbastecimento(
          carro,
          lancamento(km: 10400),
        );
        expect(await atual(), 10400);

        await registros.salvarAbastecimento(
          carro,
          lancamento(km: 10420, dataHora: instante(61)),
          id: id,
        );
        expect(await atual(), 10420);
        expect(await registros.listarLeituras(carro), hasLength(2));

        await registros.excluirAbastecimento(id);
        expect(await registros.listarAbastecimentos(carro), isEmpty);
        expect(await atual(), 10000);

        await registros.desfazerExclusao(id);
        expect((await registros.listarAbastecimentos(carro)).single.km, 10420);
        expect(await atual(), 10420);
      },
    );

    test('recusa combustível incompatível sem gravar nada', () async {
      await expectLater(
        registros.salvarAbastecimento(
          carro,
          lancamento(km: 10400, combustivel: Combustivel.dieselS10),
        ),
        throwsA(isA<RegistroInvalido>()),
      );
      expect(await registros.listarAbastecimentos(carro), isEmpty);
      expect(await registros.listarLeituras(carro), hasLength(1));
    });

    test('retirar um combustível não altera lançamentos antigos', () async {
      final id = await registros.salvarAbastecimento(
        carro,
        lancamento(km: 10400),
      );
      await veiculos.atualizar(
        carro,
        CadastroVeiculo(
          apelido: 'Carro',
          marca: 'Honda',
          modelo: 'Civic',
          ano: 2020,
          odometroInicialKm: 10000,
          tipo: TipoVeiculo.carro,
          combustiveis: const {Combustivel.gasolinaComum},
        ),
      );
      final antigo = (await registros.listarAbastecimentos(carro)).single;
      expect(antigo.combustivel, Combustivel.etanol);
      await registros.salvarAbastecimento(
        carro,
        lancamento(km: antigo.km, dataHora: antigo.dataHora, total: 20000),
        id: id,
      );
    });

    test('outra garagem não enxerga nem altera', () async {
      final id = await registros.salvarAbastecimento(
        carro,
        lancamento(km: 10400),
      );
      final conta = RegistrosLocais(
        VeiculoRepositorioLocal(banco, issuer: 'i', subject: 's'),
      );
      expect(await conta.listarAbastecimentos(carro), isEmpty);
      expect(await conta.listarLeituras(carro), isEmpty);
      await expectLater(
        conta.excluirAbastecimento(id),
        throwsA(isA<RegistroInvalido>()),
      );
      await expectLater(
        conta.salvarAbastecimento(carro, lancamento(km: 20000)),
        throwsA(isA<RegistroInvalido>()),
      );
    });
  });

  group('postos', () {
    test('nome único sem diferenciar maiúsculas; renomear reflete', () async {
      final id = await registros.salvarPosto(nome: 'Posto Central');
      await expectLater(
        registros.salvarPosto(nome: ' posto central '),
        throwsA(isA<PostoDuplicado>()),
      );
      await registros.salvarAbastecimento(
        carro,
        lancamento(km: 10400, postoId: id),
      );
      await registros.salvarPosto(id: id, nome: 'Posto Novo');
      expect(
        (await registros.listarAbastecimentos(carro)).single.posto,
        'Posto Novo',
      );
    });

    test('posto em uso é inativado e volta ao ser recadastrado', () async {
      final usado = await registros.salvarPosto(nome: 'Usado');
      final livre = await registros.salvarPosto(nome: 'Livre');
      await registros.salvarAbastecimento(
        carro,
        lancamento(km: 10400, postoId: usado),
      );
      await registros.removerPosto(usado);
      await registros.removerPosto(livre);
      expect(await registros.listarPostos(), isEmpty);
      expect(
        (await registros.listarAbastecimentos(carro)).single.posto,
        'Usado',
      );
      expect(await registros.salvarPosto(nome: 'usado'), usado);
    });

    test('recadastrar posto inativo aplica bandeira e cidade novas', () async {
      final id = await registros.salvarPosto(nome: 'Shell');
      final uso = await registros.salvarPosto(nome: 'Outro');
      await registros.salvarAbastecimento(
        carro,
        lancamento(km: 10400, postoId: id),
      );
      await registros.removerPosto(id);
      await registros.salvarPosto(nome: 'Shell', cidade: 'Recife');
      final posto = (await registros.listarPostos()).firstWhere(
        (p) => p.id == id,
      );
      expect(posto.cidade, 'Recife');
      expect(uso, isNotEmpty);
    });
  });

  test('veículo sem tipo grava a capacidade digitada ao editar', () async {
    final id = await veiculos.cadastrar(
      CadastroVeiculo(
        apelido: 'Antigo',
        marca: 'Fiat',
        modelo: 'Uno',
        ano: 2013,
        odometroInicialKm: 100000,
      ),
    );
    await veiculos.atualizar(
      id,
      CadastroVeiculo(
        apelido: 'Antigo',
        marca: 'Fiat',
        modelo: 'Uno',
        ano: 2013,
        odometroInicialKm: 100000,
        capacidadeTanqueMl: 50000,
      ),
    );
    expect(
      (await veiculos.listarAtivos())
          .firstWhere((v) => v.id == id)
          .capacidadeTanqueMl,
      50000,
    );
  });

  test('vincular à conta leva todos os registros', () async {
    final posto = await registros.salvarPosto(nome: 'Central');
    await registros.salvarAbastecimento(
      carro,
      lancamento(km: 10400, postoId: posto),
    );
    final repositorioConta = VeiculoRepositorioLocal(
      banco,
      issuer: 'i',
      subject: 's',
    );
    final conta = RegistrosLocais(repositorioConta);
    final daConta = await conta.salvarPosto(nome: 'central');

    await repositorioConta.vincularLegados(confirmado: true);

    expect(
      (await repositorioConta.listarAtivos()).single.combustiveis,
      hasLength(2),
    );
    expect(await conta.listarLeituras(carro), hasLength(2));
    expect((await conta.listarAbastecimentos(carro)).single.postoId, daConta);
    expect(await conta.listarPostos(), hasLength(1));
    expect(await registros.listarPostos(), isEmpty);
    expect(await registros.listarLeituras(carro), isEmpty);
  });

  group('backup', () {
    Future<Map<String, Object?>> foto(BancoLocal b) async => {
      for (final tabela in [
        'veiculos',
        'veiculo_combustiveis',
        'leituras_odometro',
        'abastecimentos',
        'postos',
      ])
        tabela: [
          for (final linha
              in await b
                  .customSelect('SELECT * FROM $tabela ORDER BY id')
                  .get())
            linha.data,
        ],
    };

    Future<String> preencher() async {
      final posto = await registros.salvarPosto(
        nome: 'Central',
        cidade: 'Aqui',
      );
      final id = await registros.salvarAbastecimento(
        carro,
        lancamento(km: 10400, postoId: posto),
      );
      final excluido = await registros.salvarAbastecimento(
        carro,
        lancamento(km: 10500),
      );
      await registros.excluirAbastecimento(excluido);
      return id;
    }

    test('formato 2 vai e volta, incluindo excluídos, sem duplicar', () async {
      await preencher();
      final exportado = await BackupLocal(veiculos).exportar();
      final destino = bancoVazio();
      addTearDown(destino.close);
      final restauracao = BackupLocal(VeiculoRepositorioLocal(destino));
      final conteudo = restauracao.ler(exportado.bytes);

      expect((await restauracao.prever(conteudo)).registrosNovos, 2);
      await restauracao.restaurar(conteudo);
      expect(await foto(destino), await foto(banco));
      final repetido = await restauracao.restaurar(conteudo);
      expect(repetido.registrosNovos, 0);
      await restauracao.restaurar(conteudo, substituir: true);
      expect(await foto(destino), await foto(banco));
    });

    test(
      'arquivo do formato 1 com substituição não apaga o que não conhece',
      () async {
        await preencher();
        final v1 = utf8.encode(
          jsonEncode({
            'formato': formatoBackup,
            'versao': 1,
            'veiculos': [
              {
                'id': carro,
                'ativo': true,
                'principal': false,
                'criadoEm': 1700000000,
                'atualizadoEm': 1700000000,
                'apelido': 'Do arquivo',
                'marca': 'Honda',
                'modelo': 'Civic',
                'ano': 2020,
                'odometroInicialKm': 10000,
                'placaNormalizada': null,
              },
            ],
          }),
        );
        final antes = await foto(banco);
        final backup = BackupLocal(veiculos);
        await backup.restaurar(backup.ler(v1), substituir: true);

        final v = (await veiculos.listarAtivos()).single;
        expect(v.apelido, 'Do arquivo');
        expect(v.tipo, TipoVeiculo.carro);
        expect(v.capacidadeTanqueMl, 50000);
        expect(v.combustiveis, hasLength(2));
        final depois = await foto(banco);
        for (final tabela in antes.keys.skip(1)) {
          expect(depois[tabela], antes[tabela], reason: tabela);
        }
      },
    );

    test(
      'arquivo do formato 1 em instalação vazia cria a leitura inicial',
      () async {
        final destino = bancoVazio();
        addTearDown(destino.close);
        final repositorio = VeiculoRepositorioLocal(destino);
        final backup = BackupLocal(repositorio);
        await backup.restaurar(
          backup.ler(
            utf8.encode(
              jsonEncode({
                'formato': formatoBackup,
                'versao': 1,
                'veiculos': [
                  {
                    'id': 'antigo',
                    'ativo': true,
                    'principal': true,
                    'criadoEm': 1700000000,
                    'atualizadoEm': 1700000000,
                    'apelido': 'Antigo',
                    'marca': 'Fiat',
                    'modelo': 'Uno',
                    'ano': 2013,
                    'odometroInicialKm': 100000,
                    'placaNormalizada': 'ABC1D23',
                  },
                ],
              }),
            ),
          ),
        );
        final v = (await repositorio.listarAtivos()).single;
        expect(v.tipo, isNull);
        expect(v.combustiveis, isEmpty);
        expect(
          (await RegistrosLocais(repositorio).listarLeituras('antigo'))
              .single
              .km,
          100000,
        );
      },
    );

    test('recusa registros inconsistentes e não grava parcialmente', () async {
      await preencher();
      final valido = jsonDecode(
        utf8.decode((await BackupLocal(veiculos).exportar()).bytes),
      ) as Map<String, dynamic>;
      Map<String, dynamic> primeiro(String lista) =>
          (valido[lista] as List).first as Map<String, dynamic>;
      final backup = BackupLocal(veiculos);
      for (final (lista, troca) in <(String, Map<String, Object?>)>[
        ('abastecimentos', {'veiculoId': 'inexistente'}),
        ('abastecimentos', {'totalCentavos': 0}),
        ('abastecimentos', {'combustivel': 'agua'}),
        ('abastecimentos', {'postoId': 'inexistente'}),
        ('leituras', {'km': -1}),
        ('leituras', {'origem': 'outra'}),
        ('postos', {'nome': ' '}),
        ('veiculos', {'tipo': 'navio'}),
        ('combustiveis', {'excluidoEm': 'ontem'}),
      ]) {
        final bytes = utf8.encode(
          jsonEncode({
            ...valido,
            lista: [
              {...primeiro(lista), ...troca},
              ...(valido[lista] as List).skip(1),
            ],
          }),
        );
        expect(
          () => backup.ler(bytes),
          throwsA(isA<BackupInvalido>()),
          reason: '$lista $troca',
        );
      }
    });
  });
}
