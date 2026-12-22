import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/lembretes/dados/lembretes_locais.dart';
import 'package:meus_veiculos/funcionalidades/lembretes/dados/notificacoes_lembretes.dart';
import 'package:meus_veiculos/funcionalidades/lembretes/dominio/lembretes.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/registros_locais.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo_repositorio.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart';

class _NotificacaoAgendada {
  _NotificacaoAgendada({
    required this.id,
    required this.titulo,
    required this.corpo,
    required this.quando,
    this.payload,
  });

  final int id;
  final String titulo;
  final String corpo;
  final DateTime? quando;
  final String? payload;
}

class _AgendadorFake implements AgendadorNotificacoes {
  final agendadas = <int, _NotificacaoAgendada>{};
  final exibidas = <_NotificacaoAgendada>[];
  final canceladas = <int>[];
  bool falhar = false;
  bool permissao = true;
  int cancelAllChamadas = 0;

  @override
  Future<void> inicializar() async {
    if (falhar) throw StateError('erro simulado');
  }

  @override
  Future<bool> solicitarPermissao() async {
    if (falhar) throw StateError('erro simulado');
    return permissao;
  }

  @override
  Future<void> agendar({
    required int id,
    required String titulo,
    required String corpo,
    required DateTime quando,
    String? payload,
  }) async {
    if (falhar) throw StateError('erro simulado');
    agendadas[id] = _NotificacaoAgendada(
      id: id,
      titulo: titulo,
      corpo: corpo,
      quando: quando,
      payload: payload,
    );
  }

  @override
  Future<void> exibirAgora({
    required int id,
    required String titulo,
    required String corpo,
    String? payload,
  }) async {
    if (falhar) throw StateError('erro simulado');
    exibidas.add(
      _NotificacaoAgendada(
        id: id,
        titulo: titulo,
        corpo: corpo,
        quando: null,
        payload: payload,
      ),
    );
  }

  @override
  Future<void> cancelar(int id) async {
    if (falhar) throw StateError('erro simulado');
    canceladas.add(id);
    agendadas.remove(id);
  }

  @override
  Future<void> cancelarTodas() async {
    if (falhar) throw StateError('erro simulado');
    cancelAllChamadas++;
    agendadas.clear();
  }
}

void main() {
  late BancoLocal banco;
  late VeiculoRepositorioLocal veiculos;
  late RegistrosLocais registros;
  late LembretesLocais lembretes;
  late _AgendadorFake agendador;
  late ServicoNotificacoesLembretes servico;
  late String veiculoId;
  var relogio = DateTime(2026, 12, 22, 7, 0);

  setUp(() async {
    relogio = DateTime(2026, 12, 22, 7, 0);
    banco = BancoLocal.comExecutor(NativeDatabase.memory());
    veiculos = VeiculoRepositorioLocal(banco);
    registros = RegistrosLocais(veiculos, agora: () => relogio);
    lembretes = LembretesLocais(registros);
    agendador = _AgendadorFake();
    servico = ServicoNotificacoesLembretes(
      lembretes,
      agendador,
      agora: () => relogio,
    );
    veiculoId = await veiculos.cadastrar(
      CadastroVeiculo(
        apelido: 'Pulse',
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

  test('agenda antecedência e vencimento no horário editável e cancela ao concluir/excluir', () async {
    final id = await lembretes.salvar(
      veiculoId,
      DadosLembrete(
        titulo: 'IPVA',
        dataAlvo: DateTime(2027, 1, 15),
        horaNotificacaoMinutos: 9 * 60 + 30,
        antecedenciaDias: 5,
      ),
    );
    final salvo = (await lembretes.buscarPorId(id))!;

    await servico.agendarParaLembrete(salvo, nomeVeiculo: 'Pulse');
    expect(agendador.agendadas, hasLength(2));

    final idProx = idNotificacaoLembrete(id, vencido: false);
    final idVenc = idNotificacaoLembrete(id, vencido: true);
    expect(agendador.agendadas[idProx]!.quando, DateTime(2027, 1, 10, 9, 30));
    expect(agendador.agendadas[idVenc]!.quando, DateTime(2027, 1, 15, 9, 30));

    await servico.cancelarParaLembrete(id);
    expect(agendador.agendadas, isEmpty);
  });

  test('dispara notificação imediata por km ao entrar em próximo e vencido sem duplicidade', () async {
    await lembretes.salvar(
      veiculoId,
      DadosLembrete(
        titulo: 'Troca de óleo',
        odometroAlvoKm: 21000,
        antecedenciaKm: 200,
      ),
    );

    // Ainda em dia (20.000 km < 20.800 km): nada dispara.
    await servico.reavaliarPorOdometro(veiculoId, nomeVeiculo: 'Pulse');
    expect(agendador.exibidas, isEmpty);

    // Atinge faixa de antecedência (20.850 km): dispara 1 vez.
    await registros.registrarLeitura(
      veiculoId,
      km: 20850,
      dataHora: DateTime(2026, 12, 22, 6, 30),
    );
    await servico.reavaliarPorOdometro(veiculoId, nomeVeiculo: 'Pulse');
    expect(agendador.exibidas, hasLength(1));
    expect(agendador.exibidas.single.corpo, contains('150 km'));

    // Segunda reavaliação na mesma faixa não duplica.
    await servico.reavaliarPorOdometro(veiculoId, nomeVeiculo: 'Pulse');
    expect(agendador.exibidas, hasLength(1));

    // Atinge vencimento (21.050 km): dispara vencido 1 vez.
    await registros.registrarLeitura(
      veiculoId,
      km: 21050,
      dataHora: DateTime(2026, 12, 22, 6, 45),
    );
    await servico.reavaliarPorOdometro(veiculoId, nomeVeiculo: 'Pulse');
    expect(agendador.exibidas, hasLength(2));
    expect(agendador.exibidas.last.corpo, contains('Ultrapassou'));

    // Repetição não duplica.
    await servico.reavaliarPorOdometro(veiculoId, nomeVeiculo: 'Pulse');
    expect(agendador.exibidas, hasLength(2));
  });

  test('reconciliarTodas reagenda ativos e tolera permissão negada ou falhas do agendador', () async {
    await lembretes.salvar(
      veiculoId,
      DadosLembrete(
        titulo: 'Licenciamento',
        dataAlvo: DateTime(2027, 3, 1),
        antecedenciaDias: 7,
      ),
    );

    await servico.reconciliarTodas();
    expect(agendador.cancelAllChamadas, 1);
    expect(agendador.agendadas, hasLength(2));

    // Falha no agendador não propaga exceção.
    agendador.falhar = true;
    expect(await servico.inicializar(solicitarPermissao: true), isFalse);
    await servico.reconciliarTodas();
    await servico.reavaliarPorOdometro(veiculoId);
  });
}
