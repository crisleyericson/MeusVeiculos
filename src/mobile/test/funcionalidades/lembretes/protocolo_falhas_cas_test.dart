import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/lembretes/dados/lembretes_locais.dart';
import 'package:meus_veiculos/funcionalidades/lembretes/dados/notificacoes_lembretes.dart';
import 'package:meus_veiculos/funcionalidades/lembretes/dominio/lembretes.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/registros_locais.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo_repositorio.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart';

import 'agendador_nativo_fake.dart';

class _FusoFixo implements ProvedorFusoHorario {
  @override
  Future<String?> obterFusoIana() async => 'America/Sao_Paulo';

  @override
  void aoMudarFusoOuRelogio(void Function()? callback) {}
}

/// Banco cuja resolução do escopo opaco de notificações pode falhar.
class _BancoEscopoFalho extends BancoLocal {
  _BancoEscopoFalho(super.executor) : super.comExecutor();

  bool falharEscopo = false;

  @override
  Future<String> obterOuCriarEscopoOpacoNotificacoes(String escopoConta) {
    if (falharEscopo) throw StateError('escopo indisponível');
    return super.obterOuCriarEscopoOpacoNotificacoes(escopoConta);
  }
}

/// Achados da 5ª auditoria: o protocolo N1 → D → N2 não tem desvio (coordenador
/// nulo aborta sem tocar no Drift) e toda alteração de vigência é
/// compare-and-set com a revisão esperada propagada ao UPDATE.
void main() {
  late _BancoEscopoFalho banco;
  late VeiculoRepositorioLocal veiculos;
  late RegistrosLocais registros;
  late LembretesLocais lembretes;
  late AgendadorNativoFake nativo;
  late ServicoNotificacoesLembretes servico;
  late String veiculoId;
  late DateTime agora;

  setUp(() async {
    agora = DateTime(2026, 12, 22, 12);
    banco = _BancoEscopoFalho(NativeDatabase.memory());
    veiculos = VeiculoRepositorioLocal(banco);
    registros = RegistrosLocais(veiculos, agora: () => agora);
    lembretes = LembretesLocais(registros);
    nativo = AgendadorNativoFake();
    servico = ServicoNotificacoesLembretes(
      lembretes,
      nativo,
      agora: () => agora,
      fusoHorario: _FusoFixo(),
      coordenador: CoordenadorSessaoNotificacoes(),
    );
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

  DadosLembrete dadosKm(int alvo, {String titulo = 'Km', int? recKm}) =>
      DadosLembrete(
        titulo: titulo,
        odometroAlvoKm: alvo,
        antecedenciaKm: 200,
        recorrenciaKm: recKm,
      );

  Future<String> criar({int alvo = 11000, int? recKm}) =>
      servico.salvarLembrete(veiculoId, dadosKm(alvo, recKm: recKm));

  DadosConclusaoLembrete conclusao() => DadosConclusaoLembrete(
    dataConclusao: DateTime(2026, 12, 22),
    odometroConclusaoKm: 10100,
  );

  Future<Lembrete> ler(String id) async =>
      (await lembretes.lerVigencia(id))!.lembrete;

  /// Concorrente: altera a vigência diretamente no Drift (revisão +1).
  Future<void> concorrente(
    String id, {
    bool excluir = false,
    bool concluir = false,
  }) async {
    final l = await ler(id);
    await (banco.update(banco.lembretes)..where((t) => t.id.equals(id))).write(
      LembretesCompanion(
        revisaoCriterios: Value(l.revisaoCriterios + 1),
        odometroAlvoKm: Value(l.odometroAlvoKm! + 500),
        excluidoEm: excluir ? Value(agora) : const Value.absent(),
        concluidoEm: concluir ? Value(agora) : const Value.absent(),
      ),
    );
  }

  Future<Map<String, Object?>> instantaneo(String id) async {
    final v = (await lembretes.lerVigencia(id))!;
    final l = v.lembrete;
    return {
      'revisao': l.revisaoCriterios,
      'alvo': l.odometroAlvoKm,
      'titulo': l.titulo,
      'concluido': l.concluido,
      'excluido': v.excluido,
      'np': l.notificadoProximoEm,
      'nv': l.notificadoVencidoEm,
    };
  }

  void expectNadaPublicado() {
    expect(nativo.exibidas, isEmpty);
    expect(nativo.agendadas, isEmpty);
    expect(nativo.intencoes, isEmpty);
  }

  /// Cada operação de vigência, para os cenários de falha de sessão.
  final operacoes =
      <String, Future<Object?> Function(String id, {bool excluido})>{
        'editar critérios': (id, {excluido = false}) =>
            servico.salvarLembrete(veiculoId, dadosKm(12000), id: id),
        'concluir': (id, {excluido = false}) =>
            servico.concluirLembrete(id, conclusao()),
        'excluir': (id, {excluido = false}) => servico.excluirLembrete(id),
        'desfazer exclusão': (id, {excluido = false}) =>
            servico.desfazerExclusaoLembrete(id),
      };

  group('coordenador nulo nunca executa no Drift (sem fallback)', () {
    for (final entrada in operacoes.entries) {
      final nome = entrada.key;

      Future<String> preparar() async {
        final id = await criar(recKm: 5000);
        if (nome == 'desfazer exclusão') await servico.excluirLembrete(id);
        return id;
      }

      test(
        '$nome: falha na resolução do escopo aborta e preserva tudo',
        () async {
          final id = await preparar();
          final antes = await instantaneo(id);
          final chamadas = nativo.iniciarTransicaoChamadas;

          banco.falharEscopo = true;
          await expectLater(
            entrada.value(id),
            throwsA(
              isA<FalhaProtocoloLembrete>().having(
                (e) => e.motivo,
                'motivo',
                MotivoFalhaProtocolo.sessaoIndisponivel,
              ),
            ),
          );

          expect(await instantaneo(id), antes);
          expect(nativo.iniciarTransicaoChamadas, chamadas);
          expectNadaPublicado();
          expect(await lembretes.listarConcluidos(veiculoId), isEmpty);
        },
      );

      test(
        '$nome: falha na ativação da sessão nativa aborta e preserva tudo',
        () async {
          final id = await preparar();
          final antes = await instantaneo(id);

          nativo.falhar = true;
          await expectLater(
            entrada.value(id),
            throwsA(isA<FalhaProtocoloLembrete>()),
          );

          expect(await instantaneo(id), antes);
          expectNadaPublicado();
        },
      );

      test('$nome: geração nativa inválida aborta e preserva tudo', () async {
        final id = await preparar();
        final antes = await instantaneo(id);

        nativo.ativarSessaoInvalida = true;
        await expectLater(
          entrada.value(id),
          throwsA(isA<FalhaProtocoloLembrete>()),
        );

        expect(await instantaneo(id), antes);
        expectNadaPublicado();
      });

      test(
        '$nome: sessão invalidada durante N1 não aplica nem reautoriza',
        () async {
          final id = await preparar();
          final antes = await instantaneo(id);
          final autorizar = nativo.autorizarRevisaoChamadas;

          Future<ResultadoLimpezaNotificacoes>? logout;
          nativo.aoIniciarTransicao = () async {
            // Logout concorrente: invalida a geração de forma síncrona.
            logout = servico.coordenador.encerrarEscopo(
              banco,
              nativo,
              servico.escopoConta,
            );
          };
          await expectLater(
            entrada.value(id),
            throwsA(
              isA<FalhaProtocoloLembrete>().having(
                (e) => e.motivo,
                'motivo',
                MotivoFalhaProtocolo.sessaoIndisponivel,
              ),
            ),
          );
          await logout;

          // Nenhuma operação grava no Drift depois da invalidação.
          expect(await instantaneo(id), antes);
          expect(nativo.autorizarRevisaoChamadas, autorizar);
          expect(nativo.exibidas, isEmpty);
        },
      );
    }

    test(
      'troca de conta antes da operação também aborta (coordenador nulo)',
      () async {
        final id = await criar();
        final antes = await instantaneo(id);
        await servico.coordenador.encerrarEscopo(
          banco,
          nativo,
          servico.escopoConta,
          proximoEscopo: 'outra-conta',
        );

        await expectLater(
          servico.excluirLembrete(id),
          throwsA(isA<FalhaProtocoloLembrete>()),
        );
        expect(await instantaneo(id), antes);
      },
    );

    test('plataforma sem camada nativa (no-op) continua operando', () async {
      // Agendador de plataforma não suportada ativa a sessão como no-op e não
      // cai no caminho de falha de autorização.
      final id = await criar();
      final agendador = AgendadorNotificacoesAndroid();
      final svc = ServicoNotificacoesLembretes(
        lembretes,
        agendador,
        agora: () => agora,
        fusoHorario: _FusoFixo(),
      );
      await svc.excluirLembrete(id);
      expect((await lembretes.lerVigencia(id))!.excluido, isTrue);
    });
  });

  group('compare-and-set com revisão divergente', () {
    test(
      'conclusão: não conclui, não cria sucessor, preserva concorrente',
      () async {
        final id = await criar(recKm: 5000);
        nativo.aoIniciarTransicao = () => concorrente(id);

        await expectLater(
          servico.concluirLembrete(id, conclusao()),
          throwsA(isA<ConflitoRevisaoLembrete>()),
        );

        final l = await ler(id);
        expect(l.concluido, isFalse);
        expect(
          l.odometroAlvoKm,
          11500,
          reason: 'alteração concorrente preservada',
        );
        expect(await lembretes.listarAtivos(veiculoId), hasLength(1));
        expect(await lembretes.listarConcluidos(veiculoId), isEmpty);
        // Autorização nativa devolvida à revisão REAL do Drift.
        expect(nativo.autorizacoes[id], (
          revisao: l.revisaoCriterios,
          pendente: 0,
        ));
      },
    );

    test('exclusão: não exclui e preserva a alteração concorrente', () async {
      final id = await criar();
      nativo.aoIniciarTransicao = () => concorrente(id);

      await expectLater(
        servico.excluirLembrete(id),
        throwsA(isA<ConflitoRevisaoLembrete>()),
      );

      final v = (await lembretes.lerVigencia(id))!;
      expect(v.excluido, isFalse);
      expect(v.lembrete.odometroAlvoKm, 11500);
      expect(nativo.autorizacoes[id], (
        revisao: v.lembrete.revisaoCriterios,
        pendente: 0,
      ));
    });

    test(
      'desfazer exclusão: segue excluído, sem reativar nem reautorizar',
      () async {
        final id = await criar();
        await servico.excluirLembrete(id);
        nativo.aoIniciarTransicao = () => concorrente(id, excluir: false);

        await expectLater(
          servico.desfazerExclusaoLembrete(id),
          throwsA(isA<ConflitoRevisaoLembrete>()),
        );

        final v = (await lembretes.lerVigencia(id))!;
        expect(v.excluido, isTrue);
        expect(v.lembrete.odometroAlvoKm, 11500);
        // Excluído: a autorização é revogada (nunca a revisão obsoleta).
        expect(nativo.autorizacoes.containsKey(id), isFalse);
        expectNadaPublicado();
      },
    );

    test(
      'edição de critérios com revisão divergente não sobrescreve',
      () async {
        final id = await criar();
        nativo.aoIniciarTransicao = () => concorrente(id);

        await expectLater(
          servico.salvarLembrete(veiculoId, dadosKm(12000), id: id),
          throwsA(isA<ConflitoRevisaoLembrete>()),
        );

        expect((await ler(id)).odometroAlvoKm, 11500);
      },
    );

    test(
      'conclusão concorrente (já concluído) não gera sucessor duplicado',
      () async {
        final id = await criar(recKm: 5000);
        nativo.aoIniciarTransicao = () => concorrente(id, concluir: true);

        await expectLater(
          servico.concluirLembrete(id, conclusao()),
          throwsA(isA<ConflitoRevisaoLembrete>()),
        );

        expect(await lembretes.listarAtivos(veiculoId), isEmpty);
        final todos = await banco.select(banco.lembretes).get();
        expect(todos, hasLength(1), reason: 'nenhum sucessor criado');
      },
    );

    test(
      'N1 ok + CAS falha + N2 falha: fail-closed e sem publicação',
      () async {
        final id = await criar();
        nativo.aoIniciarTransicao = () async {
          await concorrente(id);
          nativo.falharAutorizar = true;
        };

        await expectLater(
          servico.excluirLembrete(id),
          throwsA(isA<ConflitoRevisaoLembrete>()),
        );

        // Autorização segue fechada (transição pendente): nada é publicado, nem
        // por odômetro.
        expect(nativo.autorizacoes[id]!.pendente, isNot(0));
        agora = agora.add(const Duration(minutes: 1));
        await registros.registrarLeitura(
          veiculoId,
          km: 11450,
          dataHora: DateTime(2026, 12, 22, 12, 1),
        );
        await servico.reavaliarPorOdometro(veiculoId);
        expect(nativo.exibidas, isEmpty);

        // Recuperação: o Drift é a verdade; reautoriza a revisão REAL.
        nativo.falharAutorizar = false;
        nativo.aoIniciarTransicao = null;
        await servico.reconciliarTodas();
        final l = await ler(id);
        expect(nativo.autorizacoes[id], (
          revisao: l.revisaoCriterios,
          pendente: 0,
        ));
        expect(l.revisaoCriterios, greaterThan(1));
      },
    );

    test(
      'conclusão com sucesso continua funcionando (revisão propagada)',
      () async {
        final id = await criar(recKm: 5000);
        final r = (await ler(id)).revisaoCriterios;
        final res = await servico.concluirLembrete(id, conclusao());
        expect(res.concluido.revisaoCriterios, r + 1);
        expect(res.proximo, isNotNull);
      },
    );
  });

  group('CAS na camada de dados (revisão esperada e estado)', () {
    late String id;
    late int rev;

    setUp(() async {
      id = await lembretes.salvar(veiculoId, dadosKm(11000, recKm: 5000));
      rev = (await ler(id)).revisaoCriterios;
    });

    test('concluir com revisão antiga lança e não altera', () async {
      await expectLater(
        lembretes.concluir(id, conclusao(), revisaoEsperada: rev + 1),
        throwsA(isA<ConflitoRevisaoLembrete>()),
      );
      expect((await ler(id)).concluido, isFalse);
      expect(await banco.select(banco.lembretes).get(), hasLength(1));
    });

    test('excluir com revisão antiga lança e não altera', () async {
      await expectLater(
        lembretes.excluir(id, revisaoEsperada: rev - 1),
        throwsA(isA<ConflitoRevisaoLembrete>()),
      );
      expect((await lembretes.lerVigencia(id))!.excluido, isFalse);
    });

    test('desfazer com revisão antiga lança e não altera', () async {
      await lembretes.excluir(id);
      final r = (await ler(id)).revisaoCriterios;
      await expectLater(
        lembretes.desfazerExclusao(id, revisaoEsperada: r - 1),
        throwsA(isA<ConflitoRevisaoLembrete>()),
      );
      expect((await lembretes.lerVigencia(id))!.excluido, isTrue);
    });

    // Escrita concorrente ENTRE a leitura e o UPDATE (dentro da transação): só a
    // condição de revisão/estado do próprio UPDATE a detecta.
    Future<void> bump() async {
      final l = await ler(id);
      await (banco.update(
        banco.lembretes,
      )..where((t) => t.id.equals(id))).write(
        LembretesCompanion(
          revisaoCriterios: Value(l.revisaoCriterios + 1),
          odometroAlvoKm: const Value(19999),
        ),
      );
    }

    test(
      'UPDATE de concluir recusa escrita concorrente após a leitura',
      () async {
        await expectLater(
          lembretes.concluir(
            id,
            conclusao(),
            revisaoEsperada: rev,
            entreLeituraEGravacao: bump,
          ),
          throwsA(isA<ConflitoRevisaoLembrete>()),
        );
        final l = await ler(id);
        expect(l.concluido, isFalse);
        expect(l.odometroAlvoKm, 11000);
        expect(await banco.select(banco.lembretes).get(), hasLength(1));
      },
    );

    test(
      'UPDATE de excluir recusa escrita concorrente após a leitura',
      () async {
        await expectLater(
          lembretes.excluir(
            id,
            revisaoEsperada: rev,
            entreLeituraEGravacao: bump,
          ),
          throwsA(isA<ConflitoRevisaoLembrete>()),
        );
        expect((await lembretes.lerVigencia(id))!.excluido, isFalse);
        expect((await ler(id)).odometroAlvoKm, 11000, reason: 'revertida');
      },
    );

    test(
      'UPDATE de desfazer recusa escrita concorrente após a leitura',
      () async {
        await lembretes.excluir(id);
        rev = (await ler(id)).revisaoCriterios;
        await expectLater(
          lembretes.desfazerExclusao(
            id,
            revisaoEsperada: rev,
            entreLeituraEGravacao: bump,
          ),
          throwsA(isA<ConflitoRevisaoLembrete>()),
        );
        expect((await lembretes.lerVigencia(id))!.excluido, isTrue);
        expect((await ler(id)).odometroAlvoKm, 11000, reason: 'revertida');
      },
    );

    test(
      'UPDATE de salvar recusa escrita concorrente após a leitura',
      () async {
        await expectLater(
          lembretes.salvar(
            veiculoId,
            dadosKm(12000),
            id: id,
            revisaoEsperada: rev,
            entreLeituraEGravacao: bump,
          ),
          throwsA(isA<ConflitoRevisaoLembrete>()),
        );
        expect((await ler(id)).odometroAlvoKm, 11000, reason: 'revertida');
      },
    );

    test('revisão correta aplica e incrementa exatamente uma vez', () async {
      await lembretes.excluir(id, revisaoEsperada: rev);
      expect((await ler(id)).revisaoCriterios, rev + 1);
      await lembretes.desfazerExclusao(id, revisaoEsperada: rev + 1);
      expect((await ler(id)).revisaoCriterios, rev + 2);
      await lembretes.concluir(id, conclusao(), revisaoEsperada: rev + 2);
      expect((await ler(id)).revisaoCriterios, rev + 3);
    });
  });

  group('auditoria estática dos caminhos de escrita', () {
    // Toda gravação de vigência em produção passa pelo protocolo: nenhum arquivo
    // fora do serviço/ camada de dados chama as mutações de vigência.
    test('mutações de vigência só são chamadas pelo serviço do protocolo', () {
      final padrao = RegExp(
        r'(LembretesLocais\([^)]*\)|_lembretes|_locais|locais)\s*\.\s*(concluir|excluir|desfazerExclusao|salvar)\(',
      );
      final offenders = <String>[];
      for (final f in Directory('lib').listSync(recursive: true)) {
        if (f is! File || !f.path.endsWith('.dart')) continue;
        final caminho = f.path.replaceAll('\\', '/');
        if (caminho.endsWith('/lembretes_locais.dart')) continue;
        final texto = f.readAsStringSync();
        if (!texto.contains('lembretes_locais.dart')) continue;
        for (final m in padrao.allMatches(texto)) {
          offenders.add('$caminho: ${m.group(0)}');
        }
      }
      // Único chamador permitido: o serviço central.
      expect(
        offenders.where(
          (o) => !o.contains('dados/notificacoes_lembretes.dart'),
        ),
        isEmpty,
      );
    });

    test(
      'o serviço propaga a revisão esperada em toda mutação de vigência',
      () {
        final texto = File(
          'lib/funcionalidades/lembretes/dados/notificacoes_lembretes.dart',
        ).readAsStringSync();
        for (final op in ['concluir', 'excluir', 'desfazerExclusao']) {
          final m = RegExp('_lembretes\\s*\\.$op\\([^;]*\\)').allMatches(texto);
          expect(m, isNotEmpty, reason: op);
          for (final c in m) {
            expect(
              c.group(0),
              contains('revisaoEsperada: revisaoEsperada'),
              reason: op,
            );
          }
        }
        expect(
          texto,
          isNot(contains('return drift(')),
          reason: 'fallback direto ao Drift não pode existir',
        );
      },
    );
  });
}
