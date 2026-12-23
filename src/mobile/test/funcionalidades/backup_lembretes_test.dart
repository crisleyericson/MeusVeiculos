import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/backup/dados/backup_local.dart';
import 'package:meus_veiculos/funcionalidades/lembretes/dados/lembretes_locais.dart';
import 'package:meus_veiculos/funcionalidades/lembretes/dominio/lembretes.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/manutencoes_locais.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/registros_locais.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/manutencoes.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo_repositorio.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart';

void main() {
  late BancoLocal bancoOrigem;
  late BancoLocal bancoDestino;

  setUp(() {
    bancoOrigem = BancoLocal.comExecutor(NativeDatabase.memory());
    bancoDestino = BancoLocal.comExecutor(NativeDatabase.memory());
  });

  tearDown(() async {
    await bancoOrigem.close();
    await bancoDestino.close();
  });

  Future<String> cadastrarCarro(
    VeiculoRepositorioLocal repo, {
    String apelido = 'Carro',
    String placa = 'ABC1D23',
  }) => repo.cadastrar(
    CadastroVeiculo(
      apelido: apelido,
      marca: 'Fiat',
      modelo: 'Pulse',
      ano: 2024,
      placaNormalizada: placa,
      odometroInicialKm: 10000,
      dataLeituraInicial: DateTime(2026, 12, 20),
    ),
  );

  test(
    'exporta formato 4 e restaura lembretes ativos, concluídos e vínculos',
    () async {
      final veiculos = VeiculoRepositorioLocal(bancoOrigem);
      final registros = RegistrosLocais(
        veiculos,
        agora: () => DateTime(2026, 12, 22, 12),
      );
      final manutencoes = ManutencoesLocais(registros);
      final lembretes = LembretesLocais(registros);
      final veiculoId = await cadastrarCarro(veiculos);
      final manutencaoId = await manutencoes.salvar(
        veiculoId,
        DadosManutencao(
          dataHora: DateTime(2026, 12, 22, 10),
          km: 10500,
          tipo: TipoManutencao.preventiva,
          categoria: CategoriaManutencao.oleo,
          totalCentavos: 25000,
        ),
      );
      final idLembrete = await lembretes.salvar(
        veiculoId,
        DadosLembrete(
          titulo: 'Troca de óleo',
          dataAlvo: DateTime(2027, 1, 31),
          horaNotificacaoMinutos: 510,
          odometroAlvoKm: 15500,
          antecedenciaDias: 7,
          antecedenciaKm: 200,
          recorrenciaMeses: 1,
          recorrenciaKm: 5000,
          categoriaManutencao: CategoriaManutencao.oleo,
          manutencaoOrigemId: manutencaoId,
        ),
      );
      final conclusao = await lembretes.concluir(
        idLembrete,
        DadosConclusaoLembrete(
          dataConclusao: DateTime(2027, 1, 31),
          odometroConclusaoKm: 15600,
          manutencaoConclusaoId: manutencaoId,
        ),
      );

      final exportado = await BackupLocal(veiculos).exportar();
      final json =
          jsonDecode(utf8.decode(exportado.bytes)) as Map<String, dynamic>;
      expect(json['versao'], versaoBackup);
      expect((json['lembretes'] as List).length, 2);

      final repoDestino = VeiculoRepositorioLocal(bancoDestino);
      final backupDestino = BackupLocal(repoDestino);
      final conteudo = backupDestino.ler(exportado.bytes);
      expect(conteudo.versao, versaoBackup);
      expect(conteudo.lembretes, hasLength(2));

      final resumo = await backupDestino.restaurar(conteudo);
      expect(resumo.bloqueada, isFalse);

      final lembretesDestino = LembretesLocais(RegistrosLocais(repoDestino));
      final ativos = await lembretesDestino.listarAtivos(veiculoId);
      final concluidos = await lembretesDestino.listarConcluidos(veiculoId);
      expect(ativos, hasLength(1));
      expect(concluidos, hasLength(1));
      expect(ativos.single.id, conclusao.proximo!.id);
      expect(ativos.single.lembreteOrigemId, idLembrete);
      expect(ativos.single.dataAlvo, DateTime(2027, 2, 28));
      expect(ativos.single.odometroAlvoKm, 20600);
      expect(concluidos.single.manutencaoOrigemId, manutencaoId);
      expect(concluidos.single.manutencaoConclusaoId, manutencaoId);
    },
  );

  test(
    'aceita backups v1, v2 e v3 retrocompatíveis e recusa versão futura',
    () async {
      final veiculos = VeiculoRepositorioLocal(bancoOrigem);
      await cadastrarCarro(veiculos);
      final exportado = await BackupLocal(veiculos).exportar();
      final mapaBase =
          jsonDecode(utf8.decode(exportado.bytes)) as Map<String, dynamic>;

      // Formato 1 (somente veículos).
      final mapaV1 = {
        'formato': mapaBase['formato'],
        'versao': 1,
        'geradoEm': mapaBase['geradoEm'],
        'veiculos': mapaBase['veiculos'],
      };
      final bancoV1 = BancoLocal.comExecutor(NativeDatabase.memory());
      addTearDown(bancoV1.close);
      final backupV1 = BackupLocal(VeiculoRepositorioLocal(bancoV1));
      final conteudoV1 = backupV1.ler(
        Uint8List.fromList(utf8.encode(jsonEncode(mapaV1))),
      );
      expect(conteudoV1.versao, 1);
      expect(conteudoV1.lembretes, isEmpty);
      expect((await backupV1.restaurar(conteudoV1)).adicionados, 1);

      // Formato 2 (sem manutenções e sem lembretes).
      final mapaV2 = Map<String, dynamic>.from(mapaBase)
        ..['versao'] = 2
        ..remove('manutencoes')
        ..remove('lembretes')
        ..remove('categoriasFinanceiras')
        ..remove('despesas')
        ..remove('receitas');
      final bancoV2 = BancoLocal.comExecutor(NativeDatabase.memory());
      addTearDown(bancoV2.close);
      final backupV2 = BackupLocal(VeiculoRepositorioLocal(bancoV2));
      final conteudoV2 = backupV2.ler(
        Uint8List.fromList(utf8.encode(jsonEncode(mapaV2))),
      );
      expect(conteudoV2.versao, 2);
      expect(conteudoV2.lembretes, isEmpty);
      expect((await backupV2.restaurar(conteudoV2)).adicionados, 1);

      // Formato 3 (sem lembretes).
      final mapaV3 = Map<String, dynamic>.from(mapaBase)
        ..['versao'] = 3
        ..remove('lembretes')
        ..remove('categoriasFinanceiras')
        ..remove('despesas')
        ..remove('receitas');
      final backupDestino = BackupLocal(VeiculoRepositorioLocal(bancoDestino));
      final conteudoV3 = backupDestino.ler(
        Uint8List.fromList(utf8.encode(jsonEncode(mapaV3))),
      );
      expect(conteudoV3.versao, 3);
      expect(conteudoV3.lembretes, isEmpty);
      final resumo = await backupDestino.restaurar(conteudoV3);
      expect(resumo.adicionados, 1);

      // Versão futura 6 recusada.
      mapaV3['versao'] = versaoBackup + 1;
      final bytesV5 = Uint8List.fromList(utf8.encode(jsonEncode(mapaV3)));
      expect(() => backupDestino.ler(bytesV5), throwsA(isA<BackupInvalido>()));
    },
  );

  test('política D-R1 apresenta lembretes inválidos e motivos na prévia e bloqueia integralmente', () async {
    final veiculos = VeiculoRepositorioLocal(bancoOrigem);
    final registros = RegistrosLocais(
      veiculos,
      agora: () => DateTime(2026, 12, 22, 12),
    );
    final manutencoes = ManutencoesLocais(registros);
    final lembretes = LembretesLocais(registros);
    final v1 = await cadastrarCarro(veiculos, apelido: 'V1', placa: 'ABC1D23');
    final v2 = await cadastrarCarro(veiculos, apelido: 'V2', placa: 'DEF4G56');
    final m2 = await manutencoes.salvar(
      v2,
      DadosManutencao(
        dataHora: DateTime(2026, 12, 22, 10),
        km: 10500,
        tipo: TipoManutencao.preventiva,
        categoria: CategoriaManutencao.oleo,
        totalCentavos: 10000,
      ),
    );
    await lembretes.salvar(
      v1,
      DadosLembrete(
        titulo: 'IPVA',
        dataAlvo: DateTime(2027, 1, 15),
        antecedenciaDias: 7,
      ),
    );

    final baseBytes = (await BackupLocal(veiculos).exportar()).bytes;
    final backupDestino = BackupLocal(VeiculoRepositorioLocal(bancoDestino));

    Uint8List alterarLembrete(
      void Function(Map<String, dynamic> l, List lembretes) mutar,
    ) {
      final mapa = jsonDecode(utf8.decode(baseBytes)) as Map<String, dynamic>;
      final lista = mapa['lembretes'] as List;
      mutar(lista.first as Map<String, dynamic>, lista);
      return Uint8List.fromList(utf8.encode(jsonEncode(mapa)));
    }

    Future<void> exigirRecusaDR1(Uint8List bytes, String trechoMotivo) async {
      final conteudo = backupDestino.ler(bytes);
      final previa = await backupDestino.prever(conteudo);
      expect(previa.bloqueada, isTrue);
      expect(
        previa.recusados.any(
          (r) => r.origem == 'Lembrete' && r.motivo.contains(trechoMotivo),
        ),
        isTrue,
        reason:
            'Esperava motivo contendo "$trechoMotivo", obteve: '
            '${previa.recusados.map((r) => r.motivo).toList()}',
      );
      await expectLater(
        () => backupDestino.restaurar(conteudo),
        throwsA(isA<RestauracaoBloqueada>()),
      );
      expect(
        await VeiculoRepositorioLocal(bancoDestino).listarAtivos(),
        isEmpty,
      );
    }

    // Veículo inexistente.
    await exigirRecusaDR1(
      alterarLembrete((l, _) => l['veiculoId'] = 'inexistente'),
      'Veículo vinculado',
    );
    // Sem critério de data nem odômetro.
    await exigirRecusaDR1(
      alterarLembrete((l, _) {
        l['dataAlvo'] = null;
        l['odometroAlvoKm'] = null;
      }),
      'sem data-alvo',
    );
    // Horário fora da faixa 0..1439.
    await exigirRecusaDR1(
      alterarLembrete((l, _) => l['horaNotificacaoMinutos'] = 1440),
      'Horário de notificação',
    );
    // Antecedência negativa/zero.
    await exigirRecusaDR1(
      alterarLembrete((l, _) => l['antecedenciaDias'] = 0),
      'Antecedência inválida',
    );
    // Manutenção vinculada de outro veículo.
    await exigirRecusaDR1(
      alterarLembrete((l, _) => l['manutencaoOrigemId'] = m2),
      'manutenção de origem',
    );
    // Auto-referência em lembreteOrigemId.
    await exigirRecusaDR1(
      alterarLembrete((l, _) => l['lembreteOrigemId'] = l['id']),
      'referenciar a si mesmo',
    );
    // Sucessor duplicado no arquivo.
    await exigirRecusaDR1(
      alterarLembrete((l, lista) {
        final copia1 = Map<String, dynamic>.from(l)
          ..['id'] = 'suc-1'
          ..['lembreteOrigemId'] = l['id'];
        final copia2 = Map<String, dynamic>.from(l)
          ..['id'] = 'suc-2'
          ..['lembreteOrigemId'] = l['id'];
        lista.addAll([copia1, copia2]);
      }),
      'sucessor ativo',
    );
  });

  test('valida vínculos contra estado final efetivo (locais mantidos, conflitos de ID e veículos diferentes)', () async {
    final repoDestino = VeiculoRepositorioLocal(bancoDestino);
    final regDestino = RegistrosLocais(
      repoDestino,
      agora: () => DateTime(2026, 12, 22, 12),
    );
    final manDestino = ManutencoesLocais(regDestino);
    final lembDestino = LembretesLocais(regDestino);

    // No banco local existem V1 e V2, com manutenção M1 em V1 e lembrete L1 em V1.
    final v1 = await cadastrarCarro(
      repoDestino,
      apelido: 'V1',
      placa: 'ABC1D23',
    );
    final v2 = await cadastrarCarro(
      repoDestino,
      apelido: 'V2',
      placa: 'DEF4G56',
    );
    final m1 = await manDestino.salvar(
      v1,
      DadosManutencao(
        dataHora: DateTime(2026, 12, 22, 10),
        km: 10500,
        tipo: TipoManutencao.preventiva,
        categoria: CategoriaManutencao.oleo,
        totalCentavos: 15000,
      ),
    );
    final l1 = await lembDestino.salvar(
      v1,
      DadosLembrete(titulo: 'L1 Local', dataAlvo: DateTime(2027, 2, 1)),
    );

    final backupDestino = BackupLocal(repoDestino);
    final exportadoBase = (await backupDestino.exportar()).bytes;

    // Caso 1: Arquivo com lembrete de V2 apontando para manutenção local M1 (de V1),
    // mesmo sem incluir M1 no arquivo -> recusado na prévia D-R1!
    final mapaCross =
        jsonDecode(utf8.decode(exportadoBase)) as Map<String, dynamic>;
    mapaCross['manutencoes'] = [];
    mapaCross['leituras'] = [];
    mapaCross['lembretes'] = [
      {
        'id': 'lem-cross-v2',
        'criadoEm': 1797940800,
        'atualizadoEm': 1797940800,
        'excluidoEm': null,
        'veiculoId': v2,
        'titulo': 'Cruzado',
        'observacao': null,
        'dataAlvo': 1801440000,
        'horaNotificacaoMinutos': 480,
        'odometroAlvoKm': null,
        'antecedenciaDias': 7,
        'antecedenciaKm': null,
        'recorrenciaDias': null,
        'recorrenciaMeses': null,
        'recorrenciaKm': null,
        'categoriaManutencao': null,
        'manutencaoOrigemId': m1,
        'manutencaoConclusaoId': null,
        'lembreteOrigemId': null,
        'concluidoEm': null,
        'odometroConclusaoKm': null,
        'notificadoProximoEm': null,
        'notificadoVencidoEm': null,
      },
    ];
    final bytesCross = Uint8List.fromList(utf8.encode(jsonEncode(mapaCross)));
    final previaCross = await backupDestino.prever(
      backupDestino.ler(bytesCross),
    );
    expect(previaCross.bloqueada, isTrue);
    expect(
      previaCross.recusados.any(
        (r) => r.motivo.contains('manutenção de origem'),
      ),
      isTrue,
    );

    // Caso 2: Mesmo ID de lembrete L1 local (de V1) vindo no arquivo para V2 -> conflito de veículo!
    final mapaConflitoId =
        jsonDecode(utf8.decode(exportadoBase)) as Map<String, dynamic>;
    mapaConflitoId['manutencoes'] = [];
    mapaConflitoId['leituras'] = [];
    mapaConflitoId['lembretes'] = [
      {
        'id': l1,
        'criadoEm': 1797940800,
        'atualizadoEm': 1797940800,
        'excluidoEm': null,
        'veiculoId': v2,
        'titulo': 'Conflito ID',
        'observacao': null,
        'dataAlvo': 1801440000,
        'horaNotificacaoMinutos': 480,
        'odometroAlvoKm': null,
        'antecedenciaDias': 7,
        'antecedenciaKm': null,
        'recorrenciaDias': null,
        'recorrenciaMeses': null,
        'recorrenciaKm': null,
        'categoriaManutencao': null,
        'manutencaoOrigemId': null,
        'manutencaoConclusaoId': null,
        'lembreteOrigemId': null,
        'concluidoEm': null,
        'odometroConclusaoKm': null,
        'notificadoProximoEm': null,
        'notificadoVencidoEm': null,
      },
    ];
    final bytesConflito = Uint8List.fromList(
      utf8.encode(jsonEncode(mapaConflitoId)),
    );
    final previaConflito = await backupDestino.prever(
      backupDestino.ler(bytesConflito),
      substituir: true,
    );
    expect(previaConflito.bloqueada, isTrue);
    expect(
      previaConflito.recusados.any((r) => r.motivo.contains('outro veículo')),
      isTrue,
    );

    // Caso 3: Lembrete novo de V1 apontando para manutenção local M1 mantida (mesmo veículo) -> aceito!
    final mapaValido =
        jsonDecode(utf8.decode(exportadoBase)) as Map<String, dynamic>;
    mapaValido['manutencoes'] = [];
    mapaValido['leituras'] = [];
    mapaValido['lembretes'] = [
      {
        'id': 'lem-valido-v1',
        'criadoEm': 1797940800,
        'atualizadoEm': 1797940800,
        'excluidoEm': null,
        'veiculoId': v1,
        'titulo': 'Válido com M1 local',
        'observacao': null,
        'dataAlvo': 1801440000,
        'horaNotificacaoMinutos': 480,
        'odometroAlvoKm': null,
        'antecedenciaDias': 7,
        'antecedenciaKm': null,
        'recorrenciaDias': null,
        'recorrenciaMeses': null,
        'recorrenciaKm': null,
        'categoriaManutencao': null,
        'manutencaoOrigemId': m1,
        'manutencaoConclusaoId': null,
        'lembreteOrigemId': l1,
        'concluidoEm': null,
        'odometroConclusaoKm': null,
        'notificadoProximoEm': null,
        'notificadoVencidoEm': null,
      },
    ];
    final bytesValido = Uint8List.fromList(utf8.encode(jsonEncode(mapaValido)));
    final resumoValido = await backupDestino.restaurar(
      backupDestino.ler(bytesValido),
    );
    expect(resumoValido.bloqueada, isFalse);
    expect(
      (await lembDestino.buscarPorId('lem-valido-v1'))?.manutencaoOrigemId,
      m1,
    );
  });

  test('política D-R1 bloqueia conflito de conta e sucessor duplicado local sem gravar nada', () async {
    final veiculosOrigem = VeiculoRepositorioLocal(bancoOrigem);
    final registrosOrigem = RegistrosLocais(veiculosOrigem);
    final lembretesOrigem = LembretesLocais(registrosOrigem);
    final vId = await cadastrarCarro(veiculosOrigem);
    final lId = await lembretesOrigem.salvar(
      vId,
      DadosLembrete(titulo: 'Seguro', dataAlvo: DateTime(2027, 5, 1)),
    );
    final bytes = (await BackupLocal(veiculosOrigem).exportar()).bytes;

    // Outra conta no bancoDestino já possui um lembrete com o mesmo id.
    final outraConta = VeiculoRepositorioLocal(
      bancoDestino,
      issuer: 'https://conta.exemplo',
      subject: 'outro-usuario',
    );
    final vOutro = await cadastrarCarro(outraConta, placa: 'XYZ9K88');
    await bancoDestino
        .into(bancoDestino.lembretes)
        .insert(
          LembretesCompanion.insert(
            id: lId,
            veiculoId: vOutro,
            titulo: 'Privado',
          ).copyWith(
            issuer: const Value('https://conta.exemplo'),
            subject: const Value('outro-usuario'),
            dataAlvo: Value(DateTime(2027, 6, 1)),
          ),
        );

    final contaAlvo = VeiculoRepositorioLocal(
      bancoDestino,
      issuer: 'https://conta.exemplo',
      subject: 'usuario-alvo',
    );
    final backupAlvo = BackupLocal(contaAlvo);
    final conteudo = backupAlvo.ler(bytes);

    await expectLater(
      () => backupAlvo.restaurar(conteudo),
      throwsA(
        isA<RestauracaoBloqueada>().having(
          (e) => e.recusados.any((r) => r.origem == 'Lembrete'),
          'contém recusa de Lembrete',
          isTrue,
        ),
      ),
    );
    // Nada foi gravado para a conta alvo.
    expect(await contaAlvo.listarAtivos(), isEmpty);
  });

  test('restauração diferencia mantidos, substituídos e importados nos modos manter e substituir', () async {
    // Prepara estado local no destino: veículo V1, origem L0 (concluído),
    // sucessor L1 (excluído localmente) e sucessor L2 (ativo localmente).
    final vDest = VeiculoRepositorioLocal(bancoDestino);
    final rDest = RegistrosLocais(
      vDest,
      agora: () => DateTime(2026, 12, 22, 12),
    );
    final lDest = LembretesLocais(rDest);
    final vId = await cadastrarCarro(vDest);
    final l0 = await lDest.salvar(
      vId,
      DadosLembrete(
        titulo: 'Origem L0',
        dataAlvo: DateTime(2026, 12, 20),
        recorrenciaDias: 30,
      ),
    );
    final conc = await lDest.concluir(
      l0,
      DadosConclusaoLembrete(dataConclusao: DateTime(2026, 12, 20)),
    );
    final l1 = conc.proximo!.id;
    // Exclui L1 localmente e cria L2 como novo sucessor ativo de L0.
    await lDest.excluir(l1);
    final l2 = 'lem-l2-ativo';
    await bancoDestino
        .into(bancoDestino.lembretes)
        .insert(
          LembretesCompanion.insert(
            id: l2,
            veiculoId: vId,
            titulo: 'Sucessor ativo L2',
          ).copyWith(
            dataAlvo: Value(DateTime(2027, 2, 1)),
            lembreteOrigemId: Value(l0),
          ),
        );

    // Backup contém L1 como ATIVO (apontando para L0) + um novo lembrete L3 importado.
    final exportado = await BackupLocal(vDest).exportar();
    final mapa =
        jsonDecode(utf8.decode(exportado.bytes)) as Map<String, dynamic>;
    final listaLembretes = (mapa['lembretes'] as List)
        .cast<Map<String, dynamic>>();
    for (final item in listaLembretes) {
      if (item['id'] == l1) {
        item['excluidoEm'] = null; // No backup, L1 está ativo!
      }
    }
    listaLembretes.add({
      'id': 'lem-l3-importado',
      'criadoEm': 1797940800,
      'atualizadoEm': 1797940800,
      'excluidoEm': null,
      'veiculoId': vId,
      'titulo': 'Lembrete L3 importado',
      'observacao': null,
      'dataAlvo': 1803859200,
      'horaNotificacaoMinutos': 480,
      'odometroAlvoKm': null,
      'antecedenciaDias': 7,
      'antecedenciaKm': null,
      'recorrenciaDias': null,
      'recorrenciaMeses': null,
      'recorrenciaKm': null,
      'categoriaManutencao': null,
      'manutencaoOrigemId': null,
      'manutencaoConclusaoId': null,
      'lembreteOrigemId': null,
      'concluidoEm': null,
      'odometroConclusaoKm': null,
      'notificadoProximoEm': null,
      'notificadoVencidoEm': null,
    });
    final bytes = Uint8List.fromList(utf8.encode(jsonEncode(mapa)));
    final backupDest = BackupLocal(vDest);
    final conteudo = backupDest.ler(bytes);

    // Modo SUBSTITUIR: L1 (ativo) substituiria o excluído e colidiria com L2 (ativo) -> BLOQUEADO!
    final previaSubstituir = await backupDest.prever(
      conteudo,
      substituir: true,
    );
    expect(previaSubstituir.bloqueada, isTrue);
    expect(
      previaSubstituir.recusados.any((r) => r.origem == 'Lembrete'),
      isTrue,
    );
    await expectLater(
      () => backupDest.restaurar(conteudo, substituir: true),
      throwsA(isA<RestauracaoBloqueada>()),
    );

    // Modo MANTER: L1 local (excluído) é MANTIDO, L2 continua único ativo para L0,
    // e L3 é IMPORTADO com sucesso!
    final resumoManter = await backupDest.restaurar(
      conteudo,
      substituir: false,
    );
    expect(resumoManter.bloqueada, isFalse);
    expect(await lDest.buscarPorId('lem-l3-importado'), isNotNull);
    // L1 permanece excluído (mantido).
    expect(await lDest.buscarPorId(l1), isNull);
  });

  test('D-R1: registro local válido mantido não é recusado quando versão no backup tem vínculo ausente (mas substituir bloqueia)', () async {
    final vDest = VeiculoRepositorioLocal(bancoDestino);
    final rDest = RegistrosLocais(
      vDest,
      agora: () => DateTime(2026, 12, 22, 12),
    );
    final mDest = ManutencoesLocais(rDest);
    final lDest = LembretesLocais(rDest);

    final vId = await cadastrarCarro(vDest);
    final mLocal = await mDest.salvar(
      vId,
      DadosManutencao(
        dataHora: DateTime(2026, 12, 22, 10),
        km: 10500,
        tipo: TipoManutencao.preventiva,
        categoria: CategoriaManutencao.oleo,
        totalCentavos: 20000,
      ),
    );
    final lLocal = await lDest.salvar(
      vId,
      DadosLembrete(
        titulo: 'Troca de óleo válida local',
        dataAlvo: DateTime(2027, 3, 1),
        manutencaoOrigemId: mLocal,
      ),
    );

    final backupDest = BackupLocal(vDest);
    final exportado = await backupDest.exportar();
    final mapa =
        jsonDecode(utf8.decode(exportado.bytes)) as Map<String, dynamic>;

    // Versão correspondente no backup contém vínculos ausentes (manutenção e lembrete de origem inexistentes),
    // além de um novo lembrete válido a ser importado.
    final listaLembretes = (mapa['lembretes'] as List)
        .cast<Map<String, dynamic>>();
    for (final item in listaLembretes) {
      if (item['id'] == lLocal) {
        item['manutencaoOrigemId'] = 'manutencao-ausente-no-backup';
        item['lembreteOrigemId'] = 'lembrete-origem-ausente';
      }
    }
    listaLembretes.add({
      'id': 'lem-novo-valido',
      'criadoEm': 1797940800,
      'atualizadoEm': 1797940800,
      'excluidoEm': null,
      'veiculoId': vId,
      'titulo': 'Lembrete novo importado',
      'observacao': null,
      'dataAlvo': 1803859200,
      'horaNotificacaoMinutos': 480,
      'odometroAlvoKm': null,
      'antecedenciaDias': 7,
      'antecedenciaKm': null,
      'recorrenciaDias': null,
      'recorrenciaMeses': null,
      'recorrenciaKm': null,
      'categoriaManutencao': null,
      'manutencaoOrigemId': mLocal,
      'manutencaoConclusaoId': null,
      'lembreteOrigemId': null,
      'concluidoEm': null,
      'odometroConclusaoKm': null,
      'notificadoProximoEm': null,
      'notificadoVencidoEm': null,
    });

    final bytes = Uint8List.fromList(utf8.encode(jsonEncode(mapa)));
    final conteudo = backupDest.ler(bytes);

    // Modo SUBSTITUIR: o registro do backup seria gravado com vínculo ausente -> BLOQUEADO!
    final previaSubstituir = await backupDest.prever(
      conteudo,
      substituir: true,
    );
    expect(previaSubstituir.bloqueada, isTrue);
    expect(
      previaSubstituir.recusados.any(
        (r) =>
            r.origem == 'Lembrete' && r.motivo.contains('manutenção de origem'),
      ),
      isTrue,
    );
    await expectLater(
      () => backupDest.restaurar(conteudo, substituir: true),
      throwsA(isA<RestauracaoBloqueada>()),
    );

    // Modo MANTER: o registro local válido é mantido com seu vínculo local (mLocal),
    // e o novo lembrete válido é importado com sucesso!
    final previaManter = await backupDest.prever(conteudo, substituir: false);
    expect(previaManter.bloqueada, isFalse);

    final resumoManter = await backupDest.restaurar(
      conteudo,
      substituir: false,
    );
    expect(resumoManter.bloqueada, isFalse);

    final mantido = await lDest.buscarPorId(lLocal);
    expect(mantido, isNotNull);
    expect(mantido!.manutencaoOrigemId, mLocal);
    expect(mantido.lembreteOrigemId, isNull);
    expect(await lDest.buscarPorId('lem-novo-valido'), isNotNull);
  });
}
