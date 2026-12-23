import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/backup/dados/backup_local.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/dados/financeiro_locais.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/dominio/categorias.dart';
import 'package:meus_veiculos/funcionalidades/financeiro/dominio/lancamentos.dart';
import 'package:meus_veiculos/funcionalidades/lembretes/dados/lembretes_locais.dart';
import 'package:meus_veiculos/funcionalidades/lembretes/dominio/lembretes.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/registros_locais.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/veiculo_repositorio.dart';
import 'package:meus_veiculos/nucleo/armazenamento/banco_local.dart';

final _agora = DateTime(2026, 12, 22, 12);
DateTime _dia(int d, [int h = 10]) => DateTime(2026, 12, d, h);

class _Ambiente {
  _Ambiente(this.banco, {String? issuer, String? subject}) {
    veiculos = VeiculoRepositorioLocal(banco, issuer: issuer, subject: subject);
    registros = RegistrosLocais(veiculos, agora: () => _agora);
    fin = FinanceiroLocais(registros);
    backup = BackupLocal(veiculos);
  }
  final BancoLocal banco;
  late final VeiculoRepositorioLocal veiculos;
  late final RegistrosLocais registros;
  late final FinanceiroLocais fin;
  late final BackupLocal backup;

  Future<String> carro({String placa = 'ABC1D23'}) async {
    await veiculos.cadastrar(
      CadastroVeiculo(
        apelido: 'Carro $placa',
        marca: 'Fiat',
        modelo: 'Pulse',
        ano: 2024,
        placaNormalizada: placa,
        odometroInicialKm: 27000,
        dataLeituraInicial: _dia(1),
      ),
    );
    return (await veiculos.listarAtivos())
        .firstWhere((v) => v.placaNormalizada == placa)
        .id;
  }

  Future<Map<String, dynamic>> exportarJson() async =>
      jsonDecode(utf8.decode((await backup.exportar(agora: _agora)).bytes))
          as Map<String, dynamic>;
}

Uint8List _bytes(Map<String, dynamic> j) =>
    Uint8List.fromList(utf8.encode(jsonEncode(j)));

Map<String, dynamic> _copia(Map<String, dynamic> j) =>
    jsonDecode(jsonEncode(j)) as Map<String, dynamic>;

void main() {
  late BancoLocal origem;
  late BancoLocal destino;
  late _Ambiente o;
  late _Ambiente d;
  late String v;
  late String catDespesa;
  late String despesaKm;
  late String despesaExcluida;

  Future<int> contar(BancoLocal b, String t, [String onde = '1=1']) async =>
      (await b
              .customSelect('SELECT COUNT(*) c FROM $t WHERE $onde')
              .getSingle())
          .read<int>('c');

  const tabelas = [
    'veiculos',
    'leituras_odometro',
    'despesas',
    'receitas',
    'categorias_financeiras',
    'manutencoes',
    'abastecimentos',
    'lembretes',
  ];
  Future<List<int>> fotografia(BancoLocal b) async => [
    for (final t in tabelas) await contar(b, t),
  ];

  DadosDespesa despesa({
    int? km,
    DateTime? quando,
    CategoriaFinanceira categoria = CategoriaDespesa.seguro,
    int valor = 18990,
  }) => DadosDespesa(
    dataHora: quando ?? _dia(10),
    categoria: categoria,
    valorCentavos: valor,
    km: km,
    forma: FormaPagamento.pix,
    estabelecimento: 'Seguradora Exemplo',
  );

  DadosReceita receita({
    CategoriaFinanceira categoria = CategoriaReceita.entregas,
    int valor = 62000,
  }) => DadosReceita(
    dataHora: _dia(15),
    categoria: categoria,
    valorCentavos: valor,
    origem: 'Cliente Exemplo',
  );

  setUp(() async {
    origem = BancoLocal.comExecutor(NativeDatabase.memory());
    destino = BancoLocal.comExecutor(NativeDatabase.memory());
    o = _Ambiente(origem);
    d = _Ambiente(destino);
    v = await o.carro();
    final cat = await o.fin.criarCategoria(
      TipoLancamento.despesa,
      'Rastreador',
    );
    catDespesa = cat.id;
    final arquivada = await o.fin.criarCategoria(
      TipoLancamento.receita,
      'Frete',
    );
    await o.fin.arquivarCategoria(arquivada.id);
    despesaKm = await o.fin.salvarDespesa(
      v,
      despesa(km: 27900, categoria: cat),
    );
    await o.fin.salvarDespesa(v, despesa(quando: _dia(11))); // sem odômetro
    despesaExcluida = await o.fin.salvarDespesa(
      v,
      despesa(km: 28000, quando: _dia(12)),
    );
    await o.fin.excluirDespesa(despesaExcluida);
    // Odômetro adicionado e removido por edição: marca de exclusão não exportada.
    final editada = await o.fin.salvarDespesa(v, despesa(quando: _dia(13)));
    await o.fin.salvarDespesa(
      v,
      despesa(km: 28100, quando: _dia(13)),
      id: editada,
    );
    await o.fin.salvarDespesa(v, despesa(quando: _dia(13)), id: editada);
    await o.fin.salvarReceita(v, receita());
    final recExcluida = await o.fin.salvarReceita(v, receita(valor: 100));
    await o.fin.excluirReceita(recExcluida);
  });

  tearDown(() async {
    await origem.close();
    await destino.close();
  });

  group('Exportação formato 5', () {
    test(
      'traz categorias, despesas, receitas e só as leituras que valem',
      () async {
        final j = await o.exportarJson();
        expect(j['versao'], 5);
        expect(j['categoriasFinanceiras'], hasLength(2));
        expect(j['despesas'], hasLength(4));
        expect(j['receitas'], hasLength(2));
        final leituras = (j['leituras'] as List).cast<Map>();
        final deDespesa = leituras
            .where((l) => l['origem'] == 'despesa')
            .toList();
        // 27.900 (ativa) e 28.000 (saiu com a despesa excluída); a removida por
        // edição não entra.
        expect(deDespesa.map((l) => l['km']).toSet(), {27900, 28000});
        expect(deDespesa.every((l) => l['despesaId'] != null), isTrue);
        expect(
          leituras
              .where((l) => l['origem'] != 'despesa')
              .every((l) => l['despesaId'] == null),
          isTrue,
        );
      },
    );

    test('não inclui dados de outra conta', () async {
      final outra = _Ambiente(origem, issuer: 'https://idp', subject: 'b');
      final vb = await outra.carro(placa: 'BBB2B22');
      await outra.fin.salvarDespesa(vb, despesa(km: 27500));
      await outra.fin.criarCategoria(TipoLancamento.despesa, 'Outra conta');
      final j = await o.exportarJson();
      expect(j['despesas'], hasLength(4));
      expect(j['categoriasFinanceiras'], hasLength(2));
      final jb = await outra.exportarJson();
      expect(jb['despesas'], hasLength(1));
      expect(jb['categoriasFinanceiras'], hasLength(1));
    });
  });

  group('Round-trip', () {
    test(
      'restaura tudo, com vínculos e exclusões reversíveis, e é idempotente',
      () async {
        final j = await o.exportarJson();
        final c = d.backup.ler(_bytes(j));
        final r1 = await d.backup.restaurar(c);
        expect(r1.adicionados, 1);

        for (final t in tabelas.where((t) => t != 'lembretes')) {
          // A leitura removida por edição do odômetro (marca de exclusão sem
          // lançamento visível) não vai no arquivo.
          final marca = t == 'leituras_odometro' ? 1 : 0;
          expect(
            await contar(destino, t),
            await contar(origem, t) - marca,
            reason: t,
          );
        }
        final vd = (await d.veiculos.listarAtivos()).single.id;
        expect(vd, v);
        expect(
          (await d.fin.listarDespesas(v))
              .map((x) => (x.id, x.km, x.valorCentavos)),
          (await o.fin.listarDespesas(v))
              .map((x) => (x.id, x.km, x.valorCentavos)),
        );
        expect((await d.fin.listarReceitas(v)).length, 1);
        expect(
          (await d.fin.listarCategorias())
              .map((x) => (x.nome, x.ativa))
              .toSet(),
          {('Rastreador', true), ('Frete', false)},
        );
        expect(await d.registros.odometroAtual(v), 27900);
        // Excluída volta junto com a leitura.
        await d.fin.desfazerExclusaoDespesa(despesaExcluida);
        expect(
          (await d.fin.listarDespesas(v)).any((x) => x.km == 28000),
          isTrue,
        );
        await d.fin.excluirDespesa(despesaExcluida);

        // Idempotência: restaurar de novo não muda nada.
        final antes = await fotografia(destino);
        await d.backup.restaurar(c);
        await d.backup.restaurar(c, substituir: true);
        expect(await fotografia(destino), antes);

        // Escopo gravado é o do destino.
        expect(
          await contar(
            destino,
            'despesas',
            'issuer IS NOT NULL OR subject IS NOT NULL',
          ),
          0,
        );
      },
    );

    test('grava em outro escopo de conta, sem tocar no escopo local', () async {
      final conta = _Ambiente(destino, issuer: 'https://idp', subject: 'a');
      await conta.backup.restaurar(
        conta.backup.ler(_bytes(await o.exportarJson())),
      );
      expect(
        await contar(
          destino,
          'despesas',
          "issuer = 'https://idp' AND subject = 'a'",
        ),
        4,
      );
      expect(await d.fin.listarDespesas(v), isEmpty);
    });
  });

  group('Restaurar com e sem substituição; preservação local', () {
    late Map<String, dynamic> j;
    setUp(() async {
      j = await o.exportarJson();
      await d.backup.restaurar(d.backup.ler(_bytes(j)));
    });

    test(
      'sem substituir mantém o local; com substituir regrava o do arquivo',
      () async {
        await d.fin.salvarDespesa(
          v,
          despesa(km: 27900, valor: 77700),
          id: despesaKm,
        );
        await d.backup.restaurar(d.backup.ler(_bytes(j)));
        expect(
          (await d.fin.listarDespesas(v))
              .firstWhere((x) => x.id == despesaKm)
              .valorCentavos,
          77700,
        );
        await d.backup.restaurar(d.backup.ler(_bytes(j)), substituir: true);
        expect(
          (await d.fin.listarDespesas(v))
              .firstWhere((x) => x.id == despesaKm)
              .valorCentavos,
          18990,
        );
      },
    );

    test('registros locais ausentes do arquivo são preservados', () async {
      final propria = await d.fin.salvarDespesa(
        v,
        despesa(km: 28200, quando: _dia(14)),
      );
      final cat = await d.fin.criarCategoria(
        TipoLancamento.receita,
        'Aluguel extra',
      );
      final rec = await d.fin.salvarReceita(v, receita(categoria: cat));
      await d.backup.restaurar(d.backup.ler(_bytes(j)), substituir: true);
      expect(
        (await d.fin.listarDespesas(v)).any((x) => x.id == propria),
        isTrue,
      );
      expect((await d.fin.listarReceitas(v)).any((x) => x.id == rec), isTrue);
      expect(
        (await d.fin.listarCategorias()).any((x) => x.id == cat.id),
        isTrue,
      );
    });

    test(
      'substituir não solta odômetro local que o arquivo não traz',
      () async {
        final semKm = _copia(j);
        for (final x in semKm['despesas'] as List) {
          if (x['id'] == despesaKm) x['valorCentavos'] = 1;
        }
        semKm['leituras'] = [
          for (final l in semKm['leituras'] as List)
            if (l['despesaId'] != despesaKm) l,
        ];
        await expectLater(
          d.backup.restaurar(d.backup.ler(_bytes(semKm)), substituir: true),
          throwsA(isA<RestauracaoBloqueada>()),
        );
        expect(await d.registros.odometroAtual(v), 27900);
      },
    );

    test(
      'despesa do arquivo em conflito de odômetro com o histórico local',
      () async {
        await d.registros.registrarLeitura(v, km: 28500, dataHora: _dia(16));
        // Despesa nova de 29.000 km em 14/12, com leitura local posterior de 28.500 km.
        final nova = _copia(j);
        (nova['despesas'] as List).add({
          ...(nova['despesas'] as List).first as Map,
          'id': 'despesa-nova',
          'dataHora': _dia(14).millisecondsSinceEpoch ~/ 1000,
        });
        (nova['leituras'] as List).add({
          'id': 'leitura-nova',
          'criadoEm': 1,
          'atualizadoEm': 1,
          'excluidoEm': null,
          'veiculoId': v,
          'dataHora': _dia(14).millisecondsSinceEpoch ~/ 1000,
          'km': 29000,
          'origem': 'despesa',
          'abastecimentoId': null,
          'manutencaoId': null,
          'despesaId': 'despesa-nova',
          'motivoCorrecao': null,
          'observacao': null,
        });
        final antes = await fotografia(destino);
        await expectLater(
          d.backup.restaurar(d.backup.ler(_bytes(nova))),
          throwsA(isA<RestauracaoBloqueada>()),
        );
        expect(await fotografia(destino), antes);
      },
    );
  });

  group('Formatos 1 a 4 e origem despesa', () {
    Map<String, dynamic> comoV4(Map<String, dynamic> j) {
      final v4 = _copia(j)
        ..['versao'] = 4
        ..remove('categoriasFinanceiras')
        ..remove('despesas')
        ..remove('receitas');
      v4['leituras'] = [
        for (final l in v4['leituras'] as List)
          if (l['origem'] != 'despesa') (l as Map)..remove('despesaId'),
      ];
      return v4;
    }

    test('v4 sem campos novos é aceito e restaura sem financeiro', () async {
      final c = d.backup.ler(_bytes(comoV4(await o.exportarJson())));
      expect(c.versao, 4);
      expect(c.despesas, isEmpty);
      await d.backup.restaurar(c);
      expect(await contar(destino, 'despesas'), 0);
      expect(await contar(destino, 'veiculos'), 1);
    });

    test('v3, v2 e v1 continuam aceitos', () async {
      final base = comoV4(await o.exportarJson());
      final v3 = _copia(base)
        ..['versao'] = 3
        ..remove('lembretes');
      final v2 = _copia(v3)
        ..['versao'] = 2
        ..remove('manutencoes');
      for (final l in v2['leituras'] as List) {
        (l as Map).remove('manutencaoId');
      }
      final v1 = {
        'formato': formatoBackup,
        'versao': 1,
        'veiculos': base['veiculos'],
      };
      for (final j in [v3, v2, v1]) {
        final banco = BancoLocal.comExecutor(NativeDatabase.memory());
        addTearDown(banco.close);
        final amb = _Ambiente(banco);
        await amb.backup.restaurar(amb.backup.ler(_bytes(j)));
        expect(await contar(banco, 'veiculos'), 1);
        expect(await contar(banco, 'despesas'), 0);
      }
    });

    test('origem despesa ou arrays financeiros em formato anterior ao 5 são recusados', () async {
      final base = await o.exportarJson();
      for (final versao in [1, 2, 3, 4]) {
        // Leitura com origem despesa (o formato 1 não tem leituras).
        final a = _copia(comoV4(base))..['versao'] = versao;
        (a['leituras'] as List).add({
          ...(((base['leituras'] as List).firstWhere(
            (l) => l['origem'] == 'despesa',
          )) as Map),
        });
        if (versao > 1) {
          expect(
            () => d.backup.ler(_bytes(a)),
            throwsA(isA<BackupInvalido>()),
            reason: 'origem despesa v$versao',
          );
        }
        // Arrays do formato 5 num formato anterior.
        final b = _copia(base)..['versao'] = versao;
        expect(
          () => d.backup.ler(_bytes(b)),
          throwsA(isA<BackupInvalido>()),
          reason: 'arrays v$versao',
        );
      }
      // Versão futura continua recusada com a mensagem existente.
      final futuro = _copia(base)..['versao'] = 6;
      expect(
        () => d.backup.ler(_bytes(futuro)),
        throwsA(
          isA<BackupInvalido>().having(
            (e) => e.mensagem,
            'mensagem',
            contains('versão mais nova'),
          ),
        ),
      );
    });
  });

  group('Arquivo inválido (estrutura)', () {
    final casos = <String, void Function(Map<String, dynamic>)>{
      'valor zero': (j) => (j['despesas'] as List).first['valorCentavos'] = 0,
      'valor negativo': (j) =>
          (j['receitas'] as List).first['valorCentavos'] = -1,
      'valor decimal': (j) =>
          (j['despesas'] as List).first['valorCentavos'] = 10.5,
      'valor acima do teto': (j) =>
          (j['despesas'] as List).first['valorCentavos'] = 1000000000,
      'duas categorias': (j) => (j['despesas'] as List).last
        ..['categoriaPadrao'] = 'seguro'
        ..['categoriaId'] = 'qualquer',
      'sem categoria': (j) {
        final x = (j['despesas'] as List).first as Map;
        x['categoriaPadrao'] = null;
        x['categoriaId'] = null;
      },
      'categoria inicial desconhecida': (j) =>
          (j['despesas'] as List).last['categoriaPadrao'] = 'combustivel',
      'categoria de receita em despesa': (j) =>
          (j['despesas'] as List).last['categoriaPadrao'] = 'entregas',
      'forma inválida': (j) =>
          (j['despesas'] as List).first['formaPagamento'] = 'cheque',
      'tipo de categoria inválido': (j) =>
          (j['categoriasFinanceiras'] as List).first['tipo'] = 'outro',
      'nome vazio': (j) =>
          (j['categoriasFinanceiras'] as List).first['nome'] = '  ',
      'veículo inexistente': (j) =>
          (j['despesas'] as List).first['veiculoId'] = 'fantasma',
      'id duplicado': (j) => (j['despesas'] as List).last['id'] =
          (j['despesas'] as List).first['id'],
      'array ausente': (j) => j.remove('despesas'),
      'leitura despesa sem despesaId': (j) {
        final l = (j['leituras'] as List).firstWhere(
          (l) => l['origem'] == 'despesa',
        );
        l['despesaId'] = null;
      },
      'despesaId em leitura que não é de despesa': (j) {
        final l = (j['leituras'] as List).firstWhere(
          (l) => l['origem'] != 'despesa',
        );
        l['despesaId'] = (j['despesas'] as List).first['id'];
      },
      'leitura aponta despesa inexistente': (j) {
        final l = (j['leituras'] as List).firstWhere(
          (l) => l['origem'] == 'despesa',
        );
        l['despesaId'] = 'fantasma';
      },
    };
    for (final e in casos.entries) {
      test(e.key, () async {
        final j = _copia(await o.exportarJson());
        e.value(j);
        expect(() => d.backup.ler(_bytes(j)), throwsA(isA<BackupInvalido>()));
      });
    }
  });

  group('Prévia D-R1: recusa integral, banco intacto', () {
    Future<void> recusa(
      Map<String, dynamic> j,
      String origemRecusa, {
      BancoLocal? alvo,
      _Ambiente? amb,
    }) async {
      final a = amb ?? d;
      final b = alvo ?? destino;
      final antes = await fotografia(b);
      final c = a.backup.ler(_bytes(j));
      final previa = await a.backup.prever(c);
      expect(previa.bloqueada, isTrue);
      expect(previa.recusados.map((r) => r.origem), contains(origemRecusa));
      await expectLater(
        a.backup.restaurar(c),
        throwsA(isA<RestauracaoBloqueada>()),
      );
      expect(await fotografia(b), antes);
    }

    test('categoria personalizada inexistente na conta', () async {
      final j = _copia(await o.exportarJson());
      j['categoriasFinanceiras'] = [];
      await recusa(j, 'Despesa');
    });

    test('categoria de tipo incorreto', () async {
      final j = _copia(await o.exportarJson());
      final receitaCat = (j['categoriasFinanceiras'] as List).firstWhere(
        (c) => c['tipo'] == 'receita',
      );
      (j['despesas'] as List).first
        ..['categoriaPadrao'] = null
        ..['categoriaId'] = receitaCat['id'];
      await recusa(j, 'Despesa');
    });

    test('receita com categoria de despesa', () async {
      final j = _copia(await o.exportarJson());
      (j['receitas'] as List).first
        ..['categoriaPadrao'] = null
        ..['categoriaId'] = catDespesa;
      await recusa(j, 'Receita');
    });

    test(
      'nome de categoria igual a inicial, ou duplicado no arquivo',
      () async {
        final j = _copia(await o.exportarJson());
        (j['categoriasFinanceiras'] as List).first['nome'] = 'seguro';
        await recusa(j, 'Categoria');
        final k = _copia(await o.exportarJson());
        (k['categoriasFinanceiras'] as List).add({
          ...(k['categoriasFinanceiras'] as List).first as Map,
          'id': 'outra',
          'nome': 'RASTREADÓR',
        });
        await recusa(k, 'Categoria');
      },
    );

    test('nome de categoria local com outro id, e id de outro tipo', () async {
      await d.fin.criarCategoria(TipoLancamento.despesa, 'Rastreador');
      final j = _copia(await o.exportarJson());
      await recusa(j, 'Categoria');
      // Mesmo id local, tipo diferente, com substituição.
      final alvo = BancoLocal.comExecutor(NativeDatabase.memory());
      addTearDown(alvo.close);
      final amb = _Ambiente(alvo);
      await amb.backup.restaurar(
        amb.backup.ler(_bytes(await o.exportarJson())),
      );
      final k = _copia(await o.exportarJson());
      (k['categoriasFinanceiras'] as List).first['tipo'] = 'receita';
      for (final x in k['despesas'] as List) {
        if (x['categoriaId'] != null) {
          x['categoriaId'] = null;
          x['categoriaPadrao'] = 'seguro';
        }
      }
      final c = amb.backup.ler(_bytes(k));
      final previa = await amb.backup.prever(c, substituir: true);
      expect(previa.recusados.map((r) => r.origem), contains('Categoria'));
    });

    test('id de despesa, receita ou categoria em uso por outra conta', () async {
      final outra = _Ambiente(destino, issuer: 'https://idp', subject: 'b');
      final vb = await outra.carro(placa: 'BBB2B22');
      final j = await o.exportarJson();
      // Em outra conta, com ids iguais aos do arquivo.
      await destino.customStatement(
        'INSERT INTO categorias_financeiras (id, issuer, subject, tipo, nome, nome_normalizado) '
        "VALUES ('$catDespesa', 'https://idp', 'b', 'despesa', 'Outra', 'outra')",
      );
      await recusa(_copia(j), 'Categoria');
      await destino.customStatement(
        "DELETE FROM categorias_financeiras WHERE id = '$catDespesa'",
      );
      final idD = (j['despesas'] as List).first['id'];
      await outra.fin.salvarDespesa(vb, despesa());
      await destino.customStatement("UPDATE despesas SET id = '$idD'");
      await recusa(_copia(j), 'Despesa');
    });

    test('despesa com leitura de outro veículo', () async {
      final v2 = await o.carro(placa: 'XYZ9Z99');
      final j = _copia(await o.exportarJson());
      final l = (j['leituras'] as List).firstWhere(
        (l) => l['despesaId'] == despesaKm,
      );
      l['veiculoId'] = v2;
      await recusa(j, 'Despesa');
    });

    test('duas leituras na mesma despesa', () async {
      final j = _copia(await o.exportarJson());
      final l = (j['leituras'] as List).firstWhere(
        (l) => l['despesaId'] == despesaKm,
      );
      (j['leituras'] as List).add({
        ...l as Map,
        'id': 'leitura-extra',
        'km': 27950,
      });
      await recusa(j, 'Despesa');
    });

    test('estado de exclusão diferente entre despesa e leitura', () async {
      final j = _copia(await o.exportarJson());
      final l = (j['leituras'] as List).firstWhere(
        (l) => l['despesaId'] == despesaKm,
      );
      l['excluidoEm'] = 1700000000;
      await recusa(j, 'Despesa');
    });

    test('leitura que já existe com outra origem ou vínculo local', () async {
      await d.backup.restaurar(d.backup.ler(_bytes(await o.exportarJson())));
      // Local: leitura da despesa passa a ser de OUTRA despesa.
      final j = _copia(await o.exportarJson());
      final outra = (j['despesas'] as List).firstWhere(
        (x) => x['id'] != despesaKm,
      );
      final l = (j['leituras'] as List).firstWhere(
        (l) => l['despesaId'] == despesaKm,
      );
      l['despesaId'] = outra['id'];
      await recusa(j, 'Despesa');
    });

    test('lançamento de veículo conflitante bloqueia todo o arquivo', () async {
      final j = _copia(await o.exportarJson());
      // Mesma placa com outro id no destino.
      final dv = await d.carro();
      expect(dv == v, isFalse);
      final antes = await fotografia(destino);
      final previa = await d.backup.prever(d.backup.ler(_bytes(j)));
      expect(previa.bloqueada, isTrue);
      expect(await fotografia(destino), antes);
    });
  });

  group('Atomicidade e integração', () {
    test('falha no meio da gravação desfaz tudo', () async {
      await destino.customStatement(
        'CREATE TRIGGER falha BEFORE INSERT ON receitas '
        "BEGIN SELECT RAISE(ABORT, 'falha simulada'); END",
      );
      final antes = await fotografia(destino);
      await expectLater(
        d.backup.restaurar(d.backup.ler(_bytes(await o.exportarJson()))),
        throwsA(anything),
      );
      expect(await fotografia(destino), antes);
      expect(await contar(destino, 'veiculos'), 0);
    });

    test(
      'lembretes e leituras históricas seguem íntegros no round-trip',
      () async {
        final lem = LembretesLocais(o.registros);
        await lem.salvar(
          v,
          DadosLembrete(
            titulo: 'Troca',
            odometroAlvoKm: 30000,
            antecedenciaKm: 500,
          ),
        );
        final j = await o.exportarJson();
        await d.backup.restaurar(d.backup.ler(_bytes(j)));
        expect(await contar(destino, 'lembretes'), 1);
        final revisao =
            (await destino
                    .customSelect('SELECT revisao_criterios r FROM lembretes')
                    .getSingle())
                .read<int>('r');
        // Re-restaurar (com e sem substituir) não mexe na revisão: monotônica.
        await d.backup.restaurar(d.backup.ler(_bytes(j)), substituir: true);
        expect(
          (await destino
                  .customSelect('SELECT revisao_criterios r FROM lembretes')
                  .getSingle())
              .read<int>('r'),
          revisao,
        );
        expect(
          await contar(
            destino,
            'leituras_odometro',
            "origem IN ('inicial','despesa')",
          ),
          await contar(
                origem,
                'leituras_odometro',
                "origem IN ('inicial','despesa')",
              ) -
              1, // marca de exclusão por edição, fora do arquivo
        );
      },
    );

    test(
      'inativar e recuperar o veículo preserva e reexporta o financeiro',
      () async {
        await o.veiculos.inativar(v);
        expect(await contar(origem, 'despesas'), 4);
        expect(await contar(origem, 'receitas'), 2);
        // Veículo inativo continua no backup com seus lançamentos.
        final j = await o.exportarJson();
        expect(j['despesas'], hasLength(4));
        await d.backup.restaurar(d.backup.ler(_bytes(j)));
        expect(await d.fin.listarDespesas(v), hasLength(3));
        await o.veiculos.recuperar(v);
        expect((await o.fin.listarDespesas(v)), hasLength(3));
      },
    );
  });
}
