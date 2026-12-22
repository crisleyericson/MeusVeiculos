import 'dart:convert';

import 'package:drift/drift.dart' show BooleanExpressionOperators;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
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
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart' hide Veiculo;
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

  testWidgets(
    'UAT completo de lembretes, notificações persistentes, fuso IANA, logout, troca de conta e restauração no Android',
    (tester) async {
      final plugin = FlutterLocalNotificationsPlugin();
      final agendador = AgendadorNotificacoesAndroid(plugin);
      final provedorFuso = ProvedorFusoHorarioAndroid();
      await agendador.inicializar();
      await plugin.cancelAll();

      // 1. Fuso horário IANA real obtido via canal nativo Android.
      final fusoIana = await provedorFuso.obterFusoIana();
      expect(fusoIana, isNotNull);
      expect(fusoIana!.trim(), isNotEmpty);
      final localizacao = resolverLocalizacaoFuso(fusoIana);
      expect(localizacao.name, isNotEmpty);

      final androidPlugin = plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final permissaoConcedida =
          (await androidPlugin?.areNotificationsEnabled()) ?? false;
      const esperarPermissao = String.fromEnvironment('ESPERAR_PERMISSAO');
      if (esperarPermissao == 'true') {
        expect(permissaoConcedida, isTrue);
      } else if (esperarPermissao == 'false') {
        expect(permissaoConcedida, isFalse);
      }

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

      // 3. Agendamento efetivo por data com IDs persistentes únicos.
      final idsData = await idsAlocados(banco, '', idData);
      final idsExcluir = await idsAlocados(banco, '', idExcluir);
      expect(idsData, hasLength(2));
      expect(idsExcluir, hasLength(2));
      expect({...idsData, ...idsExcluir}, hasLength(4));

      var pendentes = await plugin.pendingNotificationRequests();
      var idsPendentes = {for (final p in pendentes) p.id};
      expect(idsPendentes, containsAll([...idsData, ...idsExcluir]));

      // 4. Entrega efetiva por quilometragem (Próximo e Vencido).
      await registros.registrarLeitura(
        veiculoId,
        km: 20850,
        dataHora: DateTime(2026, 12, 22, 10),
      );
      expect((await lembretes.buscarPorId(idKm))!.notificadoProximoEm, isNotNull);

      await registros.registrarLeitura(
        veiculoId,
        km: 21050,
        dataHora: DateTime(2026, 12, 22, 11),
      );
      expect((await lembretes.buscarPorId(idKm))!.notificadoVencidoEm, isNotNull);

      final idsKm = await idsAlocados(banco, '', idKm);
      expect(idsKm, hasLength(2));
      if (permissaoConcedida) {
        final ativas = await androidPlugin?.getActiveNotifications() ?? const [];
        final idsAtivos = {for (final n in ativas) n.id};
        expect(idsAtivos, containsAll(idsKm));
      }

      // 5. Cancelamento individual ao excluir lembrete.
      await lembretes.excluir(idExcluir);
      await notificacoes.cancelarParaLembrete(idExcluir);
      pendentes = await plugin.pendingNotificationRequests();
      idsPendentes = {for (final p in pendentes) p.id};
      for (final id in idsExcluir) {
        expect(idsPendentes, isNot(contains(id)));
      }
      expect(idsPendentes, containsAll(idsData));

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
      pendentes = await plugin.pendingNotificationRequests();
      idsPendentes = {for (final p in pendentes) p.id};
      for (final id in idsData) {
        expect(idsPendentes, isNot(contains(id)));
      }
      expect(idsPendentes, containsAll(idsProximo));

      // 7. Reconciliação pós-restauração de backup v4 em banco limpo (reconstrução de IDs).
      final backup = BackupLocal(
        veiculos,
        aoRestaurar: notificacoes.reconciliarTodas,
      );
      final expV4 = await backup.exportar();
      final jsonV4 =
          jsonDecode(utf8.decode(expV4.bytes)) as Map<String, dynamic>;
      expect(jsonV4['versao'], 4);
      expect(jsonV4.containsKey('notificacoes_lembretes'), isFalse);

      await plugin.cancelAll();
      expect(await plugin.pendingNotificationRequests(), isEmpty);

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
      final bkRest = BackupLocal(
        repoRest,
        aoRestaurar: notifRest.reconciliarTodas,
      );
      await bkRest.restaurar(bkRest.ler(expV4.bytes));

      final idsReconciliadosDb = await idsAlocados(
        bancoRest,
        '',
        res1.proximo!.id,
      );
      expect(idsReconciliadosDb, hasLength(2));
      final idsReconciliadosAndroid = {
        for (final p in await plugin.pendingNotificationRequests()) p.id,
      };
      expect(idsReconciliadosAndroid, containsAll(idsReconciliadosDb));

      // 8. Logout e troca de conta no Android real: cancela agendadas e entregues.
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
      expect(idsContaA, hasLength(2));

      // Encerrar sessão da Conta A (logout) cancela agendadas e entregues no Android.
      final resLogout = await servA.encerrarSessao(proximoEscopo: '');
      expect(resLogout, ResultadoLimpezaNotificacoes.limpo);
      final pendentesPosLogout = {
        for (final p in await plugin.pendingNotificationRequests()) p.id,
      };
      for (final id in idsContaA) {
        expect(pendentesPosLogout, isNot(contains(id)));
      }
      if (permissaoConcedida) {
        final ativasPosLogout = {
          for (final n in await androidPlugin?.getActiveNotifications() ?? const [])
            n.id,
        };
        for (final id in idsContaA) {
          expect(ativasPosLogout, isNot(contains(id)));
        }
      }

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

      await plugin.cancelAll();
    },
  );
}
