import 'dart:async';
import 'dart:typed_data';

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

class _Fuso implements ProvedorFusoHorario {
  @override
  Future<String?> obterFusoIana() async => 'America/Sao_Paulo';

  @override
  void aoMudarFusoOuRelogio(void Function()? callback) {}
}

/// Protocolo de bloqueio persistente de restauração (Rodada 10): receiver,
/// recuperação, logout/novo login, contador e preparação x publicação.
void main() {
  late BancoLocal banco;
  late VeiculoRepositorioLocal veiculos;
  late RegistrosLocais registros;
  late LembretesLocais lembretes;
  late AgendadorNativoFake agendador;
  late ServicoNotificacoesLembretes servico;
  late String veiculoId;
  late DateTime agora;
  late BackupLocal backup;

  ServicoNotificacoesLembretes novoProcesso() => ServicoNotificacoesLembretes(
    lembretes,
    agendador,
    agora: () => agora,
    fusoHorario: _Fuso(),
    coordenador: CoordenadorSessaoNotificacoes(),
  );

  setUp(() async {
    agora = DateTime(2026, 12, 22, 12);
    banco = BancoLocal.comExecutor(NativeDatabase.memory());
    veiculos = VeiculoRepositorioLocal(banco);
    registros = RegistrosLocais(veiculos, agora: () => agora);
    lembretes = LembretesLocais(registros);
    agendador = AgendadorNativoFake();
    servico = novoProcesso();
    backup = BackupLocal(veiculos, protocolo: servico);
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

  Future<String> escopoNativo() =>
      banco.obterOuCriarEscopoOpacoNotificacoes(servico.escopoConta);
  Future<EstadoNotificacoesEscopoLinha> estado() =>
      banco.lerEstadoNotificacoesEscopo(servico.escopoConta);

  /// Lembrete por data com antecedência (2 alarmes) já agendado + backup.
  Future<({String dataId, Set<int> idsAntigos, Uint8List bytes})> cenario({
    bool comKmVencido = false,
  }) async {
    final dataId = await lembretes.salvar(
      veiculoId,
      DadosLembrete(
        titulo: 'Revisão',
        dataAlvo: DateTime(2027, 5, 1),
        antecedenciaDias: 7,
      ),
    );
    await servico.reconciliarTodas();
    final ids = agendador.agendadas.keys.toSet();
    expect(ids, hasLength(2));
    if (comKmVencido) {
      // Vencidos no momento da restauração: por data (ontem) e por odômetro.
      await lembretes.salvar(
        veiculoId,
        DadosLembrete(titulo: 'Data vencida', dataAlvo: DateTime(2026, 12, 20)),
      );
      await lembretes.salvar(
        veiculoId,
        DadosLembrete(titulo: 'Km', odometroAlvoKm: 10500),
      );
      await registros.registrarLeitura(
        veiculoId,
        km: 10600,
        dataHora: DateTime(2026, 12, 22, 11),
      );
    }
    final exp = await backup.exportar();
    return (dataId: dataId, idsAntigos: ids, bytes: exp.bytes);
  }

  Future<void> restaurar(Uint8List bytes, {bool substituir = true}) async {
    await backup.restaurar(backup.ler(bytes), substituir: substituir);
  }

  group('caminho completo e receiver', () {
    test('alarme antigo entre o commit do Drift e R2 não publica e é retido; '
        'preparação não publica nem avança a geração; publicação só após a liberação', () async {
      final c = await cenario(comKmVencido: true);
      final antigo = c.idsAntigos.first;
      final observado = <String>[];
      agendador.aoOperacaoRestauracao = (op) async {
        final e = await estado();
        observado.add(
          '$op:${e.geracaoRestauracao}/${e.geracaoReconciliada}:'
          '${agendador.exibidas.length}',
        );
        if (op == 'confirmar') {
          // Drift JÁ confirmado; autorização nativa anterior ainda não revogada.
          expect(e.geracaoRestauracao, e.geracaoReconciliada + 1);
          expect(
            agendador.simularDisparoAlarme(antigo, instante: agora),
            isFalse,
          );
          expect(agendador.agendadas[antigo]!.retido, isTrue);
        }
        if (op == 'liberar') {
          // Fim da preparação: nada publicado, nada reconciliado.
          expect(agendador.exibidas, isEmpty);
          expect(e.geracaoReconciliada < e.geracaoRestauracao, isTrue);
        }
        if (op == 'finalizar') {
          expect(e.geracaoReconciliada, e.geracaoRestauracao);
        }
      };
      await restaurar(c.bytes);

      expect(agendador.operacoesRestauracao, [
        'iniciar',
        'confirmar',
        'liberar',
        'finalizar',
      ]);
      expect(agendador.restauracoes, isEmpty);
      expect(await servico.possuiReconstrucaoPendente(), isFalse);
      // Só o lembrete por odômetro vencido foi publicado, uma única vez, e a
      // publicação ocorreu depois da liberação.
      expect(agendador.exibidas, hasLength(1));
      expect(agendador.exibidas.single.criterio, CriterioNotificacao.odometro);
      expect(observado.first.startsWith('iniciar'), isTrue);
      // Nenhuma identidade antiga reutilizada.
      expect(
        agendador.agendadas.keys.toSet().intersection(c.idsAntigos),
        isEmpty,
      );
      expect(agendador.agendadas, hasLength(2));
    });

    test(
      'alarme durante o bloqueio (PREPARADA) é retido e nunca publica',
      () async {
        final c = await cenario();
        final antigo = c.idsAntigos.first;
        await expectLater(
          servico.executarRestauracao<int>((g) async {
            expect(
              agendador.simularDisparoAlarme(antigo, instante: agora),
              isFalse,
            );
            throw StateError('falha na transação');
          }),
          throwsStateError,
        );
        expect(agendador.exibidas, isEmpty);
      },
    );

    test('restauração cancelada/falha do Drift: bloqueio removido e o alarme '
        'legítimo retido é rearmado e publicado (sem supressão)', () async {
      final c = await cenario();
      final antigo = c.idsAntigos.first;
      await expectLater(
        servico.executarRestauracao<int>((g) async {
          agendador.simularDisparoAlarme(antigo, instante: agora);
          throw StateError('falha na transação');
        }),
        throwsStateError,
      );
      expect(agendador.restauracoes, isEmpty);
      expect(agendador.rearmadosPosRestauracao, contains(antigo));
      expect(agendador.agendadas[antigo]!.retido, isFalse);
      // O alarme rearmado dispara e é publicado normalmente.
      expect(agendador.simularDisparoAlarme(antigo, instante: agora), isTrue);
      expect(agendador.exibidas, hasLength(1));
      expect((await estado()).geracaoRestauracao, 0);
    });

    test(
      'falha de persistência do bloqueio aborta ANTES de alterar o Drift',
      () async {
        final c = await cenario();
        await lembretes.salvar(
          veiculoId,
          DadosLembrete(titulo: 'Local novo', dataAlvo: DateTime(2027, 8, 1)),
        );
        final antes = (await lembretes.listarTodosAtivos()).length;
        agendador.falharIniciarRestauracao = true;
        await expectLater(
          restaurar(c.bytes),
          throwsA(
            isA<FalhaProtocoloRestauracao>().having(
              (e) => e.motivo,
              'motivo',
              MotivoFalhaRestauracao.bloqueioNaoPersistido,
            ),
          ),
        );
        expect((await estado()).geracaoRestauracao, 0);
        expect((await lembretes.listarTodosAtivos()).length, antes);
        expect(
          agendador.restauracoes,
          isEmpty,
          reason: 'bloqueio em memória removido',
        );
      },
    );

    test('registros locais preservados pela política não destrutiva permanecem intactos', () async {
      final c = await cenario();
      final localId = await lembretes.salvar(
        veiculoId,
        DadosLembrete(titulo: 'Só local', dataAlvo: DateTime(2027, 9, 9)),
      );
      final antes = (await lembretes.buscarPorId(localId))!;
      await restaurar(c.bytes, substituir: false);
      final depois = (await lembretes.buscarPorId(localId))!;
      expect(depois.titulo, antes.titulo);
      expect(depois.revisaoCriterios, antes.revisaoCriterios);
      expect(agendador.restauracoes, isEmpty);
      expect(await servico.possuiReconstrucaoPendente(), isFalse);
    });

    group('F1: revisão monotônica na restauração (revisão > 1)', () {
      /// Edita duas vezes (revisão 3) e exporta com a vigência atual.
      Future<({String id, Uint8List bytes})> emRevisao3() async {
        final c = await cenario();
        for (final dia in [2, 3]) {
          await servico.salvarLembrete(
            veiculoId,
            DadosLembrete(
              titulo: 'Revisão',
              dataAlvo: DateTime(2027, 5, dia),
              antecedenciaDias: 7,
            ),
            id: c.dataId,
          );
        }
        expect((await lembretes.buscarPorId(c.dataId))!.revisaoCriterios, 3);
        final exp = await backup.exportar();
        return (id: c.dataId, bytes: exp.bytes);
      }

      for (final substituir in [true, false]) {
        test('vigência inalterada preserva a revisão (substituir=$substituir) '
            'e a autorização nativa', () async {
          final c = await emRevisao3();
          await restaurar(c.bytes, substituir: substituir);
          expect((await lembretes.buscarPorId(c.id))!.revisaoCriterios, 3);
          expect(agendador.autorizacoes[c.id]?.revisao, 3);
          expect(agendador.autorizacoes[c.id]?.pendente, 0);
          expect(agendador.agendadas, hasLength(2));
          expect(agendador.restauracoes, isEmpty);
        });
      }

      test('substituir com vigência alterada gera revisão nova (4), '
          'sem reutilizar anteriores', () async {
        final c = await emRevisao3();
        await servico.salvarLembrete(
          veiculoId,
          DadosLembrete(
            titulo: 'Revisão',
            dataAlvo: DateTime(2027, 6, 1),
            antecedenciaDias: 7,
          ),
          id: c.id,
        );
        expect((await lembretes.buscarPorId(c.id))!.revisaoCriterios, 4);
        await restaurar(c.bytes, substituir: true);
        final l = (await lembretes.buscarPorId(c.id))!;
        expect(l.dataAlvo, DateTime(2027, 5, 3));
        expect(l.revisaoCriterios, 5);
        expect(agendador.autorizacoes[c.id]?.revisao, 5);
        expect(agendador.autorizacoes[c.id]?.pendente, 0);
        expect(agendador.agendadas, hasLength(2));
      });

      test('sem substituir, vigência local alterada permanece com sua '
          'revisão', () async {
        final c = await emRevisao3();
        await servico.salvarLembrete(
          veiculoId,
          DadosLembrete(
            titulo: 'Revisão',
            dataAlvo: DateTime(2027, 6, 1),
            antecedenciaDias: 7,
          ),
          id: c.id,
        );
        await restaurar(c.bytes, substituir: false);
        final l = (await lembretes.buscarPorId(c.id))!;
        expect(l.dataAlvo, DateTime(2027, 6, 1));
        expect(l.revisaoCriterios, 4);
        expect(agendador.autorizacoes[c.id]?.revisao, 4);
      });
    });
  });

  test(
    'lembretes de data e odômetro já vencidos: a preparação não marca entrega; '
    'a publicação é confirmada uma única vez e só depois avança a geração',
    () async {
      final c = await cenario(comKmVencido: true);
      var verificado = false;
      agendador.aoOperacaoRestauracao = (op) async {
        if (op == 'liberar') {
          final todos = await lembretes.listarTodosAtivos();
          expect(todos, hasLength(3));
          for (final l in todos) {
            expect(
              l.notificadoVencidoEm,
              isNull,
              reason: 'preparar != entregar',
            );
            expect(l.notificadoProximoEm, isNull);
          }
          verificado = true;
        }
      };
      await restaurar(c.bytes);
      expect(verificado, isTrue);
      final todos = await lembretes.listarTodosAtivos();
      expect(
        todos.where((l) => l.notificadoVencidoEm != null).map((l) => l.titulo),
        ['Km'],
      );
      expect(agendador.exibidas, hasLength(1));
      expect(agendador.entregues, hasLength(1));
      expect(await servico.possuiReconstrucaoPendente(), isFalse);
      await servico.reconciliarTodas();
      expect(agendador.exibidas, hasLength(1), reason: 'idempotente');
    },
  );

  group('morte do processo, reboot e recuperação', () {
    test('morte ANTES do commit: PREPARADA com Drift == g é cancelada e alarmes recuperados', () async {
      final c = await cenario();
      final nat = await escopoNativo();
      final ger = agendador.geracaoSessao;
      final g = (await estado()).geracaoRestauracao;
      expect(
        await agendador.iniciarRestauracao(
          escopoConta: nat,
          geracaoSessao: ger,
          token: 't1',
          geracaoDrift: g,
        ),
        ResultadoProtocoloRestauracao.ok,
      );
      final antigo = c.idsAntigos.first;
      agendador.simularDisparoAlarme(antigo, instante: agora);
      agendador.simularMorteDoProcesso();
      // Reboot com restauração pendente: continua retido, nada é reagendado.
      agendador.simularBoot();
      expect(agendador.reagendadasNoBoot, isNot(contains(antigo)));
      expect(agendador.simularDisparoAlarme(antigo, instante: agora), isFalse);
      expect(agendador.exibidas, isEmpty);

      await novoProcesso().reconciliarTodas();
      expect(agendador.restauracoes, isEmpty);
      expect(agendador.simularDisparoAlarme(antigo, instante: agora), isTrue);
      expect(agendador.exibidas, hasLength(1));
    });

    test('morte DEPOIS do commit (antes de R2): recuperação confirma, prepara, libera, publica e finaliza', () async {
      final c = await cenario(comKmVencido: true);
      final nat = await escopoNativo();
      final g = (await estado()).geracaoRestauracao;
      await agendador.iniciarRestauracao(
        escopoConta: nat,
        geracaoSessao: agendador.geracaoSessao,
        token: 't1',
        geracaoDrift: g,
      );
      expect(
        await banco.registrarRestauracaoPendenteNotificacoes(
          servico.escopoConta,
          esperada: g,
        ),
        isTrue,
      );
      agendador.simularMorteDoProcesso();
      expect(agendador.exibidas, isEmpty);

      await novoProcesso().reconciliarTodas();
      expect(agendador.restauracoes, isEmpty);
      expect(await servico.possuiReconstrucaoPendente(), isFalse);
      expect(agendador.exibidas, hasLength(1));
      expect(
        agendador.agendadas.keys.toSet().intersection(c.idsAntigos),
        isEmpty,
      );
      // Idempotente: nova reconciliação não duplica.
      await novoProcesso().reconciliarTodas();
      expect(agendador.exibidas, hasLength(1));
    });

    test('falha de reagendamento mantém CONFIRMADA (fail-closed) e recupera depois', () async {
      final c = await cenario(comKmVencido: true);
      agendador.falharAgendar = true;
      await restaurar(c.bytes);
      final nat = await escopoNativo();
      expect(
        agendador.restauracoes[nat]!.fase,
        FaseRestauracaoNativa.confirmada,
      );
      expect(agendador.exibidas, isEmpty);
      expect(await servico.possuiReconstrucaoPendente(), isTrue);
      // Alarme novo/antigo não publica enquanto bloqueado.
      for (final id in agendador.agendadas.keys.toList()) {
        expect(agendador.simularDisparoAlarme(id, instante: agora), isFalse);
      }
      expect(agendador.exibidas, isEmpty);

      agendador.falharAgendar = false;
      await novoProcesso().reconciliarTodas();
      expect(agendador.restauracoes, isEmpty);
      expect(await servico.possuiReconstrucaoPendente(), isFalse);
      expect(agendador.exibidas, hasLength(1));
    });

    test('falha de liberação: permanece bloqueado; morte do processo volta a CONFIRMADA e recupera', () async {
      final c = await cenario(comKmVencido: true);
      agendador.falharLiberarRestauracao = true;
      await restaurar(c.bytes);
      expect(agendador.restauracaoDivergente, isTrue);
      expect(agendador.exibidas, isEmpty);
      final id = agendador.agendadas.keys.first;
      expect(agendador.simularDisparoAlarme(id, instante: agora), isFalse);

      agendador.falharLiberarRestauracao = false;
      agendador.simularMorteDoProcesso();
      final nat = await escopoNativo();
      expect(
        agendador.restauracoes[nat]!.fase,
        FaseRestauracaoNativa.confirmada,
      );
      await novoProcesso().reconciliarTodas();
      expect(agendador.restauracoes, isEmpty);
      expect(agendador.exibidas, hasLength(1));
    });

    test('divergência memória/disco na liberação é ressincronizada no mesmo processo', () async {
      final c = await cenario(comKmVencido: true);
      agendador.falharLiberarRestauracao = true;
      await restaurar(c.bytes);
      expect(agendador.restauracaoDivergente, isTrue);
      agendador.falharLiberarRestauracao = false;
      // Ressincronização falha: continua bloqueado.
      agendador.falharRessincronizarRestauracoes = true;
      await novoProcesso().reconciliarTodas();
      expect(agendador.exibidas, isEmpty);
      expect(agendador.restauracaoDivergente, isTrue);
      // Ressincronização ok: conclui.
      agendador.falharRessincronizarRestauracoes = false;
      await novoProcesso().reconciliarTodas();
      expect(agendador.restauracoes, isEmpty);
      expect(agendador.exibidas, hasLength(1));
    });

    test('falha ao finalizar: publicação já ocorreu uma vez e a recuperação só finaliza (sem duplicar)', () async {
      final c = await cenario(comKmVencido: true);
      agendador.falharFinalizarRestauracao = true;
      await restaurar(c.bytes);
      final nat = await escopoNativo();
      // A memória ficou à frente (registro removido); o disco ainda tem PUBLICANDO.
      expect(agendador.restauracaoDivergente, isTrue);
      expect(agendador.exibidas, hasLength(1));
      expect(
        (await estado()).geracaoReconciliada,
        (await estado()).geracaoRestauracao,
      );

      agendador.falharFinalizarRestauracao = false;
      agendador.simularMorteDoProcesso();
      expect(
        agendador.restauracoes[nat]!.fase,
        FaseRestauracaoNativa.publicando,
      );
      await novoProcesso().reconciliarTodas();
      expect(agendador.restauracoes, isEmpty);
      expect(agendador.exibidas, hasLength(1));
    });
  });

  group('logout, novo login e callbacks de sessão anterior', () {
    test('logout após o commit Drift e antes de R2: restauração confirmada permanece recuperável no novo login (mesmo escopo)', () async {
      final c = await cenario(comKmVencido: true);
      final nat = await escopoNativo();
      final gerAntiga = agendador.geracaoSessao;
      Future<ResultadoLimpezaNotificacoes>? logout;
      agendador.aoOperacaoRestauracao = (op) async {
        if (op == 'confirmar') logout = servico.encerrarSessao();
      };
      await restaurar(c.bytes);
      await logout;
      // Registro durável sobrevive ao logout; autorizações antigas foram revogadas.
      expect(agendador.restauracoes.containsKey(nat), isTrue);
      expect(agendador.autorizacoes, isEmpty);
      expect(agendador.exibidas, isEmpty);
      // Callbacks de sessão anterior nunca resolvem a restauração.
      final token = agendador.restauracoes[nat]!.token;
      expect(
        await agendador.finalizarRestauracao(
          escopoConta: nat,
          geracaoSessao: gerAntiga,
          token: token,
        ),
        ResultadoProtocoloRestauracao.sessaoInvalida,
      );
      expect(agendador.restauracoes.containsKey(nat), isTrue);

      agendador.aoOperacaoRestauracao = null;
      // Novo login no MESMO escopo: nada habilitado até a recuperação concluir.
      expect(agendador.bloqueioRestauracao(nat), isTrue);
      await novoProcesso().reconciliarTodas();
      expect(agendador.restauracoes, isEmpty);
      expect(agendador.exibidas, hasLength(1));
      expect(await servico.possuiReconstrucaoPendente(), isFalse);
    });

    test(
      'logout durante o commit (antes de R2) com Drift confirmado: recuperável',
      () async {
        final c = await cenario();
        await expectLater(
          servico.executarRestauracao<int>((g) async {
            unawaited(servico.encerrarSessao());
            await banco.registrarRestauracaoPendenteNotificacoes(
              servico.escopoConta,
              esperada: g,
            );
            return 1;
          }),
          completes,
        );
        final nat = await escopoNativo();
        expect(
          agendador.restauracoes[nat]!.fase,
          FaseRestauracaoNativa.preparada,
        );
        await novoProcesso().reconciliarTodas();
        expect(agendador.restauracoes, isEmpty);
        expect(agendador.agendadas, hasLength(2));
        expect(
          agendador.agendadas.keys.toSet().intersection(c.idsAntigos),
          isEmpty,
        );
      },
    );

    test(
      'logout com Drift NÃO confirmado: novo login cancela e recupera alarmes',
      () async {
        await cenario();
        await expectLater(
          servico.executarRestauracao<int>((g) async {
            unawaited(servico.encerrarSessao());
            throw StateError('sem commit');
          }),
          throwsStateError,
        );
        final nat = await escopoNativo();
        expect(agendador.restauracoes.containsKey(nat), isTrue);
        await novoProcesso().reconciliarTodas();
        expect(agendador.restauracoes, isEmpty);
        expect(agendador.agendadas, hasLength(2));
      },
    );

    test('outro escopo não herda o bloqueio; token ausente/inválido/outra sessão nunca é sucesso', () async {
      await cenario();
      final nat = await escopoNativo();
      final ger = agendador.geracaoSessao;
      await agendador.iniciarRestauracao(
        escopoConta: nat,
        geracaoSessao: ger,
        token: 'tok-A',
        geracaoDrift: 0,
      );
      // Operações inválidas.
      Future<ResultadoProtocoloRestauracao> cancelar(
        String escopo,
        int geracao,
        String token,
      ) => agendador.cancelarRestauracao(
        escopoConta: escopo,
        geracaoSessao: geracao,
        token: token,
      );
      expect(
        await cancelar(nat, ger, ''),
        ResultadoProtocoloRestauracao.tokenInvalido,
      );
      expect(
        await cancelar(nat, ger, 'outro'),
        ResultadoProtocoloRestauracao.tokenInvalido,
      );
      expect(
        await cancelar(nat, ger + 5, 'tok-A'),
        ResultadoProtocoloRestauracao.sessaoInvalida,
      );
      expect(
        await cancelar('escopo-B', ger, 'tok-A'),
        ResultadoProtocoloRestauracao.sessaoInvalida,
      );
      expect(agendador.restauracoes.containsKey(nat), isTrue);

      // Troca para outro escopo: o bloqueio de A não vaza para B.
      await agendador.invalidarSessao(
        escopoAnterior: nat,
        proximoEscopo: 'escopo-B',
      );
      expect(agendador.bloqueioRestauracao('escopo-B'), isFalse);
      expect(agendador.bloqueioRestauracao(nat), isTrue);
      expect(
        await cancelar(nat, agendador.geracaoSessao, 'tok-A'),
        ResultadoProtocoloRestauracao.sessaoInvalida,
      );
      expect(agendador.restauracoes.containsKey(nat), isTrue);
      // Ausente: inexistente.
      expect(
        await cancelar('escopo-B', agendador.geracaoSessao, 'tok-A'),
        ResultadoProtocoloRestauracao.inexistente,
      );
    });
  });

  group('contador e exclusividade', () {
    test(
      'compare-and-set: contador diferente do esperado não incrementa',
      () async {
        final nat = servico.escopoConta;
        expect(
          await banco.registrarRestauracaoPendenteNotificacoes(
            nat,
            esperada: 3,
          ),
          isFalse,
        );
        expect((await estado()).geracaoRestauracao, 0);
        expect(
          await banco.registrarRestauracaoPendenteNotificacoes(
            nat,
            esperada: 0,
          ),
          isTrue,
        );
        expect((await estado()).geracaoRestauracao, 1);
      },
    );

    test('escritor externo altera o contador antes da transação: aborta sem alterar dados e sem ativar nada obsoleto', () async {
      final c = await cenario();
      // Alteração local posterior ao backup: a restauração (substituir) a reverteria.
      await lembretes.salvar(
        veiculoId,
        DadosLembrete(titulo: 'Alterado', dataAlvo: DateTime(2027, 5, 1)),
        id: c.dataId,
      );
      final antes = (await lembretes.buscarPorId(c.dataId))!;
      final g0 = (await estado()).geracaoRestauracao;
      agendador.aoOperacaoRestauracao = (op) async {
        if (op == 'iniciar') {
          // Outro escritor incrementa o contador entre a leitura e a transação.
          await banco.registrarRestauracaoPendenteNotificacoes(
            servico.escopoConta,
            esperada: g0,
          );
        }
      };
      await expectLater(
        restaurar(c.bytes),
        throwsA(isA<RestauracaoInconsistente>()),
      );
      final depois = (await lembretes.buscarPorId(c.dataId))!;
      expect(depois.titulo, 'Alterado', reason: 'transação desfeita');
      expect(depois.revisaoCriterios, antes.revisaoCriterios);
      // Nada obsoleto fica ativo: sem registro pendente, reconstrução concluída.
      agendador.aoOperacaoRestauracao = null;
      expect(agendador.restauracoes, isEmpty);
      expect(await servico.possuiReconstrucaoPendente(), isFalse);
      expect(agendador.exibidas, isEmpty);
    });

    test('contador inesperado (!= g e != g+1) permanece fail-closed: bloqueado, sem publicar e sem cancelar', () async {
      final c = await cenario(comKmVencido: true);
      final nat = await escopoNativo();
      await agendador.iniciarRestauracao(
        escopoConta: nat,
        geracaoSessao: agendador.geracaoSessao,
        token: 't',
        geracaoDrift: 7,
      );
      await novoProcesso().reconciliarTodas();
      expect(
        agendador.restauracoes[nat]!.fase,
        FaseRestauracaoNativa.preparada,
      );
      expect(agendador.exibidas, isEmpty);
      expect(
        agendador.simularDisparoAlarme(c.idsAntigos.first, instante: agora),
        isFalse,
      );
      // Nova restauração é recusada enquanto a anterior estiver inconsistente.
      await expectLater(
        restaurar(c.bytes),
        throwsA(
          isA<FalhaProtocoloRestauracao>().having(
            (e) => e.motivo,
            'motivo',
            MotivoFalhaRestauracao.restauracaoPendente,
          ),
        ),
      );
    });

    test('restaurações concorrentes: a segunda é recusada enquanto a primeira não foi resolvida', () async {
      final c = await cenario();
      // Primeira trava no cancelamento (permanece PREPARADA).
      agendador.falharCancelarRestauracao = true;
      agendador.falharRessincronizarRestauracoes = true;
      await expectLater(
        servico.executarRestauracao<int>((g) async => throw StateError('x')),
        throwsStateError,
      );
      await expectLater(
        restaurar(c.bytes),
        throwsA(isA<FalhaProtocoloRestauracao>()),
      );
      expect((await estado()).geracaoRestauracao, 0);
    });
  });

  group('intenções e edição durante o bloqueio', () {
    test('resolverIntencao e iniciarTransicao ficam bloqueados; a intenção é preservada', () async {
      await cenario();
      final nat = await escopoNativo();
      final reg = RegistroNativoFake(
        id: 4242,
        escopoConta: nat,
        geracaoSessao: agendador.geracaoSessao,
        lembreteId: 'x',
        criterio: CriterioNotificacao.odometro,
        estagio: EstagioNotificacao.vencido,
        titulo: 't',
        corpo: 'c',
        revisao: 1,
      );
      agendador.intencoes[4242] = reg;
      await agendador.iniciarRestauracao(
        escopoConta: nat,
        geracaoSessao: agendador.geracaoSessao,
        token: 't',
        geracaoDrift: 0,
      );
      expect(
        await agendador.resolverIntencao(id: 4242, descartar: false),
        ResultadoIntencao.falha,
      );
      expect(agendador.intencoes.containsKey(4242), isTrue);
      expect(
        await agendador.iniciarTransicao(
          escopoConta: nat,
          lembreteId: 'x',
          revisaoPendente: 2,
        ),
        isFalse,
      );
    });
  });

  group('avisos por data na restauração (rodada 11)', () {
    Future<String> lembreteData(DateTime data, {String titulo = 'IPVA'}) async {
      final id = await lembretes.salvar(
        veiculoId,
        DadosLembrete(titulo: titulo, dataAlvo: data),
      );
      await servico.reconciliarTodas();
      return id;
    }

    test('vigência PRESERVADA que vence durante o bloqueio é publicada após a '
        'liberação (sem supressão)', () async {
      final id = await lembreteData(DateTime(2026, 12, 23));
      final alarme = agendador.agendadas.keys.single;
      final bytes = (await backup.exportar()).bytes;
      final revisaoAntes = (await lembretes.buscarPorId(id))!.revisaoCriterios;
      agendador.aoOperacaoRestauracao = (op) async {
        if (op == 'confirmar') {
          // O vencimento ocorre com o bloqueio ativo: o alarme é retido.
          agora = DateTime(2026, 12, 23, 12);
          expect(
            agendador.simularDisparoAlarme(alarme, instante: agora),
            isFalse,
          );
          expect(agendador.agendadas[alarme]!.retido, isTrue);
        }
      };

      await restaurar(bytes);

      expect(
        (await lembretes.buscarPorId(id))!.revisaoCriterios,
        revisaoAntes,
        reason: 'vigência preservada',
      );
      // A mesma identidade foi mantida e rearmada uma única vez na liberação.
      expect(agendador.agendadas.keys, contains(alarme));
      expect(agendador.rearmadosPosRestauracao, [alarme]);
      expect(agendador.exibidas, isEmpty);
      expect(agendador.simularDisparoAlarme(alarme, instante: agora), isTrue);
      expect(agendador.exibidas, hasLength(1));
      expect(agendador.exibidas.single.estagio, EstagioNotificacao.vencido);
      await servico.reconciliarTodas();
      expect((await lembretes.buscarPorId(id))!.notificadoVencidoEm, isNotNull);
      expect(agendador.exibidas, hasLength(1), reason: 'sem duplicar');
    });

    test('vigência SUBSTITUÍDA já vencida na importação não gera notificação '
        'retroativa; a antiga é descartada', () async {
      final id = await lembreteData(DateTime(2026, 12, 23));
      final bytes = (await backup.exportar()).bytes;
      await servico.salvarLembrete(
        veiculoId,
        DadosLembrete(titulo: 'IPVA', dataAlvo: DateTime(2027, 1, 10)),
        id: id,
      );
      final antigos = agendador.agendadas.keys.toSet();
      final revisaoLocal = (await lembretes.buscarPorId(id))!.revisaoCriterios;
      agora = DateTime(2026, 12, 24, 12); // a data do backup já passou

      await restaurar(bytes);

      final l = (await lembretes.buscarPorId(id))!;
      expect(l.dataAlvo, DateTime(2026, 12, 23));
      expect(l.revisaoCriterios, greaterThan(revisaoLocal));
      for (final a in agendador.agendadas.keys.toList()) {
        agendador.simularDisparoAlarme(a, instante: agora);
      }
      expect(agendador.exibidas, isEmpty);
      expect(l.notificadoVencidoEm, isNull);
      expect(agendador.agendadas.keys.toSet().intersection(antigos), isEmpty);
      expect(agendador.restauracoes, isEmpty);
    });

    test('lembrete NOVO (ausente localmente) já vencido na importação não gera '
        'notificação retroativa', () async {
      final id = await lembreteData(DateTime(2026, 12, 23));
      final bytes = (await backup.exportar()).bytes;
      // Remove o lembrete e suas alocações: o backup o reintroduz como novo.
      await banco.customStatement('DELETE FROM notificacoes_lembretes');
      await banco.customStatement('DELETE FROM lembretes');
      await agendador.cancelarTodas();
      expect(await lembretes.buscarPorId(id), isNull);
      agora = DateTime(2026, 12, 24, 12);

      await restaurar(bytes);

      expect(await lembretes.buscarPorId(id), isNotNull);
      for (final a in agendador.agendadas.keys.toList()) {
        agendador.simularDisparoAlarme(a, instante: agora);
      }
      await servico.reconciliarTodas();
      expect(agendador.exibidas, isEmpty);
      expect((await lembretes.buscarPorId(id))!.notificadoVencidoEm, isNull);
      expect(agendador.restauracoes, isEmpty);
    });
  });

  group('contador inesperado em PUBLICANDO e diagnóstico (rodada 11)', () {
    test('não bloqueia avisos, preserva o registro, recusa nova restauração e '
        'diagnostica sem alterar dados', () async {
      final c = await cenario(comKmVencido: true);
      final nat = await escopoNativo();
      final g = (await estado()).geracaoRestauracao;
      const t = 'tok';
      final geracao = agendador.geracaoSessao;
      expect(
        await agendador.iniciarRestauracao(
          escopoConta: nat,
          geracaoSessao: geracao,
          token: t,
          geracaoDrift: g,
        ),
        ResultadoProtocoloRestauracao.ok,
      );
      await agendador.confirmarRestauracao(
        escopoConta: nat,
        geracaoSessao: geracao,
        token: t,
      );
      await agendador.liberarRestauracao(
        escopoConta: nat,
        geracaoSessao: geracao,
        token: t,
      );
      // Violação do invariante: contador avança duas vezes fora do protocolo.
      await banco.registrarRestauracaoPendenteNotificacoes(
        servico.escopoConta,
        esperada: g,
      );
      await banco.registrarRestauracaoPendenteNotificacoes(
        servico.escopoConta,
        esperada: g + 1,
      );
      final antes = (await estado()).geracaoRestauracao;

      // Publicação continua liberada (PUBLICANDO não bloqueia).
      expect(agendador.bloqueioRestauracao(nat), isFalse);

      await expectLater(
        restaurar(c.bytes),
        throwsA(
          isA<FalhaProtocoloRestauracao>()
              .having(
                (e) => e.motivo,
                'motivo',
                MotivoFalhaRestauracao.restauracaoPendente,
              )
              .having(
                (e) => e.diagnostico,
                'diagnostico',
                DiagnosticoRestauracaoNativa.contadorInesperado,
              ),
        ),
      );
      expect(
        agendador.restauracoes[nat]!.fase,
        FaseRestauracaoNativa.publicando,
      );
      expect((await estado()).geracaoRestauracao, antes);
    });

    test('diagnóstico nativo desconhecido é tratado como desconhecido', () {
      expect(
        diagnosticoRestauracaoDeCodigo('entradaMalformada'),
        DiagnosticoRestauracaoNativa.entradaMalformada,
      );
      expect(
        diagnosticoRestauracaoDeCodigo('registroIlegivel'),
        DiagnosticoRestauracaoNativa.registroIlegivel,
      );
      expect(
        diagnosticoRestauracaoDeCodigo(null),
        DiagnosticoRestauracaoNativa.desconhecido,
      );
      expect(
        diagnosticoRestauracaoDeCodigo('xyz'),
        DiagnosticoRestauracaoNativa.desconhecido,
      );
    });
  });
}
