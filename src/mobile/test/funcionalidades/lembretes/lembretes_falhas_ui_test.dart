import 'package:drift/drift.dart' show Variable;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/lembretes/apresentacao/cadastro_lembrete_page.dart';
import 'package:meus_veiculos/funcionalidades/lembretes/apresentacao/lembretes_page.dart';
import 'package:meus_veiculos/funcionalidades/lembretes/dados/lembretes_locais.dart';
import 'package:meus_veiculos/funcionalidades/lembretes/dados/notificacoes_lembretes.dart';
import 'package:meus_veiculos/funcionalidades/lembretes/dominio/lembretes.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/registros_locais.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo_repositorio.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart'
    hide Veiculo;
import 'package:meus_veiculos/nucleo/visual/tema.dart';

import 'agendador_nativo_fake.dart';

class _FusoFixo implements ProvedorFusoHorario {
  @override
  Future<String?> obterFusoIana() async => 'America/Sao_Paulo';

  @override
  void aoMudarFusoOuRelogio(void Function()? callback) {}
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

/// Caminhos de interface: falhas do protocolo apresentam feedback e não alteram
/// nem confirmam nada.
void main() {
  late BancoLocal banco;
  late VeiculoRepositorioLocal veiculos;
  late RegistrosLocais registros;
  late LembretesLocais lembretes;
  late AgendadorNativoFake nativo;
  late ServicoNotificacoesLembretes servico;
  late Veiculo veiculo;
  late String id;

  setUp(() async {
    final agora = DateTime(2026, 12, 22, 12);
    banco = BancoLocal.comExecutor(NativeDatabase.memory());
    veiculos = VeiculoRepositorioLocal(banco);
    registros = RegistrosLocais(veiculos, agora: () => agora);
    lembretes = LembretesLocais(registros);
    nativo = AgendadorNativoFake();
    servico = ServicoNotificacoesLembretes(
      lembretes,
      nativo,
      agora: () => agora,
      fusoHorario: _FusoFixo(),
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
    id = await servico.salvarLembrete(
      veiculo.id,
      DadosLembrete(
        titulo: 'Revisão',
        odometroAlvoKm: 25000,
        antecedenciaKm: 200,
      ),
    );
  });

  tearDown(() => banco.close());

  Future<void> abrirLista(WidgetTester tester) async {
    await tester.pumpWidget(
      _app(
        LembretesPage(
          registros: registros,
          veiculo: veiculo,
          notificacoes: servico,
          agora: () => DateTime(2026, 12, 22),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('excluir com falha de protocolo mostra aviso e preserva', (
    tester,
  ) async {
    await abrirLista(tester);
    nativo.falharIniciarTransicao = true;

    await tester.tap(find.byTooltip('Excluir'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Nada foi alterado'), findsOneWidget);
    expect(find.text('Lembrete excluído'), findsNothing);
    expect(find.text('Ativos (1)'), findsOneWidget);
    expect((await lembretes.lerVigencia(id))!.excluido, isFalse);
  });

  testWidgets('concluir com sessão indisponível mostra aviso e preserva', (
    tester,
  ) async {
    await abrirLista(tester);
    nativo.falhar = true;

    await tester.tap(find.byTooltip('Concluir'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const Key('botao_confirmar_conclusao_lembrete')),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Nada foi alterado'), findsOneWidget);
    expect(find.textContaining('Lembrete concluído'), findsNothing);
    expect((await lembretes.lerVigencia(id))!.lembrete.concluido, isFalse);
    expect(nativo.exibidas, isEmpty);
  });

  testWidgets('desfazer exclusão com falha mostra aviso e segue excluído', (
    tester,
  ) async {
    await abrirLista(tester);
    await tester.tap(find.byTooltip('Excluir'));
    await tester.pumpAndSettle();
    expect(find.text('Desfazer'), findsOneWidget);

    nativo.falharIniciarTransicao = true;
    await tester.tap(find.text('Desfazer'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Nada foi alterado'), findsOneWidget);
    expect((await lembretes.lerVigencia(id))!.excluido, isTrue);
    expect(find.text('Ativos (0)'), findsOneWidget);
  });

  testWidgets('conflito de revisão em conclusão avisa e recarrega a lista', (
    tester,
  ) async {
    await abrirLista(tester);
    nativo.aoIniciarTransicao = () async {
      final l = (await lembretes.lerVigencia(id))!.lembrete;
      await (banco.update(
        banco.lembretes,
      )..where((t) => t.id.equals(id))).write(
        LembretesCompanion.custom(
          revisaoCriterios: Variable(l.revisaoCriterios + 1),
        ),
      );
    };

    await tester.tap(find.byTooltip('Concluir'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const Key('botao_confirmar_conclusao_lembrete')),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('alterado por outra operação'), findsOneWidget);
    expect((await lembretes.lerVigencia(id))!.lembrete.concluido, isFalse);
  });

  testWidgets('cadastro: falha de protocolo ao editar mostra erro e preserva', (
    tester,
  ) async {
    final lembrete = (await lembretes.lerVigencia(id))!.lembrete;
    await tester.pumpWidget(
      _app(
        CadastroLembretePage(
          registros: registros,
          veiculo: veiculo,
          lembrete: lembrete,
          notificacoes: servico,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('campo_odometro_alvo_lembrete')),
      '26000',
    );
    nativo.falharIniciarTransicao = true;
    await tester.tap(find.byKey(const Key('botao_salvar_lembrete')));
    await tester.pumpAndSettle();

    expect(find.textContaining('Nada foi alterado'), findsOneWidget);
    expect((await lembretes.lerVigencia(id))!.lembrete.odometroAlvoKm, 25000);
  });
}
