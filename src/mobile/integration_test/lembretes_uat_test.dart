import 'dart:convert';

import 'package:drift/drift.dart' show BooleanExpressionOperators;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:meus_veiculos/funcionalidades/backup/dados/backup_local.dart';
import 'package:meus_veiculos/funcionalidades/inicio/apresentacao/inicio_page.dart';
import 'package:meus_veiculos/funcionalidades/lembretes/apresentacao/card_proximos_lembretes.dart';
import 'package:meus_veiculos/funcionalidades/lembretes/apresentacao/lembretes_page.dart';
import 'package:meus_veiculos/funcionalidades/lembretes/dados/lembretes_locais.dart';
import 'package:meus_veiculos/funcionalidades/lembretes/dados/notificacoes_lembretes.dart';
import 'package:meus_veiculos/funcionalidades/lembretes/dominio/lembretes.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/apresentacao/estado_garagem.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/registros_locais.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/manutencoes.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo_repositorio.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart'
    hide Veiculo;
import 'package:meus_veiculos/nucleo/visual/tema.dart';

Widget _app(Widget home) => MaterialApp(
  theme: Visual.tema,
  locale: const Locale('pt', 'BR'),
  supportedLocales: const [Locale('pt', 'BR')],
  localizationsDelegates: const [
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  home: home,
);

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const modoReboot = String.fromEnvironment('MODO_REBOOT');

  testWidgets(
    'UAT completo de lembretes, arquitetura nativa Android, autorização persistente, logout, troca de conta e restauração',
    (tester) async {
      final agendador = AgendadorNotificacoesAndroid();
      final provedorFuso = ProvedorFusoHorarioAndroid();
      await agendador.inicializar();

      if (modoReboot == 'preparar_notificacao_toque') {
        // Publica uma notificação genérica real e a deixa na bandeja para o
        // teste manual de toque (adb/uiautomator) com o app real (lib/main.dart).
        await agendador.cancelarTodas();
        final geracao = await agendador.ativarSessao('escopo-uat-toque');
        expect(geracao, greaterThan(0));
        expect(
          await agendador.autorizarRevisao(
            escopoConta: 'escopo-uat-toque',
            lembreteId: 'lem-uat-toque',
            revisao: 1,
          ),
          isTrue,
        );
        final exibiu = await agendador.exibirAgora(
          id: 7001,
          escopoConta: 'escopo-uat-toque',
          geracaoSessao: geracao,
          lembreteId: 'lem-uat-toque',
          estagio: EstagioNotificacao.vencido,
          titulo: tituloNotificacaoGenerica,
          corpo: corpoNotificacaoGenerica,
          revisao: 1,
        );
        expect(exibiu, ResultadoExibicao.publicada);
        return;
      }

      if (modoReboot == 'preparar_logout') {
        // Agenda em conta autenticada e encerra a sessão antes do reboot real do emulador.
        final banco = BancoLocal.comExecutor(NativeDatabase.memory());
        addTearDown(banco.close);
        final coord = CoordenadorSessaoNotificacoes();
        final repoA = VeiculoRepositorioLocal(
          banco,
          issuer: 'https://conta.exemplo',
          subject: 'usuario-reboot',
        );
        final regA = RegistrosLocais(
          repoA,
          agora: () => DateTime(2026, 12, 22, 12),
        );
        final lembA = LembretesLocais(regA);
        final servA = ServicoNotificacoesLembretes(
          lembA,
          agendador,
          agora: () => DateTime(2026, 12, 22, 12),
          fusoHorario: provedorFuso,
          coordenador: coord,
        );
        final vId = await repoA.cadastrar(
          CadastroVeiculo(
            apelido: 'Carro Reboot',
            marca: 'Fiat',
            modelo: 'Pulse',
            ano: 2024,
            placaNormalizada: 'RBT1A23',
            odometroInicialKm: 10000,
          ),
        );
        await lembA.salvar(
          vId,
          DadosLembrete(
            titulo: 'Lembrete pos-logout',
            dataAlvo: DateTime(2027, 6, 1),
            antecedenciaDias: 7,
          ),
        );
        coord.ativarEscopo(servA.escopoConta);
        await servA.reconciliarTodas();
        final antes = await agendador.obterEstado();
        expect(antes.autorizado, isTrue);
        expect(antes.agendadosPendentesIds, hasLength(2));

        // Encerra a sessão (revoga autorização persistente em disco).
        final res = await servA.encerrarSessao(proximoEscopo: null);
        expect(res, ResultadoLimpezaNotificacoes.limpo);
        final depois = await agendador.obterEstado();
        expect(depois.autorizado, isFalse);
        expect(depois.agendadosPendentesIds, isEmpty);
        return;
      }

      if (modoReboot == 'verificar_pos_reboot') {
        // Após reboot real do emulador, o LembreteBootReceiver NÃO pode ter
        // reagendado nada nem reautorizado a sessão encerrada.
        final estado = await agendador.obterEstado();
        expect(estado.autorizado, isFalse);
        expect(estado.limpezaPendente, isFalse);
        expect(estado.agendadosPendentesIds, isEmpty);
        expect(estado.entregasConfirmadas, isEmpty);
        return;
      }

      if (modoReboot == 'preparar_ativo') {
        // Agenda em conta autenticada e mantém a sessão ATIVA antes do reboot real.
        await agendador.cancelarTodas();
        final banco = BancoLocal.comExecutor(NativeDatabase.memory());
        addTearDown(banco.close);
        final coord = CoordenadorSessaoNotificacoes();
        final repoA = VeiculoRepositorioLocal(
          banco,
          issuer: 'https://conta.exemplo',
          subject: 'usuario-reboot-ativo',
        );
        final regA = RegistrosLocais(
          repoA,
          agora: () => DateTime(2026, 12, 22, 12),
        );
        final lembA = LembretesLocais(regA);
        final servA = ServicoNotificacoesLembretes(
          lembA,
          agendador,
          agora: () => DateTime(2026, 12, 22, 12),
          fusoHorario: provedorFuso,
          coordenador: coord,
        );
        final vId = await repoA.cadastrar(
          CadastroVeiculo(
            apelido: 'Carro Reboot Ativo',
            marca: 'Fiat',
            modelo: 'Pulse',
            ano: 2024,
            placaNormalizada: 'RBA1A23',
            odometroInicialKm: 10000,
          ),
        );
        await lembA.salvar(
          vId,
          DadosLembrete(
            titulo: 'Lembrete sessao ativa',
            dataAlvo: DateTime(2027, 6, 1),
            antecedenciaDias: 7,
          ),
        );
        coord.ativarEscopo(servA.escopoConta);
        await servA.reconciliarTodas();
        final antes = await agendador.obterEstado();
        expect(antes.autorizado, isTrue);
        expect(antes.limpezaPendente, isFalse);
        expect(antes.agendadosPendentesIds, hasLength(2));
        return;
      }

      if (modoReboot == 'verificar_pos_reboot_ativo') {
        // Após reboot real com sessão ativa, o LembreteBootReceiver deve manter
        // a sessão autorizada e os 2 agendamentos válidos preservados/reagendados.
        final estado = await agendador.obterEstado();
        expect(estado.autorizado, isTrue);
        expect(estado.limpezaPendente, isFalse);
        expect(estado.agendadosPendentesIds, hasLength(2));
        // Limpa ao final para não deixar alarmes residuais no emulador.
        await agendador.invalidarSessao(
          escopoAnterior: estado.escopoAtivo,
          proximoEscopo: null,
        );
        return;
      }

      await agendador.cancelarTodas();

      // 1. Fuso horário IANA real obtido via canal nativo Android.
      final fusoIana = await provedorFuso.obterFusoIana();
      expect(fusoIana, isNotNull);
      expect(fusoIana!.trim(), isNotEmpty);
      final localizacao = resolverLocalizacaoFuso(fusoIana);
      expect(localizacao.name, isNotEmpty);

      final banco = BancoLocal.comExecutor(NativeDatabase.memory());
      addTearDown(banco.close);
      final coordenador = CoordenadorSessaoNotificacoes();
      final veiculos = VeiculoRepositorioLocal(banco);
      late ServicoNotificacoesLembretes notificacoes;
      final registros = RegistrosLocais(
        veiculos,
        agora: () => DateTime(2026, 12, 22, 12),
        aoMudarOdometro: (id) => notificacoes.reavaliarPorOdometro(id),
      );
      final lembretes = LembretesLocais(registros);
      notificacoes = ServicoNotificacoesLembretes(
        lembretes,
        agendador,
        agora: () => DateTime(2026, 12, 22, 12),
        fusoHorario: provedorFuso,
        coordenador: coordenador,
      );

      Future<List<int>> idsAlocados(
        BancoLocal db,
        String escopo,
        String lembreteId,
      ) async {
        final linhas =
            await (db.select(db.notificacoesLembretes)..where(
                  (t) =>
                      t.escopoConta.equals(escopo) &
                      t.lembreteId.equals(lembreteId),
                ))
                .get();
        return [for (final l in linhas) l.id];
      }

      // 2. Veículo fictício + lembretes por data, km e exclusão.
      final veiculoId = await veiculos.cadastrar(
        CadastroVeiculo(
          apelido: 'UAT Carro',
          marca: 'Fiat',
          modelo: 'Pulse',
          ano: 2024,
          placaNormalizada: 'UAT1A23',
          odometroInicialKm: 20000,
          dataLeituraInicial: DateTime(2026, 12, 20),
        ),
      );
      final veiculo = (await veiculos.listarAtivos()).single;

      final idData = await lembretes.salvar(
        veiculoId,
        DadosLembrete(
          titulo: 'IPVA anual',
          dataAlvo: DateTime(2027, 1, 31),
          horaNotificacaoMinutos: 9 * 60 + 30,
          antecedenciaDias: 7,
          recorrenciaMeses: 1,
        ),
      );
      final idKm = await lembretes.salvar(
        veiculoId,
        DadosLembrete(
          titulo: 'Troca de óleo',
          odometroAlvoKm: 21000,
          antecedenciaKm: 200,
          recorrenciaKm: 5000,
          categoriaManutencao: CategoriaManutencao.oleo,
        ),
      );
      final idExcluir = await lembretes.salvar(
        veiculoId,
        DadosLembrete(
          titulo: 'Seguro provisório',
          dataAlvo: DateTime(2027, 3, 15),
          antecedenciaDias: 10,
        ),
      );
      for (final id in [idData, idKm, idExcluir]) {
        final l = (await lembretes.buscarPorId(id))!;
        await notificacoes.agendarParaLembrete(l, nomeVeiculo: veiculo.apelido);
      }

      // 3. Agendamento efetivo por data com IDs persistentes únicos (31-bit)
      // e texto genérico na tabela local.
      final idsData = await idsAlocados(banco, '', idData);
      final idsExcluir = await idsAlocados(banco, '', idExcluir);
      expect(idsData, hasLength(2));
      expect(idsExcluir, hasLength(2));
      expect({...idsData, ...idsExcluir}, hasLength(4));
      for (final id in [...idsData, ...idsExcluir]) {
        expect(idNotificacaoAndroidValido(id), isTrue);
      }

      var estadoNativo = await agendador.obterEstado();
      expect(estadoNativo.autorizado, isTrue);
      expect(
        estadoNativo.agendadosPendentesIds,
        containsAll([...idsData, ...idsExcluir]),
      );

      // 4. Entrega efetiva por quilometragem (Próximo e Vencido) quando permissão concedida.
      const esperarPermissao = String.fromEnvironment('ESPERAR_PERMISSAO');
      await registros.registrarLeitura(
        veiculoId,
        km: 20850,
        dataHora: DateTime(2026, 12, 22, 10),
      );
      await registros.registrarLeitura(
        veiculoId,
        km: 21050,
        dataHora: DateTime(2026, 12, 22, 11),
      );
      if (esperarPermissao == 'true') {
        expect(
          (await lembretes.buscarPorId(idKm))!.notificadoProximoEm,
          isNotNull,
        );
        expect(
          (await lembretes.buscarPorId(idKm))!.notificadoVencidoEm,
          isNotNull,
        );
        estadoNativo = await agendador.obterEstado();
        expect(
          estadoNativo.entregasConfirmadas.where((e) => e.lembreteId == idKm),
          hasLength(2),
        );
      }

      // 5. Cancelamento individual ao excluir lembrete.
      await lembretes.excluir(idExcluir);
      await notificacoes.cancelarParaLembrete(idExcluir);
      estadoNativo = await agendador.obterEstado();
      for (final id in idsExcluir) {
        expect(estadoNativo.agendadosPendentesIds, isNot(contains(id)));
      }
      expect(estadoNativo.agendadosPendentesIds, containsAll(idsData));

      // 6. Cancelamento ao concluir + recorrência sem duplicação (31/01 -> 28/02).
      final res1 = await lembretes.concluir(
        idData,
        DadosConclusaoLembrete(dataConclusao: DateTime(2027, 1, 31)),
      );
      await notificacoes.cancelarParaLembrete(idData);
      await notificacoes.agendarParaLembrete(
        res1.proximo!,
        nomeVeiculo: veiculo.apelido,
      );
      final res2 = await lembretes.concluir(
        idData,
        DadosConclusaoLembrete(dataConclusao: DateTime(2027, 2, 1)),
      );
      expect(res1.proximo!.dataAlvo, DateTime(2027, 2, 28));
      expect(res2.proximo!.id, res1.proximo!.id);

      final idsProximo = await idsAlocados(banco, '', res1.proximo!.id);
      expect(idsProximo, hasLength(2));
      estadoNativo = await agendador.obterEstado();
      for (final id in idsData) {
        expect(estadoNativo.agendadosPendentesIds, isNot(contains(id)));
      }
      expect(estadoNativo.agendadosPendentesIds, containsAll(idsProximo));

      // 7. Reconstrução de identificadores pós-restauração de backup v4.
      final backup = BackupLocal(veiculos, protocolo: notificacoes);
      final expV4 = await backup.exportar();
      final jsonV4 =
          jsonDecode(utf8.decode(expV4.bytes)) as Map<String, dynamic>;
      expect(jsonV4['versao'], 4);
      expect(jsonV4.containsKey('notificacoes_lembretes'), isFalse);

      await agendador.cancelarTodas();

      final bancoRest = BancoLocal.comExecutor(NativeDatabase.memory());
      addTearDown(bancoRest.close);
      final repoRest = VeiculoRepositorioLocal(bancoRest);
      final regRest = RegistrosLocais(
        repoRest,
        agora: () => DateTime(2026, 12, 22, 12),
      );
      final lemRest = LembretesLocais(regRest);
      final notifRest = ServicoNotificacoesLembretes(
        lemRest,
        agendador,
        agora: () => DateTime(2026, 12, 22, 12),
        fusoHorario: provedorFuso,
      );
      final bkRest = BackupLocal(repoRest, protocolo: notifRest);
      await bkRest.restaurar(bkRest.ler(expV4.bytes));

      final idsReconciliadosDb = await idsAlocados(
        bancoRest,
        '',
        res1.proximo!.id,
      );
      expect(idsReconciliadosDb, hasLength(2));
      estadoNativo = await agendador.obterEstado();
      expect(
        estadoNativo.agendadosPendentesIds,
        containsAll(idsReconciliadosDb),
      );

      // 8. Logout e revogação persistente no Android real.
      final repoA = VeiculoRepositorioLocal(
        banco,
        issuer: 'https://conta.exemplo',
        subject: 'usuario-a',
      );
      final regA = RegistrosLocais(
        repoA,
        agora: () => DateTime(2026, 12, 22, 12),
      );
      final lembA = LembretesLocais(regA);
      final servA = ServicoNotificacoesLembretes(
        lembA,
        agendador,
        agora: () => DateTime(2026, 12, 22, 12),
        fusoHorario: provedorFuso,
        coordenador: coordenador,
      );
      final vA = await repoA.cadastrar(
        CadastroVeiculo(
          apelido: 'Conta A',
          marca: 'Fiat',
          modelo: 'Argo',
          ano: 2023,
          placaNormalizada: 'AAA1A11',
          odometroInicialKm: 20850,
          dataLeituraInicial: DateTime(2026, 12, 20),
        ),
      );
      final idLembA = await lembA.salvar(
        vA,
        DadosLembrete(
          titulo: 'Privado A',
          dataAlvo: DateTime(2027, 4, 1),
          odometroAlvoKm: 21000,
          antecedenciaKm: 200,
        ),
      );
      coordenador.ativarEscopo(servA.escopoConta);
      await servA.reconciliarTodas();
      final idsContaA = await idsAlocados(banco, servA.escopoConta, idLembA);
      expect(idsContaA, isNotEmpty);

      final resLogout = await servA.encerrarSessao(proximoEscopo: null);
      expect(resLogout, ResultadoLimpezaNotificacoes.limpo);
      estadoNativo = await agendador.obterEstado();
      expect(estadoNativo.autorizado, isFalse);
      expect(estadoNativo.agendadosPendentesIds, isEmpty);

      // 9. Smoke visual da InicioPage e LembretesPage no emulador.
      final controlador = ControladorGaragem(veiculos);
      addTearDown(controlador.dispose);
      await controlador.carregar();
      await tester.pumpWidget(
        _app(
          InicioPage(
            controlador: controlador,
            repositorio: veiculos,
            registros: registros,
            aoAbrirGaragem: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(chaveCardProximosLembretes), findsOneWidget);

      await tester.pumpWidget(
        _app(
          LembretesPage(
            registros: registros,
            veiculo: veiculo,
            notificacoes: notificacoes,
            agora: () => DateTime(2026, 12, 22),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Ativos (2)'), findsOneWidget);
      expect(find.text('Concluídos (1)'), findsOneWidget);

      await agendador.cancelarTodas();
    },
  );
}
