import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/backup/dados/backup_local.dart';
import 'package:meus_veiculos/funcionalidades/lembretes/dados/lembretes_locais.dart';
import 'package:meus_veiculos/funcionalidades/lembretes/dados/notificacoes_lembretes.dart';
import 'package:meus_veiculos/funcionalidades/lembretes/dominio/lembretes.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/manutencoes_locais.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/registros_locais.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/manutencoes.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/registros.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo_repositorio.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart';

class _AgendadorGravador implements AgendadorNotificacoes {
  final agendadas = <int, DateTime>{};
  final exibidas = <({int id, String titulo, String corpo})>[];
  int reconciliacoes = 0;

  @override
  Future<void> inicializar() async {}

  @override
  Future<bool> solicitarPermissao() async => true;

  @override
  Future<void> agendar({
    required int id,
    required String titulo,
    required String corpo,
    required DateTime quando,
    String? fusoIana,
    String? payload,
  }) async {
    agendadas[id] = quando;
  }

  @override
  Future<void> exibirAgora({
    required int id,
    required String titulo,
    required String corpo,
    String? payload,
  }) async {
    exibidas.add((id: id, titulo: titulo, corpo: corpo));
  }

  @override
  Future<void> cancelar(int id) async {
    agendadas.remove(id);
  }

  @override
  Future<void> cancelarTodas() async {
    reconciliacoes++;
    agendadas.clear();
  }
}

void main() {
  late BancoLocal banco;
  late VeiculoRepositorioLocal veiculos;
  late RegistrosLocais registros;
  late ManutencoesLocais manutencoes;
  late LembretesLocais lembretes;
  late _AgendadorGravador agendador;
  late ServicoNotificacoesLembretes servico;
  late String veiculoId;
  final agora = DateTime(2026, 12, 22, 12, 0);

  setUp(() async {
    banco = BancoLocal.comExecutor(NativeDatabase.memory());
    veiculos = VeiculoRepositorioLocal(banco);
    agendador = _AgendadorGravador();
    late ServicoNotificacoesLembretes servicoRef;
    registros = RegistrosLocais(
      veiculos,
      agora: () => agora,
      aoMudarOdometro: (id) => servicoRef.reavaliarPorOdometro(id),
    );
    lembretes = LembretesLocais(registros);
    servico = ServicoNotificacoesLembretes(
      lembretes,
      agendador,
      agora: () => agora,
    );
    servicoRef = servico;
    manutencoes = ManutencoesLocais(registros);
    veiculoId = await veiculos.cadastrar(
      CadastroVeiculo(
        apelido: 'Carro',
        marca: 'Fiat',
        modelo: 'Pulse',
        ano: 2024,
        placaNormalizada: 'ABC1D23',
        odometroInicialKm: 10000,
        dataLeituraInicial: DateTime(2026, 12, 20),
        combustiveis: {Combustivel.gasolinaComum},
      ),
    );
  });

  tearDown(() => banco.close());

  test('leitura avulsa, abastecimento e manutenção disparam reavaliação por km', () async {
    await lembretes.salvar(
      veiculoId,
      DadosLembrete(
        titulo: 'Rodízio',
        odometroAlvoKm: 11000,
        antecedenciaKm: 200,
      ),
    );

    // Leitura avulsa coloca na faixa de antecedência (10.850 km -> faltam 150 km).
    await registros.registrarLeitura(
      veiculoId,
      km: 10850,
      dataHora: DateTime(2026, 12, 22, 9),
    );
    expect(agendador.exibidas, hasLength(1));
    expect(agendador.exibidas.single.titulo, 'Rodízio');

    // Novo lembrete de óleo atingido via abastecimento (11.100 km -> vencido em ambos).
    await lembretes.salvar(
      veiculoId,
      DadosLembrete(
        titulo: 'Óleo',
        odometroAlvoKm: 11100,
        antecedenciaKm: 100,
      ),
    );
    final abastId = await registros.salvarAbastecimento(
      veiculoId,
      DadosAbastecimento(
        dataHora: DateTime(2026, 12, 22, 10),
        km: 11100,
        combustivel: Combustivel.gasolinaComum,
        quantidadeMilesimos: 30000,
        precoMilesimos: 6000,
        totalCentavos: 18000,
        tanqueCheio: true,
      ),
    );
    expect(agendador.exibidas, hasLength(3)); // Rodízio vencido + Óleo vencido

    // Exclusão e desfazer de abastecimento não falham e reavaliam sem duplicar.
    await registros.excluirAbastecimento(abastId);
    await registros.desfazerExclusao(abastId);
    expect(agendador.exibidas, hasLength(3));

    // Manutenção dispara reavaliação para novo lembrete.
    await lembretes.salvar(
      veiculoId,
      DadosLembrete(
        titulo: 'Filtro de ar',
        odometroAlvoKm: 11500,
        antecedenciaKm: 200,
      ),
    );
    final manId = await manutencoes.salvar(
      veiculoId,
      DadosManutencao(
        dataHora: DateTime(2026, 12, 22, 11),
        km: 11350,
        tipo: TipoManutencao.preventiva,
        categoria: CategoriaManutencao.filtros,
        totalCentavos: 12000,
      ),
    );
    expect(agendador.exibidas, hasLength(4));
    expect(agendador.exibidas.last.titulo, 'Filtro de ar');

    await manutencoes.excluir(manId);
    await manutencoes.desfazerExclusao(manId);
    expect(agendador.exibidas, hasLength(4));
  });

  test('restauração de backup reconcilia notificações dos lembretes restaurados', () async {
    await lembretes.salvar(
      veiculoId,
      DadosLembrete(
        titulo: 'IPVA',
        dataAlvo: DateTime(2027, 1, 20),
        antecedenciaDias: 7,
      ),
    );
    final exportado = await BackupLocal(veiculos).exportar();

    final bancoDestino = BancoLocal.comExecutor(NativeDatabase.memory());
    addTearDown(bancoDestino.close);
    final repoDestino = VeiculoRepositorioLocal(bancoDestino);
    final regDestino = RegistrosLocais(repoDestino, agora: () => agora);
    final agDestino = _AgendadorGravador();
    final servDestino = ServicoNotificacoesLembretes(
      LembretesLocais(regDestino),
      agDestino,
      agora: () => agora,
    );
    final backupDestino = BackupLocal(
      repoDestino,
      aoRestaurar: servDestino.reconciliarTodas,
    );

    await backupDestino.restaurar(backupDestino.ler(exportado.bytes));
    // Reconciliação individual sem cancelAll indiscriminado.
    expect(agDestino.reconciliacoes, 0);
    expect(agDestino.agendadas, hasLength(2));
  });

  test('odometroAtual (LIMIT 1) respeita ordenação canônica e isolamento por conta e veículo', () async {
    final outroVeiculo = await veiculos.cadastrar(
      CadastroVeiculo(
        apelido: 'Outro',
        marca: 'Fiat',
        modelo: 'Cronos',
        ano: 2023,
        placaNormalizada: 'ZZZ9Z99',
        odometroInicialKm: 50000,
        dataLeituraInicial: DateTime(2026, 12, 20),
      ),
    );
    await registros.registrarLeitura(
      veiculoId,
      km: 12000,
      dataHora: DateTime(2026, 12, 21, 10),
    );
    await registros.registrarLeitura(
      veiculoId,
      km: 12500,
      dataHora: DateTime(2026, 12, 22, 9),
    );
    // Outra conta no mesmo banco com odômetro maior não interfere.
    final outraConta = VeiculoRepositorioLocal(
      banco,
      issuer: 'https://id.exemplo',
      subject: 'outra',
    );
    final regOutra = RegistrosLocais(outraConta, agora: () => agora);
    final vOutra = await outraConta.cadastrar(
      CadastroVeiculo(
        apelido: 'Alheio',
        marca: 'VW',
        modelo: 'Polo',
        ano: 2022,
        placaNormalizada: 'YYY8Y88',
        odometroInicialKm: 99000,
        dataLeituraInicial: DateTime(2026, 12, 22),
      ),
    );

    expect(await registros.odometroAtual(veiculoId), 12500);
    expect(await registros.odometroAtual(outroVeiculo), 50000);
    expect(await registros.odometroAtual(vOutra), isNull);
    expect(await regOutra.odometroAtual(vOutra), 99000);
    expect(await regOutra.odometroAtual(veiculoId), isNull);
  });
}
