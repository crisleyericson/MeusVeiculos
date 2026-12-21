import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/backup/dados/backup_local.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/apresentacao/campo_numero.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/apresentacao/detalhes_veiculo_page.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/apresentacao/odometro_page.dart'
    show mensagemOdometro;
import 'package:meus_veiculos/funcionalidades/veiculos/dados/registros_locais.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/calculo_abastecimento.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/registros.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo_repositorio.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart'
    hide Veiculo;

import 'registros_test.dart' show bancoVazio, lancamento;

CadastroVeiculo moto({DateTime? dataInicial, int km = 27570}) =>
    CadastroVeiculo(
      apelido: 'CBR',
      marca: 'Honda',
      modelo: 'CBR 1000RR',
      ano: 2020,
      odometroInicialKm: km,
      dataLeituraInicial: dataInicial,
      tipo: TipoVeiculo.motocicleta,
      combustiveis: const {
        Combustivel.gasolinaComum,
        Combustivel.gasolinaPremium,
        Combustivel.etanol,
      },
    );

DateTime dia(int d, [int h = 0, int m = 0]) => DateTime(2026, 12, d, h, m);

void main() {
  late BancoLocal banco;
  late VeiculoRepositorioLocal veiculos;
  late RegistrosLocais registros;

  setUp(() {
    banco = bancoVazio();
    veiculos = VeiculoRepositorioLocal(banco);
    registros = RegistrosLocais(veiculos, agora: () => dia(21, 20));
  });
  tearDown(() => banco.close());

  Future<String> cadastrar([CadastroVeiculo? c]) async {
    final id = await veiculos.cadastrar(c ?? moto());
    // O cadastro aconteceu em 21/12 às 19:00, como no relato do problema.
    await banco.customStatement(
      'UPDATE leituras_odometro SET data_hora = ? WHERE id = ?',
      [dia(21, 19).millisecondsSinceEpoch ~/ 1000, 'inicial-$id'],
    );
    return id;
  }

  group('retroativo coerente (27.570 em 21/12, 27.664 em 20/12)', () {
    test(
      'é recusado só pela data e sugere ajustar a leitura inicial',
      () async {
        final id = await cadastrar();
        Object? erro;
        try {
          await registros.salvarAbastecimento(
            id,
            lancamento(
              km: 27664,
              dataHora: dia(20, 19, 27),
              combustivel: Combustivel.gasolinaPremium,
            ),
          );
        } catch (e) {
          erro = e;
        }
        final recusa = erro as OdometroRecusado;
        expect(recusa.anterior, isNull);
        expect(recusa.posterior!.origem, OrigemLeitura.inicial);
        expect(recusa.sugestaoDataInicial, dia(20));
        final mensagem = mensagemOdometro(recusa);
        expect(mensagem, contains('27.664 km em 20/12/2026 19:27'));
        expect(
          mensagem,
          contains('27.570 km em 21/12/2026 19:00 (Odômetro inicial)'),
        );
      },
    );

    test('ajustar só a data permite salvar sem tocar nos km', () async {
      final id = await cadastrar();
      await registros.ajustarDataLeituraInicial(id, dia(20));
      await registros.salvarAbastecimento(
        id,
        lancamento(
          km: 27664,
          dataHora: dia(20, 19, 27),
          combustivel: Combustivel.gasolinaPremium,
        ),
      );
      final leituras = await registros.listarLeituras(id);
      expect(leituras.map((l) => l.km), [27664, 27570]);
      expect(leituras.last.dataHora, dia(20));
      expect((await veiculos.listarAtivos()).single.odometroInicialKm, 27570);
    });

    test('a data da inicial é independente do cadastro e editável', () async {
      final id = await veiculos.cadastrar(moto(dataInicial: dia(10, 8)));
      expect(
        (await veiculos.listarAtivos()).single.dataLeituraInicial,
        dia(10, 8),
      );
      await veiculos.atualizar(id, moto(dataInicial: dia(12, 9)));
      expect(
        (await veiculos.listarAtivos()).single.dataLeituraInicial,
        dia(12, 9),
      );
      // Sem informar a data, a edição mantém a gravada.
      await veiculos.atualizar(id, moto());
      expect(
        (await veiculos.listarAtivos()).single.dataLeituraInicial,
        dia(12, 9),
      );
    });

    test('data futura da inicial é recusada', () async {
      expect(
        () => veiculos.cadastrar(
          moto(dataInicial: DateTime.now().add(const Duration(days: 2))),
        ),
        throwsA(isA<CadastroVeiculoInvalido>()),
      );
      final id = await cadastrar();
      await expectLater(
        RegistrosLocais(veiculos).ajustarDataLeituraInicial(
          id,
          DateTime.now().add(const Duration(days: 2)),
        ),
        throwsA(isA<RegistroInvalido>()),
      );
    });
  });

  test(
    'caso real: abastecimento de 27.570 em 06/12 e inicial em 21/12',
    () async {
      final id = await cadastrar();
      await registros.salvarAbastecimento(
        id,
        lancamento(
          km: 27570,
          dataHora: dia(6, 19, 24),
          combustivel: Combustivel.gasolinaComum,
        ),
      );
      Object? erro;
      try {
        await registros.salvarAbastecimento(
          id,
          lancamento(
            km: 27664,
            dataHora: dia(20, 19, 27),
            combustivel: Combustivel.gasolinaPremium,
          ),
        );
      } catch (e) {
        erro = e;
      }
      final recusa = erro as OdometroRecusado;
      expect(recusa.anterior!.origem, OrigemLeitura.abastecimento);
      expect(recusa.posterior!.origem, OrigemLeitura.inicial);
      // A inicial passa a anteceder o abastecimento mais antigo.
      expect(recusa.sugestaoDataInicial, dia(6));
      await registros.ajustarDataLeituraInicial(
        id,
        recusa.sugestaoDataInicial!,
      );
      await registros.salvarAbastecimento(
        id,
        lancamento(
          km: 27664,
          dataHora: dia(20, 19, 27),
          combustivel: Combustivel.gasolinaPremium,
        ),
      );
      expect((await registros.listarLeituras(id)).map((l) => l.km), [
        27664,
        27570,
        27570,
      ]);
    },
  );

  group('regressões reais continuam recusadas', () {
    test('km menor que a leitura vigente exige correção com motivo', () async {
      final id = await cadastrar();
      await registros.ajustarDataLeituraInicial(id, dia(20));
      await registros.salvarAbastecimento(
        id,
        lancamento(km: 27664, dataHora: dia(21, 10)),
      );
      await expectLater(
        registros.registrarLeitura(id, km: 27500, dataHora: dia(21, 12)),
        throwsA(
          isA<OdometroRecusado>()
              .having((e) => e.anterior!.km, 'anterior', 27664)
              .having((e) => e.sugestaoDataInicial, 'sugestão', isNull),
        ),
      );
      await registros.registrarLeitura(
        id,
        km: 27500,
        dataHora: dia(21, 12),
        motivoCorrecao: 'painel trocado',
      );
    });

    test(
      'km menor que o inicial em data anterior à inicial é coerente',
      () async {
        final id = await cadastrar();
        await registros.registrarLeitura(id, km: 27000, dataHora: dia(20));
        expect((await registros.listarLeituras(id)).map((l) => l.km), [
          27570,
          27000,
        ]);
      },
    );

    test(
      'mover a inicial para depois de uma leitura maior é recusado',
      () async {
        final id = await cadastrar();
        await registros.ajustarDataLeituraInicial(id, dia(19));
        await registros.salvarAbastecimento(
          id,
          lancamento(km: 27664, dataHora: dia(20)),
        );
        await expectLater(
          registros.ajustarDataLeituraInicial(id, dia(21, 10)),
          throwsA(isA<OdometroRecusado>()),
        );
        expect((await registros.listarLeituras(id)).last.dataHora, dia(19));
      },
    );
  });

  group('duplicidade', () {
    test('mesmo km em abastecimentos diferentes é permitido', () async {
      final id = await cadastrar();
      await registros.ajustarDataLeituraInicial(id, dia(19));
      await registros.salvarAbastecimento(
        id,
        lancamento(km: 27664, dataHora: dia(20, 8)),
      );
      await registros.salvarAbastecimento(
        id,
        lancamento(km: 27664, dataHora: dia(20, 9), total: 5000),
      );
      await registros.salvarAbastecimento(
        id,
        lancamento(
          km: 27664,
          dataHora: dia(20, 9),
          combustivel: Combustivel.gasolinaComum,
        ),
      );
      expect(await registros.listarAbastecimentos(id), hasLength(3));
    });

    test(
      'igual em veículo, dia, km, combustível e total pede confirmação',
      () async {
        final id = await cadastrar();
        await registros.ajustarDataLeituraInicial(id, dia(19));
        final dados = lancamento(km: 27664, dataHora: dia(20, 8));
        final salvo = await registros.salvarAbastecimento(id, dados);
        await expectLater(
          registros.salvarAbastecimento(
            id,
            lancamento(km: 27664, dataHora: dia(20, 18)),
          ),
          throwsA(
            isA<PossivelDuplicidade>().having(
              (e) => e.existente.id,
              'id',
              salvo,
            ),
          ),
        );
        await registros.salvarAbastecimento(
          id,
          lancamento(km: 27664, dataHora: dia(20, 18)),
          confirmouDuplicidade: true,
        );
        expect(await registros.listarAbastecimentos(id), hasLength(2));
        // Editar outro campo de um registro já aceito não repete o alerta.
        await registros.salvarAbastecimento(
          id,
          DadosAbastecimento(
            dataHora: dados.dataHora,
            km: dados.km,
            combustivel: dados.combustivel,
            quantidadeMilesimos: dados.quantidadeMilesimos,
            precoMilesimos: dados.precoMilesimos,
            totalCentavos: dados.totalCentavos,
            tanqueCheio: dados.tanqueCheio,
            observacao: 'ok',
          ),
          id: salvo,
        );
      },
    );
  });

  group('backup e migração', () {
    test('a data ajustada da inicial vai e volta no backup', () async {
      final id = await cadastrar();
      await registros.ajustarDataLeituraInicial(id, dia(20));
      final exportado = await BackupLocal(veiculos).exportar();
      final destino = bancoVazio();
      addTearDown(destino.close);
      final repositorio = VeiculoRepositorioLocal(destino);
      final backup = BackupLocal(repositorio);
      await backup.restaurar(backup.ler(exportado.bytes));
      expect(
        (await repositorio.listarAtivos()).single.dataLeituraInicial,
        dia(20),
      );
    });

    test(
      'inicial legada (data do cadastro) é preservada e continua editável',
      () async {
        final id = await cadastrar();
        final antes = (await veiculos.listarAtivos()).single;
        expect(antes.dataLeituraInicial, dia(21, 19));
        // Reabrir o banco não reescreve a data.
        await banco.criarLeiturasIniciais();
        expect(
          (await veiculos.listarAtivos()).single.dataLeituraInicial,
          dia(21, 19),
        );
        await registros.ajustarDataLeituraInicial(id, dia(1));
        expect(
          (await veiculos.listarAtivos()).single.dataLeituraInicial,
          dia(1),
        );
      },
    );
  });

  group('formatação PT-BR', () {
    test('normaliza ponto ou vírgula decimal', () {
      expect(CampoNumero.normalizar('119.83', 2), '119,83');
      expect(CampoNumero.normalizar('119,8', 2), '119,80');
      expect(CampoNumero.normalizar('11.995', 3), '11,995');
      expect(CampoNumero.normalizar('9,99', 3), '9,990');
      expect(CampoNumero.normalizar('27664', 0), '27.664');
      expect(CampoNumero.normalizar('27.664', 0), '27.664');
      expect(CampoNumero.normalizar('abc', 2), 'abc');
      expect(formatarReais(11983), 'R\$ 119,83');
    });

    test('inteiro aceita milhar com ponto e recusa decimal', () {
      expect(lerInteiro('27.664'), 27664);
      expect(lerInteiro(' 27664 '), 27664);
      expect(lerInteiro('1.5'), isNull);
      expect(lerInteiro('-1'), isNull);
      expect(lerInteiro(''), isNull);
    });
  });

  testWidgets('conflito: diálogo, ajuste da data e formulário preservado', (
    tester,
  ) async {
    final id = await veiculos.cadastrar(
      moto(dataInicial: DateTime.now().add(const Duration(seconds: 30))),
    );
    final reais = RegistrosLocais(veiculos);
    final veiculo = (await veiculos.listarAtivos()).single;
    await tester.pumpWidget(
      MaterialApp(
        home: DetalhesVeiculoPage(
          veiculo: veiculo,
          repositorio: veiculos,
          registros: reais,
        ),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> tocar(Finder f) async {
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    await tocar(find.text('Abastecer'));
    await tester.enterText(find.byKey(const Key('campo_km')), '27664');
    await tocar(find.widgetWithText(ChoiceChip, 'Gasolina premium'));
    await tester.enterText(find.byKey(const Key('campo_quantidade')), '11,995');
    await tester.enterText(find.byKey(const Key('campo_preco')), '9.99');
    await tester.enterText(find.byKey(const Key('campo_total')), '119.83');
    await tester.pump();
    await tocar(find.text('Salvar abastecimento'));

    expect(find.text('Odômetro em conflito'), findsOneWidget);
    expect(find.byKey(const Key('ajustar_data_inicial')), findsOneWidget);
    // Os campos digitados continuam preenchidos e normalizados.
    await tocar(find.text('Revisar'));
    expect(find.text('27.664'), findsOneWidget);
    expect(find.text('119,83'), findsOneWidget);
    expect(find.text('9,990'), findsOneWidget);
    expect(find.text('11,995'), findsOneWidget);
    expect(await reais.listarAbastecimentos(id), isEmpty);

    await tocar(find.text('Salvar abastecimento'));
    await tocar(find.byKey(const Key('ajustar_data_inicial')));
    expect(await reais.listarAbastecimentos(id), hasLength(1));
    final leituras = await reais.listarLeituras(id);
    expect(leituras.map((l) => l.km), [27664, 27570]);
    expect(leituras.last.dataHora, inicioDoDia(DateTime.now()));
  });
}
