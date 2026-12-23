import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/backup/dados/backup_local.dart';
import 'package:meus_veiculos/funcionalidades/lembretes/dados/lembretes_locais.dart';
import 'package:meus_veiculos/funcionalidades/lembretes/dados/notificacoes_lembretes.dart';
import 'package:meus_veiculos/funcionalidades/lembretes/dominio/lembretes.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/registros_locais.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo_repositorio.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart';

import 'agendador_nativo_fake.dart';
import '../../suporte/schema_anterior.dart';

class _FusoFixo implements ProvedorFusoHorario {
  @override
  Future<String?> obterFusoIana() async => 'America/Sao_Paulo';

  @override
  void aoMudarFusoOuRelogio(void Function()? callback) {}
}

/// Protocolo N1 → D → N2, revisão persistente e recuperação (achados 1–4 da
/// auditoria). Cada teste usa o fake nativo fiel ao contrato do Kotlin.
void main() {
  late BancoLocal banco;
  late VeiculoRepositorioLocal veiculos;
  late RegistrosLocais registros;
  late LembretesLocais lembretes;
  late AgendadorNativoFake nativo;
  late ServicoNotificacoesLembretes servico;
  late String veiculoId;
  late DateTime agora;

  ServicoNotificacoesLembretes novoServico() => ServicoNotificacoesLembretes(
    lembretes,
    nativo,
    agora: () => agora,
    fusoHorario: _FusoFixo(),
    coordenador: CoordenadorSessaoNotificacoes(),
  );

  Future<String> lembreteKm(int alvo) => servico.salvarLembrete(
    veiculoId,
    DadosLembrete(titulo: 'Km', odometroAlvoKm: alvo, antecedenciaKm: 200),
  );

  Future<String> lembreteData() => servico.salvarLembrete(
    veiculoId,
    DadosLembrete(
      titulo: 'Data',
      dataAlvo: DateTime(2027, 1, 10),
      horaNotificacaoMinutos: 540,
      antecedenciaDias: 7,
    ),
  );

  Future<void> leitura(int km, int minuto) => registros.registrarLeitura(
    veiculoId,
    km: km,
    dataHora: DateTime(2026, 12, 22, 11, minuto),
  );

  setUp(() async {
    agora = DateTime(2026, 12, 22, 12);
    banco = BancoLocal.comExecutor(NativeDatabase.memory());
    veiculos = VeiculoRepositorioLocal(banco);
    registros = RegistrosLocais(veiculos, agora: () => agora);
    lembretes = LembretesLocais(registros);
    nativo = AgendadorNativoFake();
    servico = novoServico();
    veiculoId = await veiculos.cadastrar(
      CadastroVeiculo(
        apelido: 'Carro',
        marca: 'Fiat',
        modelo: 'Pulse',
        ano: 2024,
        placaNormalizada: 'ABC1D23',
        odometroInicialKm: 10000,
        dataLeituraInicial: DateTime(2026, 12, 20),
      ),
    );
  });

  tearDown(() => banco.close());

  group('N1 antes do Drift', () {
    test(
      'falha em iniciarTransicao aborta a edição sem tocar no Drift',
      () async {
        final id = await lembreteKm(11000);
        final antes = (await lembretes.buscarPorId(id))!;

        nativo.falharIniciarTransicao = true;
        await expectLater(
          servico.salvarLembrete(
            veiculoId,
            DadosLembrete(titulo: 'Km', odometroAlvoKm: 12000),
            id: id,
          ),
          throwsA(isA<FalhaProtocoloLembrete>()),
        );

        final depois = (await lembretes.buscarPorId(id))!;
        expect(depois.odometroAlvoKm, 11000);
        expect(depois.revisaoCriterios, antes.revisaoCriterios);
      },
    );

    test(
      'conclusão, exclusão e reativação também passam por N1 e sobem a revisão',
      () async {
        final id = await lembreteKm(11000);
        final r1 = (await lembretes.buscarPorId(id))!.revisaoCriterios;
        final chamadas = nativo.iniciarTransicaoChamadas;

        await servico.excluirLembrete(id);
        await servico.desfazerExclusaoLembrete(id);

        expect(nativo.iniciarTransicaoChamadas, chamadas + 2);
        expect((await lembretes.buscarPorId(id))!.revisaoCriterios, r1 + 2);

        nativo.falharIniciarTransicao = true;
        await expectLater(
          servico.concluirLembrete(
            id,
            DadosConclusaoLembrete(
              dataConclusao: DateTime(2026, 12, 22),
              odometroConclusaoKm: 10100,
            ),
          ),
          throwsA(isA<FalhaProtocoloLembrete>()),
        );
        expect((await lembretes.buscarPorId(id))!.concluido, isFalse);
      },
    );

    test(
      'edição sem mudança de critério não consome revisão nem abre transição',
      () async {
        final id = await lembreteKm(11000);
        final r1 = (await lembretes.buscarPorId(id))!.revisaoCriterios;
        final chamadas = nativo.iniciarTransicaoChamadas;

        await servico.salvarLembrete(
          veiculoId,
          DadosLembrete(
            titulo: 'Outro título',
            odometroAlvoKm: 11000,
            antecedenciaKm: 200,
          ),
          id: id,
        );

        expect((await lembretes.buscarPorId(id))!.revisaoCriterios, r1);
        expect(nativo.iniciarTransicaoChamadas, chamadas);
      },
    );
  });

  group('A → B → A e A → B → C', () {
    test('voltar aos critérios originais não revalida a entrega da primeira A', () async {
      final id = await lembreteKm(11000);
      await leitura(10850, 0);
      await servico.reavaliarPorOdometro(veiculoId);
      expect(nativo.exibidas, hasLength(1));
      final revA1 = (await lembretes.buscarPorId(id))!.revisaoCriterios;

      await servico.salvarLembrete(
        veiculoId,
        DadosLembrete(titulo: 'Km', odometroAlvoKm: 20000, antecedenciaKm: 200),
        id: id,
      );
      await servico.salvarLembrete(
        veiculoId,
        DadosLembrete(titulo: 'Km', odometroAlvoKm: 11000, antecedenciaKm: 200),
        id: id,
      );
      final revA2 = (await lembretes.buscarPorId(id))!.revisaoCriterios;
      expect(
        revA2,
        greaterThan(revA1 + 1),
        reason: 'revisão nunca reutilizada',
      );

      await leitura(10860, 1);
      await servico.reavaliarPorOdometro(veiculoId);

      // A nova A (revisão distinta) é publicada de novo: a emissão da primeira
      // A não a suprime (nem a revalida).
      expect(nativo.exibidas, hasLength(2));
    });

    test('A → B → C preserva apenas a emissão da revisão vigente', () async {
      final id = await lembreteKm(11000);
      await leitura(10850, 0);
      await servico.reavaliarPorOdometro(veiculoId);
      await servico.salvarLembrete(
        veiculoId,
        DadosLembrete(titulo: 'Km', odometroAlvoKm: 12000, antecedenciaKm: 200),
        id: id,
      );
      await servico.salvarLembrete(
        veiculoId,
        DadosLembrete(titulo: 'Km', odometroAlvoKm: 13000, antecedenciaKm: 200),
        id: id,
      );
      final vigente = (await lembretes.buscarPorId(id))!;
      expect(vigente.notificadoProximoEm, isNull);
      expect(vigente.notificadoVencidoEm, isNull);
      await servico.reconciliarTodas();
      final revVigente = vigente.revisaoCriterios;
      for (final chave in nativo.emissoes.keys) {
        expect(
          chave.split('\u001e').last,
          '$revVigente',
          reason: 'só emissão da revisão vigente pode sobrar: $chave',
        );
      }
    });
  });

  group('marcação condicional por revisão', () {
    test(
      'revisão alterada entre a leitura e a gravação de notificado não marca',
      () async {
        final id = await lembreteKm(11000);
        final lido = (await lembretes.buscarPorId(id))!;

        await servico.salvarLembrete(
          veiculoId,
          DadosLembrete(
            titulo: 'Km',
            odometroAlvoKm: 12000,
            antecedenciaKm: 200,
          ),
          id: id,
        );

        final marcou = await lembretes.marcarNotificado(
          id,
          revisao: lido.revisaoCriterios,
          proximoEm: agora,
        );
        expect(marcou, isFalse);
        expect((await lembretes.buscarPorId(id))!.notificadoProximoEm, isNull);
      },
    );

    test('marcação em lembrete excluído ou concluído não grava', () async {
      final id = await lembreteKm(11000);
      final rev = (await lembretes.buscarPorId(id))!.revisaoCriterios;
      await servico.excluirLembrete(id);
      expect(
        await lembretes.marcarNotificado(
          id,
          revisao: rev + 1,
          vencidoEm: agora,
        ),
        isFalse,
      );
    });

    test('salvar com revisão esperada desatualizada ou lembrete excluído é conflito', () async {
      final id = await lembreteKm(11000);
      final rev = (await lembretes.buscarPorId(id))!.revisaoCriterios;
      await servico.salvarLembrete(
        veiculoId,
        DadosLembrete(titulo: 'Km', odometroAlvoKm: 12000, antecedenciaKm: 200),
        id: id,
      );
      await expectLater(
        lembretes.salvar(
          veiculoId,
          DadosLembrete(titulo: 'Km', odometroAlvoKm: 13000),
          id: id,
          revisaoEsperada: rev,
        ),
        throwsA(isA<ConflitoRevisaoLembrete>()),
      );

      await servico.excluirLembrete(id);
      final revExcluido = (await lembretes.lerVigencia(id))!
          .lembrete
          .revisaoCriterios;
      await expectLater(
        lembretes.salvar(
          veiculoId,
          DadosLembrete(titulo: 'Km', odometroAlvoKm: 14000),
          id: id,
          revisaoEsperada: revExcluido,
        ),
        throwsA(anything),
      );
    });
  });

  group('falha de confirmação durável (registrarEntrega)', () {
    test(
      'publicada-não-confirmada não marca notificado nem confirma geração',
      () async {
        final id = await lembreteKm(11000);
        await leitura(10850, 0);
        nativo.falharConfirmacaoDurable = true;
        await servico.reavaliarPorOdometro(veiculoId);

        final linha = (await lembretes.buscarPorId(id))!;
        expect(linha.notificadoProximoEm, isNull);
        expect(linha.notificadoVencidoEm, isNull);
        expect(nativo.emissoes, isEmpty);
      },
    );

    test('recuperação republica (at-least-once) e só então confirma', () async {
      final id = await lembreteKm(11000);
      await leitura(10850, 0);
      nativo.falharConfirmacaoDurable = true;
      await servico.reavaliarPorOdometro(veiculoId);
      expect((await lembretes.buscarPorId(id))!.notificadoProximoEm, isNull);

      nativo.falharConfirmacaoDurable = false;
      await novoServico().reconciliarTodas();

      expect(nativo.emissoes, isNotEmpty);
      expect((await lembretes.buscarPorId(id))!.notificadoProximoEm, isNotNull);
    });

    test('falha em resolverIntencao não perde a intenção: converge na reconciliação seguinte', () async {
      final id = await lembreteKm(11000);
      await leitura(10850, 0);
      nativo.falharConfirmacaoDurable = true;
      await servico.reavaliarPorOdometro(veiculoId);
      expect(nativo.intencoes, isNotEmpty);

      nativo.falharConfirmacaoDurable = false;
      nativo.falharResolverIntencao = true;
      await novoServico().reconciliarTodas();
      // Nunca confirma sem resolver: se republicou, foi com confirmação própria.

      nativo.falharResolverIntencao = false;
      await novoServico().reconciliarTodas();
      expect(nativo.intencoes, isEmpty);
      expect((await lembretes.buscarPorId(id))!.notificadoProximoEm, isNotNull);
    });
  });

  group('cancelamento geral com falha parcial', () {
    test(
      'logout com cancelarTodas parcial preserva as linhas do Drift',
      () async {
        await lembreteData();
        await servico.reconciliarTodas();
        final antes = await banco.select(banco.notificacoesLembretes).get();
        expect(antes, isNotEmpty);

        nativo.falharCancelarIndividual = true;
        nativo.cancelarTodasParcial = true;
        final r = await servico.encerrarSessao(proximoEscopo: null);

        expect(r, ResultadoLimpezaNotificacoes.falhaPendente);
        final depois = await banco.select(banco.notificacoesLembretes).get();
        expect(depois.length, antes.length, reason: 'referências preservadas');
      },
    );
  });

  group('transição interrompida', () {
    test(
      'recuperação reautoriza a revisão do Drift quando o D não ocorreu',
      () async {
        final id = await lembreteKm(11000);
        final revDrift = (await lembretes.buscarPorId(id))!.revisaoCriterios;

        // N1 aconteceu e o processo morreu antes do D.
        await nativo.iniciarTransicao(
          escopoConta: nativo.escopoAtivo,
          lembreteId: id,
          revisaoPendente: revDrift + 1,
        );
        expect(nativo.autorizacoes[id]!.revisao, 0);

        await novoServico().reconciliarTodas();
        expect(nativo.autorizacoes[id]!.revisao, revDrift);
      },
    );

    test(
      'recuperação autoriza a revisão nova quando o D ocorreu e o N2 não',
      () async {
        final id = await lembreteKm(11000);
        // D sem N2: revisão persistida no Drift, nativo ainda em transição.
        await nativo.iniciarTransicao(
          escopoConta: nativo.escopoAtivo,
          lembreteId: id,
          revisaoPendente: 2,
        );
        await lembretes.salvar(
          veiculoId,
          DadosLembrete(
            titulo: 'Km',
            odometroAlvoKm: 12000,
            antecedenciaKm: 200,
          ),
          id: id,
          revisaoEsperada: 1,
        );
        final rev = (await lembretes.buscarPorId(id))!.revisaoCriterios;

        await novoServico().reconciliarTodas();
        expect(nativo.autorizacoes[id]!.revisao, rev);
      },
    );

    test(
      'lembrete excluído tem a autorização revogada na recuperação',
      () async {
        final id = await lembreteKm(11000);
        await lembretes.excluir(id);
        await novoServico().reconciliarTodas();
        expect(nativo.autorizacoes.containsKey(id), isFalse);
      },
    );

    test(
      'alarme durante a transição fica retido e é rearmado na recuperação',
      () async {
        final id = await lembreteData();
        final agendado = nativo.agendadas.entries
            .firstWhere((e) => e.value.lembreteId == id)
            .key;
        final rev = (await lembretes.buscarPorId(id))!.revisaoCriterios;
        await nativo.iniciarTransicao(
          escopoConta: nativo.escopoAtivo,
          lembreteId: id,
          revisaoPendente: rev + 1,
        );

        nativo.simularDisparoAlarme(agendado, instante: agora);
        expect(nativo.agendadas[agendado]!.retido, isTrue);
        expect(nativo.exibidas, isEmpty);

        // Reboot durante a transição: nada é armado nem descartado.
        nativo.simularBoot();
        expect(nativo.agendadas.containsKey(agendado), isTrue);

        await novoServico().reconciliarTodas();
        expect(nativo.autorizacoes[id]!.revisao, rev);
      },
    );
  });

  group('backup formato 4 e restauração', () {
    test('revisão fica fora do formato 4', () async {
      await lembreteKm(11000);
      final exp = await BackupLocal(veiculos).exportar();
      expect(utf8.decode(exp.bytes), isNot(contains('revisao')));
      expect(jsonDecode(utf8.decode(exp.bytes))['versao'], 5);
    });

    test('lembrete restaurado em banco vazio nasce com revisão 1', () async {
      await lembreteKm(11000);
      final exp = await BackupLocal(veiculos).exportar();
      final bancoD = BancoLocal.comExecutor(NativeDatabase.memory());
      addTearDown(bancoD.close);
      final backupD = BackupLocal(VeiculoRepositorioLocal(bancoD));
      final resumo = await backupD.restaurar(backupD.ler(exp.bytes));
      expect(resumo.bloqueada, isFalse);
      final todos = await bancoD.select(bancoD.lembretes).get();
      expect(todos, isNotEmpty);
      expect(todos.every((l) => l.revisaoCriterios == 1), isTrue);
    });

    test(
      'restaurar sobre lembrete local já existente não incrementa a revisão',
      () async {
        final id = await lembreteKm(11000);
        final exp = await BackupLocal(veiculos).exportar();
        // Edição local posterior ao backup (revisão local sobe para 2).
        await servico.salvarLembrete(
          veiculoId,
          DadosLembrete(
            titulo: 'Km',
            odometroAlvoKm: 12000,
            antecedenciaKm: 200,
          ),
          id: id,
        );
        final antes = (await lembretes.buscarPorId(id))!;

        final backup = BackupLocal(veiculos);
        await backup.restaurar(backup.ler(exp.bytes));

        final depois = (await lembretes.buscarPorId(id))!;
        expect(
          depois.odometroAlvoKm,
          12000,
          reason: 'local preservado (não destrutivo)',
        );
        expect(depois.revisaoCriterios, antes.revisaoCriterios);
      },
    );

    test('substituir com critérios diferentes incrementa a revisão (nunca reutiliza)', () async {
      final id = await lembreteKm(11000);
      final exp = await BackupLocal(veiculos).exportar();
      await servico.salvarLembrete(
        veiculoId,
        DadosLembrete(titulo: 'Km', odometroAlvoKm: 12000, antecedenciaKm: 200),
        id: id,
      );
      final antes = (await lembretes.buscarPorId(id))!;

      final backup = BackupLocal(veiculos);
      await backup.restaurar(backup.ler(exp.bytes), substituir: true);

      final depois = (await lembretes.buscarPorId(id))!;
      expect(depois.odometroAlvoKm, 11000);
      expect(depois.revisaoCriterios, antes.revisaoCriterios + 1);
    });
  });

  group('migração de schema intermediário 7 (somente desenvolvimento)', () {
    late Directory dir;

    setUp(() => dir = Directory.systemTemp.createTempSync('mig7_'));
    tearDown(() => dir.deleteSync(recursive: true));

    Future<File> criarV7SemRevisao() async {
      final arquivo = File('${dir.path}/v7.sqlite');
      final b = BancoLocal.comExecutor(NativeDatabase(arquivo));
      await b.customSelect('SELECT 1').get();
      // Base gravada no schema 7 (anterior ao financeiro).
      await removerEstruturaSchema8(b);
      await b.customStatement('PRAGMA user_version = 7');
      await b.customStatement(
        'ALTER TABLE lembretes DROP COLUMN revisao_criterios',
      );
      await b.customStatement(
        'ALTER TABLE notificacoes_lembretes DROP COLUMN revisao_criterios',
      );
      await b.close();
      return arquivo;
    }

    Future<List<String>> colunas(BancoLocal b, String tabela) async => [
      for (final r in await b.customSelect('PRAGMA table_info($tabela)').get())
        r.data['name'] as String,
    ];

    test(
      'com reparo habilitado adiciona as colunas e preserva dados, idempotente',
      () async {
        final arquivo = await criarV7SemRevisao();
        for (var i = 0; i < 2; i++) {
          final b = BancoLocal.comExecutor(
            NativeDatabase(arquivo),
            repararSchemaIntermediario7: true,
          );
          await b.customSelect('SELECT 1').get();
          expect(await colunas(b, 'lembretes'), contains('revisao_criterios'));
          expect(
            await colunas(b, 'notificacoes_lembretes'),
            contains('revisao_criterios'),
          );
          await b.close();
        }
      },
    );

    test(
      'sem reparo habilitado (produção) falha fechado sem alterar o schema',
      () async {
        final arquivo = await criarV7SemRevisao();
        final b = BancoLocal.comExecutor(NativeDatabase(arquivo));
        await expectLater(b.customSelect('SELECT 1').get(), throwsA(anything));
        await b.close();
        final c = BancoLocal.comExecutor(
          NativeDatabase(arquivo),
          repararSchemaIntermediario7: false,
        );
        await expectLater(c.customSelect('SELECT 1').get(), throwsA(anything));
        await c.close();
      },
    );
  });
}
