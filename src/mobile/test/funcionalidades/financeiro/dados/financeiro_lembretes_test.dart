import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/dados/financeiro_locais.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/dominio/categorias.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/dominio/lancamentos.dart';
import 'package:meus_veiculos/funcionalidades/lembretes/dados/lembretes_locais.dart';
import 'package:meus_veiculos/funcionalidades/lembretes/dados/notificacoes_lembretes.dart';
import 'package:meus_veiculos/funcionalidades/lembretes/dominio/lembretes.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/registros_locais.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/registros.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo_repositorio.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart';

import '../../../suporte/agendador_gravador.dart';

/// B.4: despesa com odômetro dispara a mesma reavaliação por km dos demais
/// lançamentos, via `RegistrosLocais.notificarOdometroAlterado` (sem alterar a
/// arquitetura de notificações).
void main() {
  final agora = DateTime(2026, 12, 22, 12);
  late BancoLocal banco;
  late VeiculoRepositorioLocal veiculos;
  late RegistrosLocais registros;
  late FinanceiroLocais fin;
  late LembretesLocais lembretes;
  late AgendadorGravador agendador;
  late ServicoNotificacoesLembretes servico;
  late String v;
  late List<String> chamadas;
  late List<int?> kmVistoNoCallback;
  var falharCallback = false;

  DadosDespesa despesa({int? km, DateTime? quando, int valor = 10000}) =>
      DadosDespesa(
        dataHora: quando ?? DateTime(2026, 12, 22, 9),
        categoria: CategoriaDespesa.seguro,
        valorCentavos: valor,
        km: km,
      );

  setUp(() async {
    falharCallback = false;
    chamadas = [];
    kmVistoNoCallback = [];
    banco = BancoLocal.comExecutor(NativeDatabase.memory());
    veiculos = VeiculoRepositorioLocal(banco);
    agendador = AgendadorGravador();
    late ServicoNotificacoesLembretes ref;
    registros = RegistrosLocais(
      veiculos,
      agora: () => agora,
      aoMudarOdometro: (id) async {
        chamadas.add(id);
        // Só roda depois do commit: o odômetro novo já é visível aqui.
        kmVistoNoCallback.add(await registros.odometroAtual(id));
        if (falharCallback) throw StateError('falha do callback');
        await ref.reavaliarPorOdometro(id);
      },
    );
    lembretes = LembretesLocais(registros);
    servico = ServicoNotificacoesLembretes(
      lembretes,
      agendador,
      agora: () => agora,
    );
    ref = servico;
    fin = FinanceiroLocais(registros);
    v = await veiculos.cadastrar(
      CadastroVeiculo(
        apelido: 'Carro',
        marca: 'Fiat',
        modelo: 'Pulse',
        ano: 2024,
        placaNormalizada: 'ABC1D23',
        odometroInicialKm: 10000,
        dataLeituraInicial: DateTime(2026, 12, 20),
      ),
    );
    chamadas.clear();
  });

  tearDown(() => banco.close());

  Future<void> lembreteKm(int alvo, {int antecedencia = 200}) => lembretes
      .salvar(
        v,
        DadosLembrete(
          titulo: 'Revisão',
          odometroAlvoKm: alvo,
          antecedenciaKm: antecedencia,
        ),
      )
      .then((_) {});

  test(
    'despesa com odômetro reavalia os lembretes por km após o commit',
    () async {
      await lembreteKm(11000);
      agendador.exibidas.clear();
      // 10.850 km: entra na faixa de antecedência (faltam 150 km).
      final id = await fin.salvarDespesa(v, despesa(km: 10850));
      expect(chamadas, [v]);
      expect(agendador.exibidas, hasLength(1));
      expect(agendador.exibidas.single.titulo, tituloNotificacaoGenerica);
      // O callback viu o dado já confirmado.
      expect(await registros.odometroAtual(v), 10850);
      expect((await fin.listarDespesas(v)).single.id, id);
    },
  );

  test(
    'alterar, remover, excluir e desfazer reavaliam uma vez por operação',
    () async {
      await lembreteKm(11000);
      final id = await fin.salvarDespesa(v, despesa(km: 10500));
      expect(chamadas, hasLength(1));

      await fin.salvarDespesa(
        v,
        despesa(km: 10600),
        id: id,
      ); // altera a leitura
      expect(chamadas, hasLength(2));
      await fin.salvarDespesa(v, despesa(), id: id); // remove a leitura
      expect(chamadas, hasLength(3));
      expect(await registros.odometroAtual(v), 10000);
      await fin.salvarDespesa(v, despesa(km: 10700), id: id); // volta
      expect(chamadas, hasLength(4));
      await fin.excluirDespesa(id);
      expect(chamadas, hasLength(5));
      await fin.desfazerExclusaoDespesa(id);
      expect(chamadas, hasLength(6));
      expect(chamadas.toSet(), {v});
    },
  );

  test('sem mudança de leitura não há reavaliação', () async {
    final semKm = await fin.salvarDespesa(v, despesa());
    await fin.salvarDespesa(v, despesa(valor: 20000), id: semKm);
    await fin.excluirDespesa(semKm);
    await fin.desfazerExclusaoDespesa(semKm);
    // Repetições idempotentes.
    await fin.excluirDespesa(semKm);
    await fin.excluirDespesa(semKm);
    await fin.desfazerExclusaoDespesa(semKm);
    await fin.desfazerExclusaoDespesa(semKm);
    final rec = await fin.salvarReceita(
      v,
      DadosReceita(
        dataHora: DateTime(2026, 12, 21),
        categoria: CategoriaReceita.entregas,
        valorCentavos: 5000,
      ),
    );
    await fin.salvarReceita(
      v,
      DadosReceita(
        dataHora: DateTime(2026, 12, 21),
        categoria: CategoriaReceita.entregas,
        valorCentavos: 6000,
      ),
      id: rec,
    );
    await fin.excluirReceita(rec);
    await fin.desfazerExclusaoReceita(rec);
    final cat = await fin.criarCategoria(TipoLancamento.despesa, 'Rastreador');
    await fin.renomearCategoria(cat.id, 'Rastreamento');
    await fin.arquivarCategoria(cat.id);
    expect(chamadas, isEmpty);
    expect(agendador.exibidas, isEmpty);
  });

  test('operação recusada ou desfeita por rollback não notifica', () async {
    await lembreteKm(11000);
    await fin.salvarDespesa(v, despesa(km: 10500));
    chamadas.clear();
    // Regressão de odômetro: recusada, nada gravado, nada notificado.
    await expectLater(
      fin.salvarDespesa(
        v,
        despesa(km: 10100, quando: DateTime(2026, 12, 22, 10)),
      ),
      throwsA(isA<OdometroRecusado>()),
    );
    // Valor inválido.
    await expectLater(
      fin.salvarDespesa(v, despesa(km: 10600, valor: 0)),
      throwsA(isA<RegistroInvalido>()),
    );
    // Desfazer em conflito: a transação é desfeita e ninguém é notificado.
    final id = await fin.salvarDespesa(v, despesa(km: 10600));
    await fin.excluirDespesa(id);
    await registros.registrarLeitura(
      v,
      km: 10550,
      dataHora: DateTime(2026, 12, 22, 11),
    );
    chamadas.clear();
    await expectLater(
      fin.desfazerExclusaoDespesa(id),
      throwsA(isA<OdometroRecusado>()),
    );
    expect(chamadas, isEmpty);
  });

  test(
    'falha do callback não desfaz a operação financeira confirmada',
    () async {
      falharCallback = true;
      final id = await fin.salvarDespesa(v, despesa(km: 10500));
      expect(chamadas, [v]);
      expect((await fin.listarDespesas(v)).single.km, 10500);
      await fin.salvarDespesa(v, despesa(km: 10600), id: id);
      await fin.excluirDespesa(id);
      expect(await fin.listarDespesas(v), isEmpty);
      await fin.desfazerExclusaoDespesa(id);
      expect((await fin.listarDespesas(v)).single.km, 10600);
      expect(await registros.odometroAtual(v), 10600);
    },
  );

  test(
    'sem duplicidade: lembrete vencido por despesa notifica uma única vez',
    () async {
      await lembreteKm(10800, antecedencia: 100);
      final id = await fin.salvarDespesa(v, despesa(km: 10850));
      final aposCriar = agendador.exibidas.length;
      expect(aposCriar, 1);
      // Edição sem mexer no km não reavalia nem reexibe.
      await fin.salvarDespesa(v, despesa(km: 10850, valor: 1), id: id);
      expect(agendador.exibidas, hasLength(aposCriar));
      // Excluir e desfazer reavalia, mas o estágio já exibido não se repete.
      await fin.excluirDespesa(id);
      await fin.desfazerExclusaoDespesa(id);
      expect(agendador.exibidas, hasLength(aposCriar));
    },
  );
}
