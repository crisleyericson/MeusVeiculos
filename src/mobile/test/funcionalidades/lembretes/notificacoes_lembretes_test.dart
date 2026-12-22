import 'dart:async';

import 'package:drift/drift.dart' show BooleanExpressionOperators;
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
import 'package:meus_veiculos/nucleo/identidade/armazenamento_tokens.dart';
import 'package:meus_veiculos/nucleo/identidade/configuracao_ambiente.dart';
import 'package:meus_veiculos/nucleo/identidade/servico_sessao.dart';

import 'agendador_nativo_fake.dart';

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

typedef _AgendadorFake = AgendadorNativoFake;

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
  Future<DateTimeOffset?> lerExpiracao() async => expiracao;

  @override
  Future<String?> lerEmail() async => 'teste@exemplo.invalid';

  @override
  Future<String?> lerIdToken() async => idToken;

  @override
  Future<(String, String)?> lerIdentidade() async => identidade;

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
    required String? refreshToken,
    required String? idToken,
    required DateTimeOffset? expiracao,
    required String? email,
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
  late _ProvedorFusoFake provedorFuso;
  late CoordenadorSessaoNotificacoes coordenador;
  late ServicoNotificacoesLembretes servico;
  late String veiculoId;
  late DateTime agora;

  setUp(() async {
    agora = DateTime(2026, 12, 22, 12, 0);
    banco = BancoLocal.comExecutor(NativeDatabase.memory());
    veiculos = VeiculoRepositorioLocal(banco);
    registros = RegistrosLocais(veiculos, agora: () => agora);
    lembretes = LembretesLocais(registros);
    agendador = _AgendadorFake();
    provedorFuso = _ProvedorFusoFake('America/Sao_Paulo');
    coordenador = CoordenadorSessaoNotificacoes();
    servico = ServicoNotificacoesLembretes(
      lembretes,
      agendador,
      agora: () => agora,
      fusoHorario: provedorFuso,
      coordenador: coordenador,
    );
    veiculoId = await veiculos.cadastrar(
      CadastroVeiculo(
        apelido: 'Pulse Secreto',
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

  test('emite notificações estritamente genéricas sem expor veículo, placa, título ou km', () async {
    final id = await lembretes.salvar(
      veiculoId,
      DadosLembrete(
        titulo: 'Troca de óleo sigilosa',
        dataAlvo: DateTime(2027, 1, 10),
        horaNotificacaoMinutos: 9 * 60 + 30,
        odometroAlvoKm: 11000,
        antecedenciaDias: 7,
        antecedenciaKm: 200,
      ),
    );
    final salvo = (await lembretes.buscarPorId(id))!;
    await servico.agendarParaLembrete(salvo, nomeVeiculo: 'Pulse Secreto');

    expect(agendador.agendadas, hasLength(2));
    for (final r in agendador.agendadas.values) {
      expect(r.titulo, tituloNotificacaoGenerica);
      expect(r.corpo, corpoNotificacaoGenerica);
      expect(r.titulo, isNot(contains('Pulse')));
      expect(r.titulo, isNot(contains('ABC1D23')));
      expect(r.titulo, isNot(contains('sigilosa')));
      expect(r.corpo, isNot(contains('11.000')));
      expect(r.corpo, isNot(contains('óleo')));
    }

    // Disparo por odômetro também é estritamente genérico.
    await registros.registrarLeitura(
      veiculoId,
      km: 10850,
      dataHora: DateTime(2026, 12, 22, 11),
    );
    await servico.reavaliarPorOdometro(veiculoId, nomeVeiculo: 'Pulse Secreto');
    expect(agendador.exibidas, hasLength(1));
    expect(agendador.exibidas.single.titulo, tituloNotificacaoGenerica);
    expect(agendador.exibidas.single.corpo, corpoNotificacaoGenerica);
  });

  test('não considera aviso entregue apenas porque o horário previsto passou e trata alarme atrasado com odômetro atingido', () async {
    agora = DateTime(2026, 12, 22, 7, 0);
    final id = await lembretes.salvar(
      veiculoId,
      DadosLembrete(
        titulo: 'Revisão',
        dataAlvo: DateTime(2026, 12, 22),
        horaNotificacaoMinutos: 8 * 60,
        odometroAlvoKm: 10500,
        antecedenciaDias: null,
        antecedenciaKm: null,
      ),
    );
    await servico.reconciliarTodas();
    expect(agendador.agendadas, hasLength(1));
    final idAlarmeData = agendador.agendadas.keys.single;

    // Relógio avança para 08:05, mas o alarme inexato atrasou e NÃO disparou!
    agora = DateTime(2026, 12, 22, 8, 5);
    await servico.reconciliarTodas();

    // Não pode marcar como entregue por suposição de relógio nem cancelar o alarme pendente.
    final aposReconciliar = (await lembretes.buscarPorId(id))!;
    expect(aposReconciliar.notificadoVencidoEm, isNull);
    expect(agendador.agendadas.containsKey(idAlarmeData), isTrue);

    // Às 08:06, o usuário registra 10.500 km enquanto o alarme por data ainda está atrasado.
    agora = DateTime(2026, 12, 22, 8, 6);
    await registros.registrarLeitura(
      veiculoId,
      km: 10500,
      dataHora: DateTime(2026, 12, 22, 8, 6),
    );
    await servico.reavaliarPorOdometro(veiculoId);

    // Odômetro deve disparar imediatamente, persistir controle de emissão e
    // cancelar o alarme atrasado por data.
    expect(agendador.exibidas, hasLength(1));
    expect(agendador.exibidas.single.criterio, CriterioNotificacao.odometro);
    expect(agendador.agendadas.containsKey(idAlarmeData), isFalse);
    final aposKm = (await lembretes.buscarPorId(id))!;
    expect(aposKm.notificadoVencidoEm, isNotNull);

    // Mesmo se o alarme atrasado tentasse disparar por corrida no SO, não duplica.
    expect(
      agendador.simularDisparoAlarme(idAlarmeData, instante: agora),
      isFalse,
    );
    expect(agendador.exibidas, hasLength(1));
  });

  test('quando alarme por data realmente entrega antes do odômetro, sincroniza confirmação e suprime duplicata por odômetro', () async {
    agora = DateTime(2026, 12, 22, 7, 0);
    final id = await lembretes.salvar(
      veiculoId,
      DadosLembrete(
        titulo: 'Filtro de ar',
        dataAlvo: DateTime(2026, 12, 22),
        horaNotificacaoMinutos: 8 * 60,
        odometroAlvoKm: 10500,
        antecedenciaDias: null,
        antecedenciaKm: null,
      ),
    );
    await servico.reconciliarTodas();
    final idAlarmeData = agendador.agendadas.keys.single;

    // Alarme por data dispara de verdade às 08:03.
    agora = DateTime(2026, 12, 22, 8, 3);
    expect(
      agendador.simularDisparoAlarme(idAlarmeData, instante: agora),
      isTrue,
    );
    expect(agendador.exibidas, hasLength(1));

    // Às 08:10, odômetro atinge 10.500 km -> sincroniza entrega real e não duplica.
    agora = DateTime(2026, 12, 22, 8, 10);
    await registros.registrarLeitura(
      veiculoId,
      km: 10500,
      dataHora: DateTime(2026, 12, 22, 8, 10),
    );
    await servico.reavaliarPorOdometro(veiculoId);

    expect(agendador.exibidas, hasLength(1));
    final salvo = (await lembretes.buscarPorId(id))!;
    expect(salvo.notificadoVencidoEm, isNotNull);
  });

  test('preserva notificações entregues pertinentes na reconciliação e cancela quando edição volta para emDia', () async {
    final id = await lembretes.salvar(
      veiculoId,
      DadosLembrete(
        titulo: 'Pneus',
        odometroAlvoKm: 10500,
        antecedenciaKm: 200,
      ),
    );
    await registros.registrarLeitura(
      veiculoId,
      km: 10350,
      dataHora: DateTime(2026, 12, 22, 10),
    );
    await servico.reavaliarPorOdometro(veiculoId);
    expect(agendador.entregues, hasLength(1));
    final idEntregue = agendador.entregues.keys.single;

    // Reconciliação rotineira (foreground) preserva a notificação entregue pertinente.
    await servico.reconciliarTodas();
    expect(agendador.entregues.containsKey(idEntregue), isTrue);
    expect(agendador.canceladas, isNot(contains(idEntregue)));

    // Edita apenas observação (continua pertinente): preserva notificação entregue.
    await lembretes.salvar(
      veiculoId,
      DadosLembrete(
        titulo: 'Pneus',
        observacao: 'Conferir calibragem',
        odometroAlvoKm: 10500,
        antecedenciaKm: 200,
      ),
      id: id,
    );
    await servico.agendarParaLembrete((await lembretes.buscarPorId(id))!);
    expect(agendador.entregues.containsKey(idEntregue), isTrue);

    // Edita meta para 20.000 km (volta para emDia): cancela notificação obsoleta.
    await lembretes.salvar(
      veiculoId,
      DadosLembrete(
        titulo: 'Pneus',
        odometroAlvoKm: 20000,
        antecedenciaKm: 200,
      ),
      id: id,
    );
    await servico.agendarParaLembrete((await lembretes.buscarPorId(id))!);
    expect(agendador.entregues.containsKey(idEntregue), isFalse);
    expect(agendador.canceladas, contains(idEntregue));
  });

  test('logout durante agendamento concorrente revoga autorização persistente e impede recriação', () async {
    final veiculosA = VeiculoRepositorioLocal(
      banco,
      issuer: 'https://auth.exemplo',
      subject: 'usr-a',
    );
    final registrosA = RegistrosLocais(veiculosA, agora: () => agora);
    final lembretesA = LembretesLocais(registrosA);
    final servicoA = ServicoNotificacoesLembretes(
      lembretesA,
      agendador,
      agora: () => agora,
      fusoHorario: provedorFuso,
      coordenador: coordenador,
    );
    final vA = await veiculosA.cadastrar(
      CadastroVeiculo(
        apelido: 'Carro A',
        marca: 'Fiat',
        modelo: 'Argo',
        ano: 2024,
        placaNormalizada: 'AAA1A11',
        odometroInicialKm: 10000,
      ),
    );
    final id = await lembretesA.salvar(
      vA,
      DadosLembrete(
        titulo: 'IPVA Conta A',
        dataAlvo: DateTime(2027, 1, 20),
        antecedenciaDias: 7,
      ),
    );

    final inicioAgendamento = Completer<void>();
    final liberarAgendamento = Completer<void>();
    agendador.antesDeAgendar = () async {
      if (!inicioAgendamento.isCompleted) inicioAgendamento.complete();
      await liberarAgendamento.future;
    };

    final futuroAgendamento = servicoA.agendarParaLembrete(
      (await lembretesA.buscarPorId(id))!,
    );
    await inicioAgendamento.future;

    // Logout ocorre no meio do agendamento concorrente.
    final futuroLogout = servicoA.encerrarSessao(proximoEscopo: null);
    liberarAgendamento.complete();

    await futuroAgendamento;
    final resLogout = await futuroLogout;

    expect(resLogout, ResultadoLimpezaNotificacoes.limpo);
    expect(agendador.autorizado, isFalse);
    expect(agendador.agendadas, isEmpty);
    expect(agendador.entregues, isEmpty);
  });

  test('falha simultânea de cancelamento individual e geral ainda conclui logout, revoga autorização e recupera após reinicialização', () async {
    final armazenamento = _ArmazenamentoMemoria();
    final veiculosA = VeiculoRepositorioLocal(
      banco,
      issuer: ConfiguracaoAmbiente.desenvolvimento.issuer,
      subject: 'usr-1',
    );
    final registrosA = RegistrosLocais(veiculosA, agora: () => agora);
    final lembretesA = LembretesLocais(registrosA);
    final servicoA = ServicoNotificacoesLembretes(
      lembretesA,
      agendador,
      agora: () => agora,
      fusoHorario: provedorFuso,
      coordenador: coordenador,
    );
    final vA = await veiculosA.cadastrar(
      CadastroVeiculo(
        apelido: 'Carro Conta',
        marca: 'VW',
        modelo: 'Polo',
        ano: 2024,
        placaNormalizada: 'BBB2B22',
        odometroInicialKm: 10000,
      ),
    );
    await lembretesA.salvar(
      vA,
      DadosLembrete(
        titulo: 'Seguro',
        dataAlvo: DateTime(2027, 2, 10),
        antecedenciaDias: 7,
      ),
    );
    await servicoA.reconciliarTodas();
    expect(agendador.agendadas, hasLength(2));
    final idsAntigos = agendador.agendadas.keys.toList();

    // Simula falha simultânea de cancelamento individual, geral e limpeza nativa.
    agendador.falharCancelarIndividual = true;
    agendador.falharCancelarTodas = true;
    agendador.falharLimpezaNativa = true;

    final sessao = ServicoSessao(
      armazenamento: armazenamento,
      ambiente: ConfiguracaoAmbiente.desenvolvimento,
      aoEncerrarSessao: (anterior) async {
        if (anterior != null) {
          await servicoA.encerrarSessao(proximoEscopo: null);
        }
      },
    );
    await sessao.inicializar();
    expect(sessao.identidade, isNotNull);

    // Logout DEVE concluir normalmente mesmo com falha total do cancelamento externo!
    await sessao.sair();
    expect(sessao.identidade, isNull);
    expect(sessao.estado, EstadoSessao.anonimo);
    expect(armazenamento.limpo, isTrue);

    // Autorização já foi revogada em disco e limpezaPendente foi persistida!
    expect(agendador.autorizado, isFalse);
    expect(agendador.limpezaPendente, isTrue);

    // Mesmo que um alarme antigo dispare antes da recuperação, é bloqueado!
    for (final idAntigo in idsAntigos) {
      expect(
        agendador.simularDisparoAlarme(idAntigo, instante: agora),
        isFalse,
      );
    }
    expect(agendador.exibidas, isEmpty);

    // Reboot do dispositivo com sessão encerrada NÃO reagenda nada!
    agendador.simularBoot();
    expect(agendador.reagendadasNoBoot, isEmpty);
    expect(agendador.agendadas, isEmpty);

    // Simula reinicialização do app (novo Coordenador e novo Servico) após
    // o plugin/sistema voltar a responder: recupera limpeza pendente!
    agendador.falharCancelarIndividual = false;
    agendador.falharCancelarTodas = false;
    agendador.falharLimpezaNativa = false;

    final novoCoordenador = CoordenadorSessaoNotificacoes();
    final novoServicoLocal = ServicoNotificacoesLembretes(
      lembretes,
      agendador,
      agora: () => agora,
      fusoHorario: provedorFuso,
      coordenador: novoCoordenador,
    );
    await novoServicoLocal.reconciliarTodas();

    expect(agendador.limpezaPendente, isFalse);
    final linhasOutrosEscopos = await (banco.select(
      banco.notificacoesLembretes,
    )..where((t) => t.escopoConta.equals('').not())).get();
    expect(linhasOutrosEscopos, isEmpty);
  });

  test('reboot após encerramento de sessão não reagenda notificações encerradas e reboot com sessão ativa preserva válidas', () async {
    await lembretes.salvar(
      veiculoId,
      DadosLembrete(
        titulo: 'Licenciamento',
        dataAlvo: DateTime(2027, 3, 15),
        antecedenciaDias: 7,
      ),
    );
    await servico.reconciliarTodas();
    expect(agendador.agendadas, hasLength(2));

    // Reboot com sessão ativa reagenda as notificações válidas.
    agendador.simularBoot();
    expect(agendador.reagendadasNoBoot, hasLength(2));

    // Encerra sessão e simula reboot: nada pode ser reagendado.
    await servico.encerrarSessao(proximoEscopo: null);
    agendador.simularBoot();
    expect(agendador.reagendadasNoBoot, isEmpty);
    expect(agendador.agendadas, isEmpty);
  });

  test('mudança de fuso horário IANA e horário do dispositivo reagenda individualmente sem cancelAll', () async {
    await lembretes.salvar(
      veiculoId,
      DadosLembrete(
        titulo: 'Inspeção',
        dataAlvo: DateTime(2027, 1, 25),
        horaNotificacaoMinutos: 8 * 60,
        antecedenciaDias: 7,
      ),
    );
    await servico.reconciliarTodas();
    expect(agendador.agendarChamadas, 2);
    expect(agendador.cancelAllChamadas, 0);
    expect(
      agendador.agendadas.values.every(
        (r) => r.fusoIana == 'America/Sao_Paulo',
      ),
      isTrue,
    );

    // Mesmas condições -> reconciliação idempotente não reagenda nem cancela.
    await servico.reconciliarTodas();
    expect(agendador.agendarChamadas, 2);
    expect(agendador.cancelAllChamadas, 0);

    // Muda o fuso horário IANA (ex.: viagem para Manaus).
    provedorFuso.simularMudanca('America/Manaus');
    await servico.reconciliarTodas();
    expect(agendador.agendarChamadas, 4);
    expect(agendador.cancelAllChamadas, 0);
    expect(
      agendador.agendadas.values.every((r) => r.fusoIana == 'America/Manaus'),
      isTrue,
    );

    // Mudança de relógio do dispositivo para o futuro (passa da antecedência,
    // mantendo apenas o vencimento futuro).
    agora = DateTime(2027, 1, 20, 10, 0);
    await servico.reconciliarTodas();
    expect(agendador.cancelAllChamadas, 0);
  });

  test('garante limites dos identificadores Android positivos de 31 bits sem colisões ou truncamento', () async {
    expect(idNotificacaoAndroidValido(0), isFalse);
    expect(idNotificacaoAndroidValido(-1), isFalse);
    expect(idNotificacaoAndroidValido(1), isTrue);
    expect(idNotificacaoAndroidValido(maxIdNotificacaoAndroid), isTrue);
    expect(idNotificacaoAndroidValido(maxIdNotificacaoAndroid + 1), isFalse);

    // Força o sqlite_sequence no limite máximo de 31 bits (2147483647)
    // para validar que a próxima alocação NÃO ultrapassa 31 bits nem colide.
    await banco.customStatement(
      "INSERT INTO notificacoes_lembretes (id, escopo_conta, lembrete_id, criterio, estagio) "
      "VALUES ($maxIdNotificacaoAndroid, 'outra', 'lem-limite', 'data', 'vencido')",
    );

    await lembretes.salvar(
      veiculoId,
      DadosLembrete(
        titulo: 'Teste limite 31 bits',
        dataAlvo: DateTime(2027, 4, 10),
        antecedenciaDias: 7,
      ),
    );
    await servico.reconciliarTodas();

    expect(agendador.agendadas, hasLength(2));
    for (final id in agendador.agendadas.keys) {
      expect(idNotificacaoAndroidValido(id), isTrue);
      expect(id, isNot(equals(maxIdNotificacaoAndroid)));
    }
    expect(agendador.agendadas.keys.toSet(), hasLength(2));
  });

  test('reconstrução de identificadores após restauração recupera automaticamente após falha inicial', () async {
    final id = await lembretes.salvar(
      veiculoId,
      DadosLembrete(
        titulo: 'Balanceamento',
        dataAlvo: DateTime(2027, 5, 1),
        antecedenciaDias: 7,
      ),
    );
    await servico.reconciliarTodas();
    final idsAntes = agendador.agendadas.keys.toSet();
    expect(idsAntes, hasLength(2));

    // Simula falha durante a reconstrução pós-restauração. O marcador é gravado
    // pela transação da restauração (o callback não incrementa mais o contador).
    await banco.registrarRestauracaoPendenteNotificacoes(servico.escopoConta);
    agendador.falharAgendar = true;
    await servico.reconstruirAposRestauracao();
    expect(servico.reconstrucaoPendente, isTrue);

    // Na próxima reconciliação (com agendador saudável), recupera e reconstrói.
    agendador.falharAgendar = false;
    await servico.reconciliarTodas();
    expect(servico.reconstrucaoPendente, isFalse);
    expect(agendador.agendadas, hasLength(2));
    expect(agendador.agendadas.values.every((r) => r.lembreteId == id), isTrue);
    // Todos os IDs reconstruídos são novos e válidos em 31 bits.
    for (final novoId in agendador.agendadas.keys) {
      expect(idNotificacaoAndroidValido(novoId), isTrue);
      expect(idsAntes.contains(novoId), isFalse);
    }
    expect(await servico.possuiReconstrucaoPendente(), isFalse);
  });

  test('pendência transacional de reconstrução sobrevive a morte abrupta após commit da restauração, falhas da camada nativa (false/exceção) e reinicialização', () async {
    await lembretes.salvar(
      veiculoId,
      DadosLembrete(
        titulo: 'Alinhamento',
        dataAlvo: DateTime(2027, 6, 1),
        antecedenciaDias: 7,
      ),
    );
    await servico.reconciliarTodas();
    final idsAntes = agendador.agendadas.keys.toSet();
    expect(idsAntes, hasLength(2));

    // Exporta e restaura SEM passar callback aoRestaurar (simula encerramento
    // abrupto do processo imediatamente após o commit da transação de backup).
    final exportado = await BackupLocal(veiculos).exportar();
    final backupSemCallback = BackupLocal(veiculos);
    await backupSemCallback.restaurar(
      backupSemCallback.ler(exportado.bytes),
      substituir: true,
    );

    // Marcador transacional já está gravado no Drift mesmo sem callback!
    expect(await servico.possuiReconstrucaoPendente(), isTrue);

    // 1. Nova inicialização com falha por retorno `false` em cancelar() ->
    //    NÃO pode ignorar `false` nem concluir a reconstrução.
    agendador.retornarFalseCancelar = true;
    final aposReinicio1 = ServicoNotificacoesLembretes(
      lembretes,
      agendador,
      agora: () => DateTime(2026, 12, 22, 12),
      fusoHorario: _ProvedorFusoFake('America/Sao_Paulo'),
      coordenador: CoordenadorSessaoNotificacoes(),
    );
    await aposReinicio1.reconciliarTodas();
    expect(await aposReinicio1.possuiReconstrucaoPendente(), isTrue);

    // 2. Nova tentativa com falha por retorno `false` em limparEmissao() ->
    //    mantém marcador pendente.
    agendador.retornarFalseCancelar = false;
    agendador.retornarFalseLimparEmissao = true;
    await aposReinicio1.reconciliarTodas();
    expect(await aposReinicio1.possuiReconstrucaoPendente(), isTrue);

    // 3. Nova tentativa com falha em agendar() -> mantém marcador pendente.
    agendador.retornarFalseLimparEmissao = false;
    agendador.falharAgendar = true;
    await aposReinicio1.reconciliarTodas();
    expect(await aposReinicio1.possuiReconstrucaoPendente(), isTrue);

    // 4. Nova inicialização após recuperação da camada nativa -> reconstrói
    //    de forma idempotente com novos IDs válidos e conclui marcador no Drift.
    agendador.falharAgendar = false;
    final aposReinicio2 = ServicoNotificacoesLembretes(
      lembretes,
      agendador,
      agora: () => DateTime(2026, 12, 22, 12),
      fusoHorario: _ProvedorFusoFake('America/Sao_Paulo'),
      coordenador: CoordenadorSessaoNotificacoes(),
    );
    await aposReinicio2.reconciliarTodas();
    expect(await aposReinicio2.possuiReconstrucaoPendente(), isFalse);
    expect(aposReinicio2.reconstrucaoPendente, isFalse);
    expect(agendador.agendadas, hasLength(2));
    for (final id in agendador.agendadas.keys) {
      expect(idsAntes.contains(id), isFalse);
      expect(idNotificacaoAndroidValido(id), isTrue);
    }
  });

  test('camada nativa recebe apenas identificador local opaco, sem expor issuer ou subject', () async {
    const issuerA = 'https://auth.exemplo.com/realms/meusveiculos';
    const subjectA = 'sub-usuario-confidencial-001';
    const subjectB = 'sub-usuario-confidencial-002';

    final repoA = VeiculoRepositorioLocal(
      banco,
      issuer: issuerA,
      subject: subjectA,
    );
    final regA = RegistrosLocais(repoA);
    final lembA = LembretesLocais(regA);
    final coord = CoordenadorSessaoNotificacoes();
    final servA = ServicoNotificacoesLembretes(
      lembA,
      agendador,
      agora: () => DateTime(2026, 12, 22, 12),
      fusoHorario: _ProvedorFusoFake('America/Sao_Paulo'),
      coordenador: coord,
    );
    final vA = await repoA.cadastrar(
      CadastroVeiculo(
        apelido: 'Carro A',
        marca: 'VW',
        modelo: 'Polo',
        ano: 2024,
        placaNormalizada: 'OPQ1A23',
        odometroInicialKm: 10000,
      ),
    );
    await lembA.salvar(
      vA,
      DadosLembrete(
        titulo: 'Revisão confidencial',
        dataAlvo: DateTime(2027, 7, 1),
        antecedenciaDias: 7,
      ),
    );
    coord.ativarEscopo(servA.escopoConta);
    await servA.reconciliarTodas();

    expect(agendador.escopoAtivo, isNotEmpty);
    expect(agendador.escopoAtivo, isNot(contains(issuerA)));
    expect(agendador.escopoAtivo, isNot(contains(subjectA)));
    for (final reg in agendador.agendadas.values) {
      expect(reg.escopoConta, equals(agendador.escopoAtivo));
      expect(reg.escopoConta, isNot(contains(issuerA)));
      expect(reg.escopoConta, isNot(contains(subjectA)));
    }

    // Outra conta recebe identificador local opaco distinto (isolamento preservado).
    final escopoOpacoA = agendador.escopoAtivo;
    await servA.encerrarSessao();
    final repoB = VeiculoRepositorioLocal(
      banco,
      issuer: issuerA,
      subject: subjectB,
    );
    final servB = ServicoNotificacoesLembretes(
      LembretesLocais(RegistrosLocais(repoB)),
      agendador,
      agora: () => DateTime(2026, 12, 22, 12),
      fusoHorario: _ProvedorFusoFake('America/Sao_Paulo'),
      coordenador: coord,
    );
    coord.ativarEscopo(servB.escopoConta);
    await servB.reconciliarTodas();
    expect(agendador.escopoAtivo, isNotEmpty);
    expect(agendador.escopoAtivo, isNot(equals(escopoOpacoA)));
    expect(agendador.escopoAtivo, isNot(contains(issuerA)));
    expect(agendador.escopoAtivo, isNot(contains(subjectB)));
  });

  test('coordenador não executa ação quando ativarSessao falha e não duplica ação em exceção', () async {
    final coord = CoordenadorSessaoNotificacoes();
    coord.ativarEscopo('');

    // 1. Falha de ativarSessao (exceção) -> fail-closed, ação NÃO executa.
    agendador.falhar = true;
    var execucoes = 0;
    final resFalha = await coord.executar(banco, '', agendador, (
      _,
      _,
      _,
    ) async {
      execucoes++;
      return 'ok';
    });
    expect(resFalha, isNull);
    expect(execucoes, 0);

    // 2. Exceção lançada pela própria ação -> executa exatamente UMA vez.
    agendador.falhar = false;
    var tentativas = 0;
    await expectLater(
      () => coord.executar(banco, '', agendador, (_, _, _) async {
        tentativas++;
        throw StateError('erro interno da ação');
      }),
      throwsA(isA<StateError>()),
    );
    expect(tentativas, 1);
  });

  // ---------------------------------------------------------------------
  // 4ª revisão: falhas de exibirAgora / limparEmissao não podem resultar em
  // confirmação prematura nem perda da referência de recuperação.
  // ---------------------------------------------------------------------
  group('falhas de publicação por odômetro e limpeza de emissão (4ª revisão)', () {
    Future<EstadoNotificacoesEscopoLinha> estadoEscopo() =>
        banco.lerEstadoNotificacoesEscopo(servico.escopoConta);

    Future<int> linhasDoEscopo() async => (await (banco.select(
      banco.notificacoesLembretes,
    )..where((t) => t.escopoConta.equals(servico.escopoConta))).get()).length;

    /// Simula reinicialização do processo: novo coordenador/serviço sobre o
    /// mesmo banco Drift e a mesma camada nativa persistida.
    ServicoNotificacoesLembretes reiniciarProcesso() =>
        ServicoNotificacoesLembretes(
          lembretes,
          agendador,
          agora: () => agora,
          fusoHorario: provedorFuso,
          coordenador: CoordenadorSessaoNotificacoes(),
        );

    for (final lancar in [false, true]) {
      for (final proximo in [true, false]) {
        final estagio = proximo ? 'antecedência' : 'vencimento';
        final modo = lancar ? 'exceção' : 'retorno false';
        test(
          'exibirAgora com $modo no $estagio não confirma a reconstrução e recupera na tentativa seguinte (idempotente)',
          () async {
            final id = await lembretes.salvar(
              veiculoId,
              DadosLembrete(
                titulo: 'Km',
                odometroAlvoKm: proximo ? 11000 : 10500,
                antecedenciaKm: proximo ? 200 : null,
              ),
            );
            await registros.registrarLeitura(
              veiculoId,
              km: proximo ? 10850 : 10600,
              dataHora: DateTime(2026, 12, 22, 11),
            );
            await banco.registrarRestauracaoPendenteNotificacoes(
              servico.escopoConta,
            );

            agendador.retornarFalseExibirAgora = !lancar;
            agendador.lancarExibirAgora = lancar;
            await servico.reconciliarTodas();

            var estado = await estadoEscopo();
            expect(
              estado.geracaoReconciliada < estado.geracaoRestauracao,
              isTrue,
              reason: 'geração reconciliada não pode avançar após falha',
            );
            expect(await servico.possuiReconstrucaoPendente(), isTrue);
            expect(agendador.exibidas, isEmpty);
            var l = (await lembretes.buscarPorId(id))!;
            expect(l.notificadoProximoEm, isNull);
            expect(l.notificadoVencidoEm, isNull);

            // Recuperação (após reinicialização do processo).
            agendador.retornarFalseExibirAgora = false;
            agendador.lancarExibirAgora = false;
            final reiniciado = reiniciarProcesso();
            await reiniciado.reconciliarTodas();
            expect(await reiniciado.possuiReconstrucaoPendente(), isFalse);
            expect(agendador.exibidas, hasLength(1));
            expect(
              agendador.exibidas.single.estagio,
              proximo ? EstagioNotificacao.proximo : EstagioNotificacao.vencido,
            );
            l = (await lembretes.buscarPorId(id))!;
            expect(
              proximo ? l.notificadoProximoEm : l.notificadoVencidoEm,
              isNotNull,
            );

            // Idempotência: nova reconciliação não duplica.
            await reiniciado.reconciliarTodas();
            expect(agendador.exibidas, hasLength(1));
          },
        );
      }
    }

    test('limparEmissao falha após cancelamento bem-sucedido na exclusão: referência persiste e é recuperada após reinicialização', () async {
      final id = await lembretes.salvar(
        veiculoId,
        DadosLembrete(titulo: 'Km', odometroAlvoKm: 10500),
      );
      await registros.registrarLeitura(
        veiculoId,
        km: 10600,
        dataHora: DateTime(2026, 12, 22, 11),
      );
      await servico.reavaliarPorOdometro(veiculoId);
      expect(agendador.exibidas, hasLength(1));
      expect(agendador.emissoes, hasLength(1));
      expect(await linhasDoEscopo(), 1);

      await lembretes.excluir(id);
      agendador.retornarFalseLimparEmissao = true;
      final ok = await servico.cancelarParaLembrete(id);
      expect(ok, isFalse);
      expect(agendador.canceladas, isNotEmpty);
      expect(agendador.emissoes, hasLength(1));
      expect(
        await linhasDoEscopo(),
        1,
        reason: 'linha local é a referência de recuperação',
      );

      // Nova falha em reconciliação posterior mantém a referência.
      await servico.reconciliarTodas();
      expect(await linhasDoEscopo(), 1);
      expect(agendador.emissoes, hasLength(1));

      // Reinicialização + camada nativa saudável: recupera e remove.
      agendador.retornarFalseLimparEmissao = false;
      await reiniciarProcesso().reconciliarTodas();
      expect(await linhasDoEscopo(), 0);
      expect(agendador.emissoes, isEmpty);
    });

    test('limparEmissao falha na conclusão: referência persiste e nova tentativa de cancelarParaLembrete é idempotente', () async {
      final id = await lembretes.salvar(
        veiculoId,
        DadosLembrete(titulo: 'Km', odometroAlvoKm: 10500),
      );
      await registros.registrarLeitura(
        veiculoId,
        km: 10600,
        dataHora: DateTime(2026, 12, 22, 11),
      );
      await servico.reavaliarPorOdometro(veiculoId);
      await lembretes.concluir(
        id,
        DadosConclusaoLembrete(
          dataConclusao: DateTime(2026, 12, 22),
          odometroConclusaoKm: 10600,
        ),
      );
      agendador.retornarFalseLimparEmissao = true;
      expect(await servico.cancelarParaLembrete(id), isFalse);
      expect(await linhasDoEscopo(), 1);
      expect(agendador.emissoes, hasLength(1));

      agendador.retornarFalseLimparEmissao = false;
      expect(await servico.cancelarParaLembrete(id), isTrue);
      expect(await linhasDoEscopo(), 0);
      expect(agendador.emissoes, isEmpty);
      // Repetir é idempotente.
      expect(await servico.cancelarParaLembrete(id), isTrue);
    });

    test('limparEmissao falha na reconciliação de odômetro não pertinente: referência persiste e a marcação nativa é limpa após recuperação', () async {
      final id = await lembretes.salvar(
        veiculoId,
        DadosLembrete(titulo: 'Km', odometroAlvoKm: 11000, antecedenciaKm: 200),
      );
      await registros.registrarLeitura(
        veiculoId,
        km: 10850,
        dataHora: DateTime(2026, 12, 22, 11),
      );
      await servico.reavaliarPorOdometro(veiculoId);
      expect(agendador.exibidas, hasLength(1));

      // Edição remarca o alvo para longe: a emissão antiga deixa de ser pertinente.
      await lembretes.salvar(
        veiculoId,
        DadosLembrete(titulo: 'Km', odometroAlvoKm: 13000, antecedenciaKm: 200),
        id: id,
      );
      agendador.retornarFalseLimparEmissao = true;
      await servico.reconciliarTodas();
      expect(await linhasDoEscopo(), 1);
      expect(agendador.emissoes, hasLength(1));

      agendador.retornarFalseLimparEmissao = false;
      await reiniciarProcesso().reconciliarTodas();
      expect(agendador.emissoes, isEmpty);
      expect(await linhasDoEscopo(), 0);
    });

    test('limparEmissao falha para lembrete inativo na reconciliação mantém a linha e recupera depois (isolamento de contas preservado)', () async {
      final id = await lembretes.salvar(
        veiculoId,
        DadosLembrete(titulo: 'Km', odometroAlvoKm: 10500),
      );
      await registros.registrarLeitura(
        veiculoId,
        km: 10600,
        dataHora: DateTime(2026, 12, 22, 11),
      );
      await servico.reavaliarPorOdometro(veiculoId);
      await lembretes.excluir(id);

      agendador.retornarFalseLimparEmissao = true;
      await servico.reconciliarTodas();
      expect(await linhasDoEscopo(), 1);

      agendador.retornarFalseLimparEmissao = false;
      await servico.reconciliarTodas();
      expect(await linhasDoEscopo(), 0);
      expect(agendador.emissoes, isEmpty);
    });

    test('agendarParaLembrete de lembrete concluído com limparEmissao falhando mantém a referência até a limpeza', () async {
      final id = await lembretes.salvar(
        veiculoId,
        DadosLembrete(titulo: 'Km', odometroAlvoKm: 10500),
      );
      await registros.registrarLeitura(
        veiculoId,
        km: 10600,
        dataHora: DateTime(2026, 12, 22, 11),
      );
      await servico.reavaliarPorOdometro(veiculoId);
      final r = await lembretes.concluir(
        id,
        DadosConclusaoLembrete(
          dataConclusao: DateTime(2026, 12, 22),
          odometroConclusaoKm: 10600,
        ),
      );
      agendador.retornarFalseLimparEmissao = true;
      await servico.agendarParaLembrete(r.concluido);
      expect(await linhasDoEscopo(), 1);
      expect(agendador.emissoes, hasLength(1));

      agendador.retornarFalseLimparEmissao = false;
      await servico.agendarParaLembrete(r.concluido);
      expect(await linhasDoEscopo(), 0);
      expect(agendador.emissoes, isEmpty);
    });
  });

  // ---------------------------------------------------------------------
  // Revisão dos critérios de notificação (assinatura estável por alocação).
  // ---------------------------------------------------------------------
  group('revisão dos critérios de notificação e resultado de exibirAgora', () {
    Future<List<NotificacaoLembreteLinha>> linhas() => (banco.select(
      banco.notificacoesLembretes,
    )..where((t) => t.escopoConta.equals(servico.escopoConta))).get();

    ServicoNotificacoesLembretes reiniciarProcesso() =>
        ServicoNotificacoesLembretes(
          lembretes,
          agendador,
          agora: () => agora,
          fusoHorario: provedorFuso,
          coordenador: CoordenadorSessaoNotificacoes(),
        );

    Future<String> lembreteKm({int alvo = 11000, int? antecedencia = 200}) =>
        lembretes.salvar(
          veiculoId,
          DadosLembrete(
            titulo: 'Km',
            observacao: 'obs',
            odometroAlvoKm: alvo,
            antecedenciaKm: antecedencia,
          ),
        );

    Future<void> leitura(int km, int minuto) => registros.registrarLeitura(
      veiculoId,
      km: km,
      dataHora: DateTime(2026, 12, 22, 11, minuto),
    );

    test('entrega de critérios antigos ainda presente na edição não marca a revisão atual e a nova revisão é publicada', () async {
      final id = await lembreteKm();
      await leitura(10850, 0);
      await servico.reavaliarPorOdometro(veiculoId);
      expect(agendador.exibidas, hasLength(1));

      // Edita o alvo: a entrega nativa antiga continua presente (não limpa).
      await lembretes.salvar(
        veiculoId,
        DadosLembrete(titulo: 'Km', odometroAlvoKm: 13000, antecedenciaKm: 200),
        id: id,
      );
      await servico.reavaliarPorOdometro(veiculoId);
      expect(
        (await lembretes.buscarPorId(id))!.notificadoProximoEm,
        isNull,
        reason: 'entrega antiga não pode marcar a revisão atual',
      );
      await servico.reconciliarTodas();
      expect(await linhas(), isEmpty);
      expect(agendador.emissoes, isEmpty);

      await leitura(12850, 30);
      await reiniciarProcesso().reavaliarPorOdometro(veiculoId);
      expect(agendador.exibidas, hasLength(2));
      expect((await lembretes.buscarPorId(id))!.notificadoProximoEm, isNotNull);
    });

    test(
      'edição apenas de título/observação preserva a notificação e não duplica',
      () async {
        final id = await lembreteKm();
        await leitura(10850, 0);
        await servico.reavaliarPorOdometro(veiculoId);
        await lembretes.salvar(
          veiculoId,
          DadosLembrete(
            titulo: 'Novo título',
            observacao: 'outra',
            odometroAlvoKm: 11000,
            antecedenciaKm: 200,
          ),
          id: id,
        );
        await servico.agendarParaLembrete((await lembretes.buscarPorId(id))!);
        await servico.reavaliarPorOdometro(veiculoId);
        await reiniciarProcesso().reconciliarTodas();
        expect(agendador.exibidas, hasLength(1));
        expect(agendador.emissoes, hasLength(1));
        expect(
          (await lembretes.buscarPorId(id))!.notificadoProximoEm,
          isNotNull,
        );
        expect(await linhas(), hasLength(1));
      },
    );

    test('alteração da quilometragem de vencimento reavalia o estágio e publica a nova revisão sem duplicar', () async {
      final id = await lembreteKm(alvo: 10500, antecedencia: null);
      await leitura(10600, 0);
      await servico.reavaliarPorOdometro(veiculoId);
      expect(agendador.exibidas, hasLength(1));
      final antigas = (await linhas()).map((l) => l.id).toSet();

      await lembretes.salvar(
        veiculoId,
        DadosLembrete(titulo: 'Km', odometroAlvoKm: 10550),
        id: id,
      );
      await servico.reavaliarPorOdometro(veiculoId);
      expect(agendador.exibidas, hasLength(2));
      final atuais = await linhas();
      expect(atuais, hasLength(1));
      expect(antigas.contains(atuais.single.id), isFalse);
      expect(
        atuais.single.revisaoCriterios,
        (await lembretes.buscarPorId(id))!.revisaoCriterios,
      );

      // Repetir é idempotente.
      await reiniciarProcesso().reavaliarPorOdometro(veiculoId);
      await reiniciarProcesso().reconciliarTodas();
      expect(agendador.exibidas, hasLength(2));
    });

    test('alteração de data e antecedência descarta agendamentos antigos, mesmo com alarme antigo já disparado e não sincronizado', () async {
      final id = await lembretes.salvar(
        veiculoId,
        DadosLembrete(
          titulo: 'Licenciamento',
          dataAlvo: DateTime(2027, 1, 10),
          antecedenciaDias: 7,
        ),
      );
      await servico.agendarParaLembrete((await lembretes.buscarPorId(id))!);
      expect(agendador.agendadas, hasLength(2));
      final antigos = agendador.agendadas.keys.toSet();
      final idProximo = (await linhas())
          .firstWhere((l) => l.estagio == 'proximo')
          .id;

      // Alarme da antecedência antiga dispara (entrega nativa não sincronizada).
      expect(
        agendador.simularDisparoAlarme(idProximo, instante: agora),
        isTrue,
      );

      await lembretes.salvar(
        veiculoId,
        DadosLembrete(
          titulo: 'Licenciamento',
          dataAlvo: DateTime(2027, 2, 10),
          antecedenciaDias: 3,
        ),
        id: id,
      );
      await servico.agendarParaLembrete((await lembretes.buscarPorId(id))!);

      final l = (await lembretes.buscarPorId(id))!;
      expect(l.notificadoProximoEm, isNull);
      expect(agendador.agendadas, hasLength(2));
      expect(agendador.agendadas.keys.toSet().intersection(antigos), isEmpty);
      expect(agendador.emissoes, isEmpty);
      final atuais = await linhas();
      expect(atuais, hasLength(2));
      final revisaoAtual = (await lembretes.buscarPorId(id))!.revisaoCriterios;
      expect(atuais.every((x) => x.revisaoCriterios == revisaoAtual), isTrue);
    });

    test('falha de limpeza após edição mantém a referência obsoleta, sobrevive à reinicialização e recupera', () async {
      final id = await lembreteKm();
      await leitura(10850, 0);
      await servico.reavaliarPorOdometro(veiculoId);
      await lembretes.salvar(
        veiculoId,
        DadosLembrete(titulo: 'Km', odometroAlvoKm: 13000, antecedenciaKm: 200),
        id: id,
      );
      agendador.retornarFalseLimparEmissao = true;
      await servico.reconciliarTodas();
      expect(await linhas(), hasLength(1));
      expect(agendador.emissoes, hasLength(1));
      expect((await lembretes.buscarPorId(id))!.notificadoProximoEm, isNull);

      agendador.retornarFalseLimparEmissao = false;
      await reiniciarProcesso().reconciliarTodas();
      expect(await linhas(), isEmpty);
      expect(agendador.emissoes, isEmpty);

      await leitura(12850, 30);
      await reiniciarProcesso().reavaliarPorOdometro(veiculoId);
      expect(agendador.exibidas, hasLength(2));
    });

    test('publicação nativa vigente ainda não sincronizada é reconhecida sem nova publicação (jaRegistrada)', () async {
      final id = await lembreteKm(alvo: 10500, antecedencia: null);
      await leitura(10600, 0);
      // Corrida: a camada nativa publica a revisão vigente imediatamente antes
      // da chamada do Dart (entrega ainda não sincronizada).
      agendador.aoExibirAgora = (idLinha, lembreteId, estagio) async {
        agendador.aoExibirAgora = null;
        final revisaoVigente = (await lembretes.buscarPorId(lembreteId))!
            .revisaoCriterios;
        final reg = RegistroNativoFake(
          revisao: revisaoVigente,
          id: idLinha,
          escopoConta: agendador.escopoAtivo,
          geracaoSessao: agendador.geracaoSessao,
          lembreteId: lembreteId,
          criterio: CriterioNotificacao.odometro,
          estagio: estagio,
          titulo: tituloNotificacaoGenerica,
          corpo: corpoNotificacaoGenerica,
          entregueEm: DateTime(2026, 12, 22, 11, 59),
        );
        agendador.entregues[idLinha] = reg;
        agendador.exibidas.add(reg);
        agendador.emissoes[AgendadorNativoFake.chaveEmissao(
              reg.escopoConta,
              lembreteId,
              estagio,
              reg.revisao,
            )] =
            reg.entregueEm!;
      };
      await banco.registrarRestauracaoPendenteNotificacoes(servico.escopoConta);
      await servico.reconciliarTodas();

      expect(agendador.exibidas, hasLength(1), reason: 'sem duplicata');
      expect(await servico.possuiReconstrucaoPendente(), isFalse);
      expect((await lembretes.buscarPorId(id))!.notificadoVencidoEm, isNotNull);
    });

    test('marcação nativa órfã (sem entrega vigente) é falha recuperável e se autocorrige', () async {
      final id = await lembreteKm(alvo: 10500, antecedencia: null);
      await servico.reconciliarTodas(); // ativa a sessão nativa
      agendador.emissoes[AgendadorNativoFake.chaveEmissao(
        agendador.escopoAtivo,
        id,
        EstagioNotificacao.vencido,
        (await lembretes.buscarPorId(id))!.revisaoCriterios,
      )] = DateTime(
        2026,
        12,
        22,
      );
      await leitura(10600, 0);

      await servico.reavaliarPorOdometro(veiculoId);
      expect((await lembretes.buscarPorId(id))!.notificadoVencidoEm, isNull);
      expect(agendador.exibidas, isEmpty);
      expect(agendador.emissoes, isEmpty, reason: 'órfã limpa');

      await servico.reavaliarPorOdometro(veiculoId);
      expect((await lembretes.buscarPorId(id))!.notificadoVencidoEm, isNotNull);
      expect(agendador.exibidas, hasLength(1));
    });

    for (final motivo in ['semPermissao', 'falha']) {
      test(
        'falha real de publicação ($motivo) não confirma a reconstrução nem marca o lembrete',
        () async {
          final id = await lembreteKm(alvo: 10500, antecedencia: null);
          await leitura(10600, 0);
          await banco.registrarRestauracaoPendenteNotificacoes(
            servico.escopoConta,
          );
          agendador.semPermissaoExibirAgora = motivo == 'semPermissao';
          agendador.retornarFalseExibirAgora = motivo == 'falha';
          await servico.reconciliarTodas();
          expect(await servico.possuiReconstrucaoPendente(), isTrue);
          expect(
            (await lembretes.buscarPorId(id))!.notificadoVencidoEm,
            isNull,
          );
          expect(agendador.exibidas, isEmpty);

          agendador.semPermissaoExibirAgora = false;
          agendador.retornarFalseExibirAgora = false;
          await reiniciarProcesso().reconciliarTodas();
          expect(await servico.possuiReconstrucaoPendente(), isFalse);
          expect(agendador.exibidas, hasLength(1));
        },
      );
    }
  });
}
