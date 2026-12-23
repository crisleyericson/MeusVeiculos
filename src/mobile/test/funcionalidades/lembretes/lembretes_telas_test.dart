import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'mixin_sem_restauracao.dart';

import 'package:meus_veiculos/funcionalidades/inicio/apresentacao/inicio_page.dart';
import 'package:meus_veiculos/funcionalidades/lembretes/apresentacao/cadastro_lembrete_page.dart';
import 'package:meus_veiculos/funcionalidades/lembretes/apresentacao/card_proximos_lembretes.dart';
import 'package:meus_veiculos/funcionalidades/lembretes/apresentacao/lembretes_page.dart';
import 'package:meus_veiculos/funcionalidades/lembretes/dados/lembretes_locais.dart';
import 'package:meus_veiculos/funcionalidades/lembretes/dados/notificacoes_lembretes.dart';
import 'package:meus_veiculos/funcionalidades/lembretes/dominio/lembretes.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/apresentacao/estado_garagem.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/apresentacao/manutencao_page.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/registros_locais.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/manutencoes.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo_repositorio.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart'
    hide Veiculo;
import 'package:meus_veiculos/nucleo/visual/tema.dart';

class _AgendadorMudo
    with SemProtocoloRestauracao
    implements AgendadorNotificacoes {
  @override
  Future<int> ativarSessao(String escopoConta) async => 1;

  @override
  Future<({ResultadoLimpezaNotificacoes resultado, int geracaoSessao})>
  invalidarSessao({String? escopoAnterior, String? proximoEscopo}) async =>
      (resultado: ResultadoLimpezaNotificacoes.limpo, geracaoSessao: 2);

  @override
  Future<bool> recuperarLimpezaPendente() async => true;

  @override
  Future<bool> agendar({
    required int id,
    required String escopoConta,
    required int geracaoSessao,
    required String lembreteId,
    required EstagioNotificacao estagio,
    required DateTime quando,
    required String fusoIana,
    required String titulo,
    required String corpo,
    required int revisao,
  }) async => true;

  @override
  Future<bool> cancelar(int id) async => true;

  @override
  Future<bool> cancelarTodas() async => true;

  @override
  Future<ResultadoExibicao> exibirAgora({
    required int id,
    required String escopoConta,
    required int geracaoSessao,
    required String lembreteId,
    required EstagioNotificacao estagio,
    required String titulo,
    required String corpo,
    required int revisao,
  }) async => ResultadoExibicao.publicada;

  @override
  Future<bool> limparEmissao({
    required String escopoConta,
    required String lembreteId,
    EstagioNotificacao? estagio,
    int? revisao,
  }) async => true;

  @override
  Future<bool> iniciarTransicao({
    required String escopoConta,
    required String lembreteId,
    required int revisaoPendente,
  }) async => true;

  @override
  Future<bool> autorizarRevisao({
    required String escopoConta,
    required String lembreteId,
    required int revisao,
  }) async => true;

  @override
  Future<bool> sincronizarAutorizacoes({
    required String escopoConta,
    required Map<String, int> vigentes,
  }) async => true;

  @override
  Future<ResultadoIntencao> resolverIntencao({
    required int id,
    required bool descartar,
  }) async => ResultadoIntencao.inexistente;

  @override
  Future<EstadoAgendador> obterEstado() async => const EstadoAgendador(
    escopoAtivo: '',
    geracaoSessao: 1,
    autorizado: true,
    limpezaPendente: false,
  );

  @override
  Future<void> inicializar() async {}

  @override
  Future<bool> solicitarPermissao() async => true;
}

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
  late BancoLocal banco;
  late VeiculoRepositorioLocal veiculos;
  late RegistrosLocais registros;
  late LembretesLocais lembretes;
  late ServicoNotificacoesLembretes notificacoes;
  late Veiculo veiculo;

  setUp(() async {
    banco = BancoLocal.comExecutor(NativeDatabase.memory());
    veiculos = VeiculoRepositorioLocal(banco);
    registros = RegistrosLocais(
      veiculos,
      agora: () => DateTime(2026, 12, 22, 23, 59),
    );
    lembretes = LembretesLocais(registros);
    notificacoes = ServicoNotificacoesLembretes(
      lembretes,
      _AgendadorMudo(),
      agora: () => DateTime(2026, 12, 22, 23, 59),
    );
    await veiculos.cadastrar(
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
    veiculo = (await veiculos.listarAtivos()).single;
  });

  tearDown(() => banco.close());

  testWidgets(
    'CadastroLembretePage valida e salva lembrete por odômetro com padrões',
    (tester) async {
      await tester.pumpWidget(
        _app(
          CadastroLembretePage(
            registros: registros,
            veiculo: veiculo,
            notificacoes: notificacoes,
          ),
        ),
      );

      // Tenta salvar sem título.
      await tester.tap(find.byKey(const Key('botao_salvar_lembrete')));
      await tester.pumpAndSettle();
      expect(find.text('Informe o título do lembrete.'), findsOneWidget);

      // Preenche título e odômetro alvo e salva.
      await tester.enterText(
        find.byKey(const Key('campo_titulo_lembrete')),
        'Troca de óleo',
      );
      await tester.enterText(
        find.byKey(const Key('campo_odometro_alvo_lembrete')),
        '25000',
      );
      await tester.tap(find.byKey(const Key('botao_salvar_lembrete')));
      await tester.pumpAndSettle();

      final ativos = await lembretes.listarAtivos(veiculo.id);
      expect(ativos, hasLength(1));
      expect(ativos.single.titulo, 'Troca de óleo');
      expect(ativos.single.odometroAlvoKm, 25000);
      expect(ativos.single.antecedenciaKm, 200);
      expect(ativos.single.horaNotificacaoMinutos, 480);
    },
  );

  testWidgets(
    'LembretesPage conclui lembrete recorrente, separa concluídos e permite desfazer exclusão',
    (tester) async {
      await lembretes.salvar(
        veiculo.id,
        DadosLembrete(
          titulo: 'Revisão periódica',
          dataAlvo: DateTime(2026, 12, 25),
          odometroAlvoKm: 20100,
          antecedenciaDias: 7,
          antecedenciaKm: 200,
          recorrenciaKm: 5000,
        ),
      );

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

      expect(find.text('Revisão periódica'), findsOneWidget);
      expect(find.text('Próximo'), findsAtLeastNWidgets(1));

      // Concluir recorrente.
      await tester.tap(find.byTooltip('Concluir'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('botao_confirmar_conclusao_lembrete')),
      );
      await tester.pumpAndSettle();

      // Agora há 1 ativo (sucessor) e 1 concluído.
      expect(find.text('Ativos (1)'), findsOneWidget);
      expect(find.text('Concluídos (1)'), findsOneWidget);

      // Excluir o ativo e desfazer pelo SnackBar.
      await tester.tap(find.byTooltip('Excluir'));
      await tester.pumpAndSettle();
      expect(find.text('Ativos (0)'), findsOneWidget);
      expect(find.text('Desfazer'), findsOneWidget);

      await tester.tap(find.text('Desfazer'));
      await tester.pumpAndSettle();
      expect(find.text('Ativos (1)'), findsOneWidget);
    },
  );

  testWidgets(
    'InicioPage exibe CardProximosLembretes com até 3 prioritários e sem concluídos',
    (tester) async {
      for (var i = 1; i <= 4; i++) {
        await lembretes.salvar(
          veiculo.id,
          DadosLembrete(
            titulo: 'Lembrete $i',
            dataAlvo: DateTime(2026, 12, 20 + i),
            antecedenciaDias: 7,
          ),
        );
      }
      final concluidoId = await lembretes.salvar(
        veiculo.id,
        DadosLembrete(titulo: 'Já concluído', dataAlvo: DateTime(2026, 12, 1)),
      );
      await lembretes.concluir(
        concluidoId,
        DadosConclusaoLembrete(dataConclusao: DateTime(2026, 12, 1)),
      );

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
      expect(find.text('Lembrete 1'), findsOneWidget);
      expect(find.text('Lembrete 2'), findsOneWidget);
      expect(find.text('Lembrete 3'), findsOneWidget);
      expect(find.text('Lembrete 4'), findsNothing);
      expect(find.text('Já concluído'), findsNothing);
      expect(
        find.byKey(const Key('botao_ver_todos_lembretes')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'ManutencaoPage oferece ação não bloqueante para criar lembrete após salvar',
    (tester) async {
      // A página usa DateTime.now() como data padrão do formulário (não
      // injetável); o relógio dos registros acompanha o relógio real para a
      // data padrão nunca ser "futura", em qualquer dia de execução.
      final registrosRelogioReal = RegistrosLocais(
        veiculos,
        agora: () => DateTime.now().add(const Duration(hours: 1)),
      );
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => abrirManutencao(
                    context,
                    registros: registrosRelogioReal,
                    veiculo: veiculo,
                    categoriaInicial: CategoriaManutencao.oleo,
                    descricaoInicial: 'Troca de óleo 5W30',
                    kmInicial: 20500,
                  ),
                  child: const Text('Abrir manutenção'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir manutenção'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('campo_total')), '15000');
      await tester.ensureVisible(find.byKey(const Key('salvar_manutencao')));
      await tester.tap(find.byKey(const Key('salvar_manutencao')));
      await tester.pumpAndSettle();

      expect(
        find.text('Criar lembrete para a próxima manutenção?'),
        findsOneWidget,
      );
      expect(find.text('Criar lembrete'), findsOneWidget);
    },
  );
}
