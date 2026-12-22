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

  test('exporta formato 4 e restaura lembretes ativos, concluídos e vínculos', () async {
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
    final json = jsonDecode(utf8.decode(exportado.bytes)) as Map<String, dynamic>;
    expect(json['versao'], 4);
    expect((json['lembretes'] as List).length, 2);

    final repoDestino = VeiculoRepositorioLocal(bancoDestino);
    final backupDestino = BackupLocal(repoDestino);
    final conteudo = backupDestino.ler(exportado.bytes);
    expect(conteudo.versao, 4);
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
  });

  test('aceita backup formato 3 retrocompatível e recusa versão 5', () async {
    final veiculos = VeiculoRepositorioLocal(bancoOrigem);
    await cadastrarCarro(veiculos);
    final exportado = await BackupLocal(veiculos).exportar();
    final mapa = jsonDecode(utf8.decode(exportado.bytes)) as Map<String, dynamic>;
    mapa['versao'] = 3;
    mapa.remove('lembretes');
    final bytesV3 = Uint8List.fromList(utf8.encode(jsonEncode(mapa)));

    final backupDestino = BackupLocal(VeiculoRepositorioLocal(bancoDestino));
    final conteudoV3 = backupDestino.ler(bytesV3);
    expect(conteudoV3.versao, 3);
    expect(conteudoV3.lembretes, isEmpty);
    final resumo = await backupDestino.restaurar(conteudoV3);
    expect(resumo.adicionados, 1);

    mapa['versao'] = 5;
    final bytesV5 = Uint8List.fromList(utf8.encode(jsonEncode(mapa)));
    expect(() => backupDestino.ler(bytesV5), throwsA(isA<BackupInvalido>()));
  });

  test('política D-R1 recusa arquivo com lembrete inválido', () async {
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

    Uint8List alterarLembrete(void Function(Map<String, dynamic> l, List lembretes) mutar) {
      final mapa = jsonDecode(utf8.decode(baseBytes)) as Map<String, dynamic>;
      final lista = mapa['lembretes'] as List;
      mutar(lista.first as Map<String, dynamic>, lista);
      return Uint8List.fromList(utf8.encode(jsonEncode(mapa)));
    }

    // Veículo inexistente.
    expect(
      () => backupDestino.ler(alterarLembrete((l, _) => l['veiculoId'] = 'inexistente')),
      throwsA(isA<BackupInvalido>()),
    );
    // Sem critério de data nem odômetro.
    expect(
      () => backupDestino.ler(
        alterarLembrete((l, _) {
          l['dataAlvo'] = null;
          l['odometroAlvoKm'] = null;
        }),
      ),
      throwsA(isA<BackupInvalido>()),
    );
    // Horário fora da faixa 0..1439.
    expect(
      () => backupDestino.ler(alterarLembrete((l, _) => l['horaNotificacaoMinutos'] = 1440)),
      throwsA(isA<BackupInvalido>()),
    );
    // Antecedência negativa/zero.
    expect(
      () => backupDestino.ler(alterarLembrete((l, _) => l['antecedenciaDias'] = 0)),
      throwsA(isA<BackupInvalido>()),
    );
    // Manutenção vinculada de outro veículo.
    expect(
      () => backupDestino.ler(alterarLembrete((l, _) => l['manutencaoOrigemId'] = m2)),
      throwsA(isA<BackupInvalido>()),
    );
    // Sucessor duplicado no arquivo.
    expect(
      () => backupDestino.ler(
        alterarLembrete((l, lista) {
          final copia1 = Map<String, dynamic>.from(l)
            ..['id'] = 'suc-1'
            ..['lembreteOrigemId'] = l['id'];
          final copia2 = Map<String, dynamic>.from(l)
            ..['id'] = 'suc-2'
            ..['lembreteOrigemId'] = l['id'];
          lista.addAll([copia1, copia2]);
        }),
      ),
      throwsA(isA<BackupInvalido>()),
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
    await bancoDestino.into(bancoDestino.lembretes).insert(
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
}
