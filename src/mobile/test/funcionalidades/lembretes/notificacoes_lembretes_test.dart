import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/lembretes/dados/lembretes_locais.dart';
import 'package:meus_veiculos/funcionalidades/lembretes/dados/notificacoes_lembretes.dart';
import 'package:meus_veiculos/funcionalidades/lembretes/dominio/lembretes.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/registros_locais.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo_repositorio.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart';
import 'package:meus_veiculos/nucleo/identidade/armazenamento_tokens.dart';
import 'package:meus_veiculos/nucleo/identidade/configuracao_ambiente.dart';
import 'package:meus_veiculos/nucleo/identidade/servico_sessao.dart';

class _NotificacaoAgendada {
  _NotificacaoAgendada({
    required this.id,
    required this.titulo,
    required this.corpo,
    required this.quando,
    this.fusoIana,
    this.payload,
  });

  final int id;
  final String titulo;
  final String corpo;
  final DateTime? quando;
  final String? fusoIana;
  final String? payload;
}

class _ProvedorFusoFake implements ProvedorFusoHorario {
  _ProvedorFusoFake(this.fuso);

  String? fuso;
  void Function()? _listener;

  @override
  Future<String?> obterFusoIana() async => fuso;

  @override
  void aoMudarFusoOuRelogio(void Function()? callback) {
    _listener = callback;
  }

  void simularMudanca(String novoFuso) {
    fuso = novoFuso;
    _listener?.call();
  }
}

class _AgendadorFake implements AgendadorNotificacoes {
  final agendadas = <int, _NotificacaoAgendada>{};
  final entregues = <int, _NotificacaoAgendada>{};
  final exibidas = <_NotificacaoAgendada>[];
  final canceladas = <int>[];
  bool falhar = false;
  bool falharCancelarIndividual = false;
  bool falharCancelarTodas = false;
  bool permissao = true;
  int cancelAllChamadas = 0;
  int agendarChamadas = 0;
  Future<void> Function()? antesDeAgendar;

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
    String? fusoIana,
    String? payload,
  }) async {
    if (antesDeAgendar != null) await antesDeAgendar!();
    if (falhar) throw StateError('erro simulado');
    agendarChamadas++;
    agendadas[id] = _NotificacaoAgendada(
      id: id,
      titulo: titulo,
      corpo: corpo,
      quando: quando,
      fusoIana: fusoIana,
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
    final notif = _NotificacaoAgendada(
      id: id,
      titulo: titulo,
      corpo: corpo,
      quando: null,
      payload: payload,
    );
    exibidas.add(notif);
    entregues[id] = notif;
  }

  @override
  Future<void> cancelar(int id) async {
    if (falhar || falharCancelarIndividual) {
      throw StateError('erro simulado ao cancelar');
    }
    canceladas.add(id);
    agendadas.remove(id);
    entregues.remove(id);
  }

  @override
  Future<void> cancelarTodas() async {
    if (falhar || falharCancelarTodas) {
      throw StateError('erro simulado ao cancelarTodas');
    }
    cancelAllChamadas++;
    agendadas.clear();
    entregues.clear();
  }
}

class _ArmazenamentoMemoria implements ArmazenamentoTokens {
  String? accessToken = 'tok-valido';
  String? refreshToken = 'ref-valido';
  String? idToken;
  DateTimeOffset? expiracao = DateTimeOffset(
    DateTime.now().toUtc().add(const Duration(hours: 1)),
    Duration.zero,
  );
  (String, String)? identidade = (
    ConfiguracaoAmbiente.desenvolvimento.issuer,
    'usr-1',
  );
  bool limpo = false;

  @override
  Future<void> adiarVinculo(String issuer, String subject) async {}

  @override
  Future<String?> lerAccessToken() async => accessToken;

  @override
  Future<String?> lerEmail() async => null;

  @override
  Future<DateTimeOffset?> lerExpiracao() async => expiracao;

  @override
  Future<(String, String)?> lerIdentidade() async => identidade;

  @override
  Future<String?> lerIdToken() async => idToken;

  @override
  Future<String?> lerRefreshToken() async => refreshToken;

  @override
  Future<void> limpar() async {
    limpo = true;
    accessToken = null;
    refreshToken = null;
    idToken = null;
    expiracao = null;
    identidade = null;
  }

  @override
  Future<void> salvar({
    required String accessToken,
    String? refreshToken,
    String? idToken,
    DateTimeOffset? expiracao,
    String? email,
    String? issuer,
    String? subject,
  }) async {
    this.accessToken = accessToken;
    this.refreshToken = refreshToken;
    this.idToken = idToken;
    this.expiracao = expiracao;
    if (issuer != null && subject != null) {
      identidade = (issuer, subject);
    }
  }

  @override
  Future<bool> vinculoAdiado(String issuer, String subject) async => false;
}

void main() {
  late BancoLocal banco;
  late VeiculoRepositorioLocal veiculos;
  late RegistrosLocais registros;
  late LembretesLocais lembretes;
  late _AgendadorFake agendador;
  late _ProvedorFusoFake fuso;
  late CoordenadorSessaoNotificacoes coordenador;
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
    fuso = _ProvedorFusoFake('America/Sao_Paulo');
    coordenador = CoordenadorSessaoNotificacoes();
    servico = ServicoNotificacoesLembretes(
      lembretes,
      agendador,
      agora: () => relogio,
      fusoHorario: fuso,
      coordenador: coordenador,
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

  test('aloca IDs persistentes únicos diferenciando conta, lembrete, critério e estágio', () async {
    final id1 = await lembretes.salvar(
      veiculoId,
      DadosLembrete(
        titulo: 'IPVA',
        dataAlvo: DateTime(2027, 1, 15),
        horaNotificacaoMinutos: 9 * 60 + 30,
        antecedenciaDias: 5,
      ),
    );
    final salvo = (await lembretes.buscarPorId(id1))!;

    await servico.agendarParaLembrete(salvo, nomeVeiculo: 'Pulse');
    expect(agendador.agendadas, hasLength(2));

    final alocacoes = await banco.select(banco.notificacoesLembretes).get();
    expect(alocacoes, hasLength(2));
    expect(alocacoes.map((a) => a.id).toSet(), hasLength(2));
    expect(alocacoes.every((a) => a.id > 0), isTrue);
    expect(alocacoes.map((a) => a.estagio).toSet(), {'proximo', 'vencido'});
    expect(alocacoes.every((a) => a.criterio == 'data'), isTrue);
    expect(alocacoes.every((a) => a.fusoHorario == 'America/Sao_Paulo'), isTrue);

    final idProx = alocacoes.firstWhere((a) => a.estagio == 'proximo').id;
    final idVenc = alocacoes.firstWhere((a) => a.estagio == 'vencido').id;
    expect(agendador.agendadas[idProx]!.quando, DateTime(2027, 1, 10, 9, 30));
    expect(agendador.agendadas[idVenc]!.quando, DateTime(2027, 1, 15, 9, 30));

    await servico.cancelarParaLembrete(id1);
    expect(agendador.agendadas, isEmpty);
    expect(await banco.select(banco.notificacoesLembretes).get(), isEmpty);
  });

  test('primeiro critério atingido prevalece para cada estágio sem duplicar notificações', () async {
    final id = await lembretes.salvar(
      veiculoId,
      DadosLembrete(
        titulo: 'Troca de óleo',
        dataAlvo: DateTime(2027, 2, 15),
        antecedenciaDias: 7,
        odometroAlvoKm: 21000,
        antecedenciaKm: 200,
      ),
    );
    final salvo = (await lembretes.buscarPorId(id))!;
    await servico.agendarParaLembrete(salvo, nomeVeiculo: 'Pulse');
    expect(agendador.agendadas, hasLength(2));

    // Odômetro atinge 'proximo' (20.850 km) antes da data: dispara imediata por km
    // e cancela o agendamento futuro de antecedência por data, mantendo vencimento por data.
    await registros.registrarLeitura(
      veiculoId,
      km: 20850,
      dataHora: DateTime(2026, 12, 22, 6, 30),
    );
    await servico.reavaliarPorOdometro(veiculoId, nomeVeiculo: 'Pulse');
    expect(agendador.exibidas, hasLength(1));
    expect(agendador.agendadas, hasLength(1));
    expect(agendador.agendadas.values.single.corpo, 'Lembrete vence hoje.');

    // Reconciliação não reagenda 'proximo' por data e preserva a entregue por odômetro.
    await servico.reconciliarTodas();
    expect(agendador.cancelAllChamadas, 0);
    expect(agendador.agendadas, hasLength(1));
    expect(agendador.entregues, hasLength(1));

    // Odômetro atinge 'vencido' (21.050 km) antes da data: dispara imediata por km
    // e cancela o agendamento futuro de vencimento por data.
    await registros.registrarLeitura(
      veiculoId,
      km: 21050,
      dataHora: DateTime(2026, 12, 22, 6, 45),
    );
    await servico.reavaliarPorOdometro(veiculoId, nomeVeiculo: 'Pulse');
    expect(agendador.exibidas, hasLength(2));
    expect(agendador.agendadas, isEmpty);
  });

  test('quando data atinge estágio primeiro, odômetro não dispara duplicata', () async {
    relogio = DateTime(2027, 2, 10, 9, 0); // dentro da antecedência de 7 dias de 15/02
    await lembretes.salvar(
      veiculoId,
      DadosLembrete(
        titulo: 'Revisão',
        dataAlvo: DateTime(2027, 2, 15),
        antecedenciaDias: 7,
        horaNotificacaoMinutos: 8 * 60,
        odometroAlvoKm: 21000,
        antecedenciaKm: 200,
      ),
    );

    await registros.registrarLeitura(
      veiculoId,
      km: 20850,
      dataHora: DateTime(2027, 2, 10, 8, 30),
    );
    await servico.reavaliarPorOdometro(veiculoId, nomeVeiculo: 'Pulse');
    expect(agendador.exibidas, isEmpty);
  });

  test('reconciliarTodas reconcilia individualmente sem cancelAll, preserva entregues pertinentes e reagenda em mudança de fuso', () async {
    final id = await lembretes.salvar(
      veiculoId,
      DadosLembrete(
        titulo: 'Licenciamento',
        dataAlvo: DateTime(2027, 3, 1),
        antecedenciaDias: 7,
      ),
    );

    await servico.reconciliarTodas();
    expect(agendador.cancelAllChamadas, 0);
    expect(agendador.agendadas, hasLength(2));
    final chamadasIniciais = agendador.agendarChamadas;

    // Segunda reconciliação sem mudanças: não cancela nem reagenda.
    await servico.reconciliarTodas();
    expect(agendador.cancelAllChamadas, 0);
    expect(agendador.agendarChamadas, chamadasIniciais);

    // Mudança de fuso IANA real (America/Sao_Paulo -> America/New_York):
    // reagenda individualmente com o novo fuso, sem cancelAll.
    fuso.fuso = 'America/New_York';
    await servico.reconciliarTodas();
    expect(agendador.cancelAllChamadas, 0);
    expect(agendador.agendarChamadas, chamadasIniciais + 2);
    expect(
      agendador.agendadas.values.every((n) => n.fusoIana == 'America/New_York'),
      isTrue,
    );

    // Ao excluir o lembrete, a reconciliação cancela individualmente as obsoletas.
    await lembretes.excluir(id);
    await servico.reconciliarTodas();
    expect(agendador.cancelAllChamadas, 0);
    expect(agendador.agendadas, isEmpty);
  });

  test('resolverLocalizacaoFuso usa identificador IANA real e suporta aliases', () {
    expect(resolverLocalizacaoFuso('America/New_York').name, 'America/New_York');
    expect(resolverLocalizacaoFuso('Europe/Lisbon').name, 'Europe/Lisbon');
    expect(resolverLocalizacaoFuso('America/Manaus').name, 'America/Manaus');
    expect(resolverLocalizacaoFuso('Brazil/East').name, 'America/Sao_Paulo');
    expect(resolverLocalizacaoFuso('UTC').name, 'UTC');
  });

  test('logout e troca de conta cancelam agendadas e entregues da conta anterior', () async {
    final repoA = VeiculoRepositorioLocal(
      banco,
      issuer: 'https://id.exemplo',
      subject: 'conta-a',
    );
    final regA = RegistrosLocais(repoA, agora: () => relogio);
    final lembA = LembretesLocais(regA);
    final servA = ServicoNotificacoesLembretes(
      lembA,
      agendador,
      agora: () => relogio,
      fusoHorario: fuso,
      coordenador: coordenador,
    );
    final vA = await repoA.cadastrar(
      CadastroVeiculo(
        apelido: 'Carro A',
        marca: 'Fiat',
        modelo: 'Pulse',
        ano: 2024,
        placaNormalizada: 'AAA1A11',
        odometroInicialKm: 20850,
        dataLeituraInicial: DateTime(2026, 12, 20),
      ),
    );
    await lembA.salvar(
      vA,
      DadosLembrete(
        titulo: 'Segredo A',
        dataAlvo: DateTime(2027, 4, 1),
        odometroAlvoKm: 21000,
        antecedenciaKm: 200,
      ),
    );

    coordenador.ativarEscopo(servA.escopoConta);
    await servA.reconciliarTodas();
    // 1 agendada (data vencimento) + 1 entregue imediata (odômetro próximo).
    expect(agendador.agendadas, hasLength(1));
    expect(agendador.entregues, hasLength(1));

    // Troca de conta A -> conta B.
    final repoB = VeiculoRepositorioLocal(
      banco,
      issuer: 'https://id.exemplo',
      subject: 'conta-b',
    );
    final regB = RegistrosLocais(repoB, agora: () => relogio);
    final lembB = LembretesLocais(regB);
    final servB = ServicoNotificacoesLembretes(
      lembB,
      agendador,
      agora: () => relogio,
      fusoHorario: fuso,
      coordenador: coordenador,
    );
    final vB = await repoB.cadastrar(
      CadastroVeiculo(
        apelido: 'Carro B',
        marca: 'Fiat',
        modelo: 'Argo',
        ano: 2023,
        odometroInicialKm: 10000,
        placaNormalizada: 'BBB2B22',
      ),
    );
    await lembB.salvar(
      vB,
      DadosLembrete(titulo: 'Aviso B', dataAlvo: DateTime(2027, 5, 1)),
    );

    final resultado = await servA.encerrarSessao(
      proximoEscopo: servB.escopoConta,
    );
    expect(resultado, ResultadoLimpezaNotificacoes.limpo);
    expect(agendador.agendadas, isEmpty);
    expect(agendador.entregues, isEmpty);

    await servB.reconciliarTodas();
    expect(agendador.agendadas, hasLength(1));
    expect(agendador.agendadas.values.single.titulo, contains('Aviso B'));
  });

  test('concorrência: logout durante agendamento em andamento impede recriação após saída', () async {
    final repoA = VeiculoRepositorioLocal(
      banco,
      issuer: 'https://id.exemplo',
      subject: 'conta-concorrente',
    );
    final regA = RegistrosLocais(repoA, agora: () => relogio);
    final lembA = LembretesLocais(regA);
    final servA = ServicoNotificacoesLembretes(
      lembA,
      agendador,
      agora: () => relogio,
      fusoHorario: fuso,
      coordenador: coordenador,
    );
    final vA = await repoA.cadastrar(
      CadastroVeiculo(
        apelido: 'Concorrente',
        marca: 'Fiat',
        modelo: 'Pulse',
        ano: 2024,
        odometroInicialKm: 15000,
        placaNormalizada: 'CCC3C33',
      ),
    );
    final id = await lembA.salvar(
      vA,
      DadosLembrete(
        titulo: 'Privado',
        dataAlvo: DateTime(2027, 6, 1),
        antecedenciaDias: 7,
      ),
    );
    final salvo = (await lembA.buscarPorId(id))!;

    coordenador.ativarEscopo(servA.escopoConta);
    final iniciouAgendar = Completer<void>();
    final liberarAgendar = Completer<void>();
    agendador.antesDeAgendar = () async {
      if (!iniciouAgendar.isCompleted) iniciouAgendar.complete();
      await liberarAgendar.future;
    };

    // Inicia agendamento (ficará suspenso no primeiro agendar).
    final futuroAgendar = servA.agendarParaLembrete(salvo, nomeVeiculo: 'Concorrente');
    await iniciouAgendar.future;

    // Logout ocorre concorrentemente enquanto agendarParaLembrete ainda está em voo.
    final futuroLogout = servA.encerrarSessao(proximoEscopo: '');
    liberarAgendar.complete();

    await Future.wait([futuroAgendar, futuroLogout]);
    // Nenhuma notificação pode sobreviver após o logout!
    expect(agendador.agendadas, isEmpty);
    expect(agendador.entregues, isEmpty);
  });

  test('falha de cancelamento individual aciona fallback seguro e falha total não lança nem bloqueia logout', () async {
    final repoA = VeiculoRepositorioLocal(
      banco,
      issuer: 'https://id.exemplo',
      subject: 'conta-falha',
    );
    final regA = RegistrosLocais(repoA, agora: () => relogio);
    final lembA = LembretesLocais(regA);
    final servA = ServicoNotificacoesLembretes(
      lembA,
      agendador,
      agora: () => relogio,
      fusoHorario: fuso,
      coordenador: coordenador,
    );
    final vA = await repoA.cadastrar(
      CadastroVeiculo(
        apelido: 'Falha',
        marca: 'Fiat',
        modelo: 'Pulse',
        ano: 2024,
        odometroInicialKm: 12000,
        placaNormalizada: 'DDD4D44',
      ),
    );
    await lembA.salvar(
      vA,
      DadosLembrete(titulo: 'Confidencial', dataAlvo: DateTime(2027, 7, 1)),
    );

    coordenador.ativarEscopo(servA.escopoConta);
    await servA.reconciliarTodas();
    expect(agendador.agendadas, hasLength(1));

    // Cenário 1: falha no cancelamento individual → aciona fallback cancelarTodas().
    agendador.falharCancelarIndividual = true;
    final resFallback = await servA.encerrarSessao(proximoEscopo: '');
    expect(resFallback, ResultadoLimpezaNotificacoes.limpoPorFallback);
    expect(agendador.cancelAllChamadas, 1);
    expect(agendador.agendadas, isEmpty);

    // Cenário 2: falha tanto no individual quanto no fallback → retorna falhaPendente sem lançar.
    agendador.falharCancelarIndividual = false;
    coordenador.ativarEscopo(servA.escopoConta);
    await servA.reconciliarTodas();
    agendador.falharCancelarIndividual = true;
    agendador.falharCancelarTodas = true;
    final resPendente = await servA.encerrarSessao(proximoEscopo: '');
    expect(resPendente, ResultadoLimpezaNotificacoes.falhaPendente);
    expect(coordenador.limpezaPendente, isTrue);

    // Cenário 3: ServicoSessao.sair() nunca mantém sessão autenticada se limpeza lançar erro.
    final armazenamento = _ArmazenamentoMemoria();
    final sessao = ServicoSessao(
      ambiente: ConfiguracaoAmbiente.desenvolvimento,
      armazenamento: armazenamento,
      aoEncerrarSessao: (_) async => throw StateError('falha limpeza plugin'),
    );
    await sessao.inicializar();
    expect(sessao.estado, EstadoSessao.autenticado);

    await sessao.sair();
    expect(sessao.estado, EstadoSessao.anonimo);
    expect(sessao.identidade, isNull);
    expect(armazenamento.limpo, isTrue);
  });
}
