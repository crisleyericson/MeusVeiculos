import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/lembretes/dados/lembretes_locais.dart';
import 'package:meus_veiculos/funcionalidades/lembretes/dominio/lembretes.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/manutencoes_locais.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/registros_locais.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/manutencoes.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/registros.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo_repositorio.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart';

void main() {
  late BancoLocal banco;
  late VeiculoRepositorioLocal veiculos;
  late RegistrosLocais registros;
  late LembretesLocais lembretes;
  late String veiculoId;

  setUp(() async {
    banco = BancoLocal.comExecutor(NativeDatabase.memory());
    veiculos = VeiculoRepositorioLocal(banco);
    registros = RegistrosLocais(
      veiculos,
      agora: () => DateTime(2026, 12, 22, 10),
    );
    lembretes = LembretesLocais(registros);
    veiculoId = await veiculos.cadastrar(
      CadastroVeiculo(
        apelido: 'Carro',
        marca: 'Fiat',
        modelo: 'Pulse',
        ano: 2024,
        placaNormalizada: 'ABC1D23',
        odometroInicialKm: 20000,
        dataLeituraInicial: DateTime(2026, 12, 20),
      ),
    );
  });

  tearDown(() => banco.close());

  test('cria, edita, exclui logicamente e desfaz exclusão', () async {
    final id = await lembretes.salvar(
      veiculoId,
      DadosLembrete(
        titulo: 'Troca de óleo',
        dataAlvo: DateTime(2027, 1, 20),
        odometroAlvoKm: 25000,
        antecedenciaDias: antecedenciaPadraoDias,
        antecedenciaKm: antecedenciaPadraoKm,
        categoriaManutencao: CategoriaManutencao.oleo,
      ),
    );

    var ativos = await lembretes.listarAtivos(veiculoId);
    expect(ativos, hasLength(1));
    expect(ativos.single.titulo, 'Troca de óleo');
    expect(ativos.single.horaNotificacaoMinutos, 480);

    await lembretes.salvar(
      veiculoId,
      DadosLembrete(
        titulo: 'Troca de óleo sintético',
        dataAlvo: DateTime(2027, 2, 1),
        horaNotificacaoMinutos: 9 * 60 + 30,
        odometroAlvoKm: 26000,
        antecedenciaDias: 10,
        antecedenciaKm: null,
      ),
      id: id,
    );

    final editado = await lembretes.buscarPorId(id);
    expect(editado!.titulo, 'Troca de óleo sintético');
    expect(editado.horaNotificacaoMinutos, 570);
    expect(editado.antecedenciaKm, isNull);

    await lembretes.excluir(id);
    expect(await lembretes.listarAtivos(veiculoId), isEmpty);

    await lembretes.desfazerExclusao(id);
    expect(await lembretes.listarAtivos(veiculoId), hasLength(1));
  });

  test('conclusão recorrente cria próximo atomicamente e trata virada de mês sem duplicar', () async {
    final id = await lembretes.salvar(
      veiculoId,
      DadosLembrete(
        titulo: 'Revisão mensal',
        dataAlvo: DateTime(2027, 1, 31),
        odometroAlvoKm: 25000,
        antecedenciaDias: 7,
        antecedenciaKm: 200,
        recorrenciaMeses: 1,
        recorrenciaKm: 5000,
      ),
    );

    final resultado = await lembretes.concluir(
      id,
      DadosConclusaoLembrete(
        dataConclusao: DateTime(2027, 1, 31, 16, 0),
        odometroConclusaoKm: 25300,
      ),
    );

    expect(resultado.concluido.concluido, isTrue);
    expect(resultado.proximo, isNotNull);
    expect(resultado.proximo!.dataAlvo, DateTime(2027, 2, 28));
    expect(resultado.proximo!.odometroAlvoKm, 30300);
    expect(resultado.proximo!.lembreteOrigemId, id);

    // Tentativa repetida de conclusão não cria sucessor duplicado.
    final repetido = await lembretes.concluir(
      id,
      DadosConclusaoLembrete(
        dataConclusao: DateTime(2027, 2, 1),
        odometroConclusaoKm: 26000,
      ),
    );
    expect(repetido.proximo!.id, resultado.proximo!.id);
    expect(await lembretes.listarAtivos(veiculoId), hasLength(1));
    expect(await lembretes.listarConcluidos(veiculoId), hasLength(1));
  });

  test(
    'falha na criação do próximo recorrente reverte conclusão atomicamente',
    () async {
      final id = await lembretes.salvar(
        veiculoId,
        DadosLembrete(
          titulo: 'Alinhamento',
          dataAlvo: DateTime(2027, 1, 10),
          recorrenciaDias: 90,
        ),
      );

      await expectLater(
        () => lembretes.concluir(
          id,
          DadosConclusaoLembrete(dataConclusao: DateTime(2027, 1, 10)),
          antesDeInserirProximo: () => throw StateError('falha simulada'),
        ),
        throwsStateError,
      );

      final ativos = await lembretes.listarAtivos(veiculoId);
      expect(ativos, hasLength(1));
      expect(ativos.single.id, id);
      expect(ativos.single.concluido, isFalse);
      expect(await lembretes.listarConcluidos(veiculoId), isEmpty);
    },
  );

  test(
    'isola lembretes e vínculos de manutenção por veículo e conta',
    () async {
      final outroVeiculo = await veiculos.cadastrar(
        CadastroVeiculo(
          apelido: 'Moto',
          marca: 'Honda',
          modelo: 'CB 300F',
          ano: 2024,
          placaNormalizada: 'DEF4G56',
          odometroInicialKm: 5000,
          dataLeituraInicial: DateTime(2026, 12, 20),
        ),
      );
      final manutencoes = ManutencoesLocais(registros);
      final mOutro = await manutencoes.salvar(
        outroVeiculo,
        DadosManutencao(
          dataHora: DateTime(2026, 12, 22, 9),
          km: 5100,
          tipo: TipoManutencao.preventiva,
          categoria: CategoriaManutencao.oleo,
          totalCentavos: 10000,
        ),
      );

      // Vínculo com manutenção de outro veículo é recusado.
      await expectLater(
        () => lembretes.salvar(
          veiculoId,
          DadosLembrete(
            titulo: 'Próximo óleo',
            odometroAlvoKm: 25000,
            manutencaoOrigemId: mOutro,
          ),
        ),
        throwsA(isA<RegistroInvalido>()),
      );

      // Isolamento entre contas.
      final idLocal = await lembretes.salvar(
        veiculoId,
        DadosLembrete(titulo: 'Seguro', dataAlvo: DateTime(2027, 5, 1)),
      );
      final outraContaVeiculos = VeiculoRepositorioLocal(
        banco,
        issuer: 'https://auth.exemplo',
        subject: 'user-2',
      );
      final outraContaLembretes = LembretesLocais(
        RegistrosLocais(outraContaVeiculos),
      );

      expect(await outraContaLembretes.buscarPorId(idLocal), isNull);
      expect(await outraContaLembretes.listarTodosAtivos(), isEmpty);
      await expectLater(
        () => outraContaLembretes.concluir(
          idLocal,
          DadosConclusaoLembrete(dataConclusao: DateTime(2026, 12, 22)),
        ),
        throwsA(isA<RegistroInvalido>()),
      );
    },
  );
}
