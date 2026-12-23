import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/backup/dados/backup_local.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/manutencoes_locais.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/registros_locais.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/manutencoes.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart'
    hide Veiculo;

import 'veiculos/registros_test.dart' show bancoVazio, flex;

Uint8List bytes(Object json) =>
    Uint8List.fromList(utf8.encode(jsonEncode(json)));

DadosManutencao servico(int km, {int total = 20000}) => DadosManutencao(
  dataHora: DateTime.now(),
  km: km,
  tipo: TipoManutencao.preventiva,
  categoria: CategoriaManutencao.oleo,
  totalCentavos: total,
  pecasCentavos: 12000,
  maoDeObraCentavos: 8000,
  oficina: 'Oficina do Zé',
);

void main() {
  late BancoLocal banco;
  late VeiculoRepositorioLocal veiculos;
  late ManutencoesLocais manutencoes;
  late BackupLocal backup;
  late String carro;

  setUp(() async {
    banco = bancoVazio();
    veiculos = VeiculoRepositorioLocal(banco);
    manutencoes = ManutencoesLocais(RegistrosLocais(veiculos));
    backup = BackupLocal(veiculos);
    carro = await veiculos.cadastrar(flex());
    await RegistrosLocais(veiculos)
        .ajustarDataLeituraInicial(carro, DateTime(2026, 11, 1));
  });
  tearDown(() => banco.close());

  Future<Map<String, dynamic>> exportado() async =>
      jsonDecode(utf8.decode((await backup.exportar()).bytes))
          as Map<String, dynamic>;

  test('ida e volta preserva manutenções, centavos e leituras', () async {
    final id = await manutencoes.salvar(carro, servico(10500));
    final excluida = await manutencoes.salvar(carro, servico(10600));
    await manutencoes.excluir(excluida);
    final arquivo = (await backup.exportar()).bytes;
    expect((await exportado())['versao'], versaoBackup);

    final outro = bancoVazio();
    addTearDown(outro.close);
    final repo = VeiculoRepositorioLocal(outro);
    await BackupLocal(repo).restaurar(BackupLocal(repo).ler(arquivo));
    final lista = ManutencoesLocais(RegistrosLocais(repo));
    final m = (await lista.listar(carro)).single;
    expect(m.id, id);
    expect(m.km, 10500);
    expect(m.totalCentavos, 20000);
    expect(m.pecasCentavos, 12000);
    expect(m.oficina, 'Oficina do Zé');
    await lista.desfazerExclusao(excluida);
    expect(await lista.listar(carro), hasLength(2));
  });

  test('backup formato 2 da 1.3.1 restaura sem manutenções', () async {
    await manutencoes.salvar(carro, servico(10500));
    final j = await exportado();
    j['versao'] = 2;
    j
      ..remove('manutencoes')
      ..remove('categoriasFinanceiras')
      ..remove('despesas')
      ..remove('receitas');
    j['leituras'] = [
      for (final l in j['leituras'] as List)
        if ((l as Map)['origem'] != 'manutencao') l..remove('manutencaoId'),
    ];
    final conteudo = backup.ler(bytes(j));
    expect(conteudo.manutencoes, isEmpty);
    await backup.restaurar(conteudo, substituir: true);
    expect(await manutencoes.listar(carro), hasLength(1));
  });

  test('arquivos inválidos são recusados sem alterar o banco', () async {
    await manutencoes.salvar(carro, servico(10500));
    final base = await exportado();
    Map<String, dynamic> copia() =>
        jsonDecode(jsonEncode(base)) as Map<String, dynamic>;
    final mudancas = <String, void Function(Map<String, dynamic>)>{
      'veículo inexistente': (j) =>
          ((j['manutencoes'] as List).single as Map)['veiculoId'] = 'x',
      'valor negativo': (j) =>
          ((j['manutencoes'] as List).single as Map)['totalCentavos'] = -1,
      'peças negativas': (j) =>
          ((j['manutencoes'] as List).single as Map)['pecasCentavos'] = -1,
      'tipo desconhecido': (j) =>
          ((j['manutencoes'] as List).single as Map)['tipo'] = 'x',
      'categoria desconhecida': (j) =>
          ((j['manutencoes'] as List).single as Map)['categoria'] = 'x',
      'leitura aponta para manutenção inexistente': (j) {
        for (final l in j['leituras'] as List) {
          if ((l as Map)['origem'] == 'manutencao') l['manutencaoId'] = 'x';
        }
      },
      'versão futura': (j) => j['versao'] = versaoBackup + 1,
    };
    for (final MapEntry(:key, :value) in mudancas.entries) {
      final j = copia();
      value(j);
      expect(
        () => backup.ler(bytes(j)),
        throwsA(isA<BackupInvalido>()),
        reason: key,
      );
    }
    expect(await manutencoes.listar(carro), hasLength(1));
  });

  test(
    'manutenção que contraria o histórico bloqueia a restauração inteira',
    () async {
      final antes = (await backup.exportar()).bytes;
      await manutencoes.salvar(carro, servico(10500));
      final completo = (await backup.exportar()).bytes;

      final outro = bancoVazio();
      addTearDown(outro.close);
      final repo = VeiculoRepositorioLocal(outro);
      final registros = RegistrosLocais(repo);
      final restore = BackupLocal(repo);
      await restore.restaurar(restore.ler(antes));
      await registros.ajustarDataLeituraInicial(
        carro,
        DateTime.now().subtract(const Duration(hours: 3)),
      );
      await registros.registrarLeitura(
        carro,
        km: 11000,
        dataHora: DateTime.now().subtract(const Duration(hours: 1)),
      );
      final antesLeituras = (await registros.listarLeituras(carro)).length;
      await expectLater(
        restore.restaurar(restore.ler(completo)),
        throwsA(isA<RestauracaoBloqueada>()),
      );
      expect(await ManutencoesLocais(registros).listar(carro), isEmpty);
      expect((await registros.listarLeituras(carro)).length, antesLeituras);
      expect(
        (await registros.listarLeituras(carro))
            .where((l) => l.origem.name == 'manutencao'),
        isEmpty,
      );
    },
  );
}
