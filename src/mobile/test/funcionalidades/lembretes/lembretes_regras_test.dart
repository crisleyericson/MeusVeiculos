import 'package:flutter_test/flutter_test.dart';
import 'package:meus_veiculos/funcionalidades/lembretes/dominio/lembretes.dart';
import 'package:meus_veiculos/funcionalidades/lembretes/dominio/lembretes_regras.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/manutencoes.dart';
import 'package:meus_veiculos/funcionalidades/veiculos/dominio/registros.dart';

Lembrete _lembrete({
  String id = 'l1',
  String titulo = 'Troca de óleo',
  DateTime? dataAlvo,
  int? odometroAlvoKm,
  int? antecedenciaDias = antecedenciaPadraoDias,
  int? antecedenciaKm = antecedenciaPadraoKm,
  int? recorrenciaDias,
  int? recorrenciaMeses,
  int? recorrenciaKm,
  DateTime? concluidoEm,
  DateTime? criadoEm,
}) => Lembrete(
  id: id,
  veiculoId: 'v1',
  criadoEm: criadoEm ?? DateTime(2026, 12, 1),
  atualizadoEm: criadoEm ?? DateTime(2026, 12, 1),
  titulo: titulo,
  dataAlvo: dataAlvo,
  odometroAlvoKm: odometroAlvoKm,
  antecedenciaDias: antecedenciaDias,
  antecedenciaKm: antecedenciaKm,
  recorrenciaDias: recorrenciaDias,
  recorrenciaMeses: recorrenciaMeses,
  recorrenciaKm: recorrenciaKm,
  categoriaManutencao: CategoriaManutencao.oleo,
  concluidoEm: concluidoEm,
);

void main() {
  group('validarDadosLembrete', () {
    test('recusa título vazio ou ausência de critério', () {
      expect(
        () => validarDadosLembrete(const DadosLembrete(titulo: '   ')),
        throwsA(isA<RegistroInvalido>()),
      );
      expect(
        () => validarDadosLembrete(const DadosLembrete(titulo: 'Seguro')),
        throwsA(isA<RegistroInvalido>()),
      );
    });

    test('recusa valores negativos, horário fora da faixa ou zero em antecedência/recorrência', () {
      expect(
        () => validarDadosLembrete(
          const DadosLembrete(titulo: 'Óleo', odometroAlvoKm: -1),
        ),
        throwsA(isA<RegistroInvalido>()),
      );
      expect(
        () => validarDadosLembrete(
          DadosLembrete(
            titulo: 'IPVA',
            dataAlvo: DateTime(2027, 1, 10),
            horaNotificacaoMinutos: 1440,
          ),
        ),
        throwsA(isA<RegistroInvalido>()),
      );
      expect(
        () => validarDadosLembrete(
          DadosLembrete(
            titulo: 'IPVA',
            dataAlvo: DateTime(2027, 1, 10),
            antecedenciaDias: 0,
          ),
        ),
        throwsA(isA<RegistroInvalido>()),
      );
      expect(
        () => validarDadosLembrete(
          const DadosLembrete(
            titulo: 'Óleo',
            odometroAlvoKm: 10000,
            recorrenciaKm: 0,
          ),
        ),
        throwsA(isA<RegistroInvalido>()),
      );
    });
  });

  group('avaliarLembrete (L1, RN-05)', () {
    final hoje = DateTime(2026, 12, 22, 15, 30);

    test('avalia emDia, proximo e vencido por data com padrão de 7 dias', () {
      final emDia = avaliarLembrete(
        _lembrete(dataAlvo: DateTime(2026, 12, 30)),
        hoje: hoje,
      );
      expect(emDia.status, StatusLembrete.emDia);
      expect(emDia.diasRestantes, 8);

      final proximo = avaliarLembrete(
        _lembrete(dataAlvo: DateTime(2026, 12, 29)),
        hoje: hoje,
      );
      expect(proximo.status, StatusLembrete.proximo);
      expect(proximo.diasRestantes, 7);

      final vencidoHoje = avaliarLembrete(
        _lembrete(dataAlvo: DateTime(2026, 12, 22)),
        hoje: hoje,
      );
      expect(vencidoHoje.status, StatusLembrete.vencido);
      expect(vencidoHoje.diasRestantes, 0);
    });

    test('antecedência desabilitada passa direto de emDia para vencido', () {
      final amanha = avaliarLembrete(
        _lembrete(dataAlvo: DateTime(2026, 12, 23), antecedenciaDias: null),
        hoje: hoje,
      );
      expect(amanha.status, StatusLembrete.emDia);

      final porKm = avaliarLembrete(
        _lembrete(odometroAlvoKm: 10000, antecedenciaKm: null),
        hoje: hoje,
        odometroAtualKm: 9999,
      );
      expect(porKm.status, StatusLembrete.emDia);
    });

    test('quando ambos existem, prevalece o primeiro critério atingido', () {
      final l = _lembrete(
        dataAlvo: DateTime(2027, 2, 1),
        odometroAlvoKm: 25000,
      );

      final proximoKm = avaliarLembrete(l, hoje: hoje, odometroAtualKm: 24800);
      expect(proximoKm.status, StatusLembrete.proximo);
      expect(proximoKm.criterioPrincipal, CriterioLembrete.odometro);

      final vencidoKm = avaliarLembrete(l, hoje: hoje, odometroAtualKm: 25000);
      expect(vencidoKm.status, StatusLembrete.vencido);
      expect(vencidoKm.criterioPrincipal, CriterioLembrete.odometro);

      final ambosVencidos = avaliarLembrete(
        _lembrete(dataAlvo: DateTime(2026, 12, 20), odometroAlvoKm: 25000),
        hoje: hoje,
        odometroAtualKm: 25100,
      );
      expect(ambosVencidos.status, StatusLembrete.vencido);
      expect(ambosVencidos.criterioPrincipal, CriterioLembrete.ambos);
    });

    test('lembrete concluído mantém status concluido', () {
      final av = avaliarLembrete(
        _lembrete(
          dataAlvo: DateTime(2026, 12, 1),
          concluidoEm: DateTime(2026, 12, 20),
        ),
        hoje: hoje,
      );
      expect(av.status, StatusLembrete.concluido);
    });
  });

  group('recorrência e virada de mês (L2)', () {
    test('virada de mês em último dia e ano bissexto', () {
      // 31/01/2027 (não bissexto) + 1 mês → 28/02/2027
      expect(somarMesesCivil(DateTime(2027, 1, 31), 1), DateTime(2027, 2, 28));
      // 31/01/2028 (bissexto) + 1 mês → 29/02/2028
      expect(somarMesesCivil(DateTime(2028, 1, 31), 1), DateTime(2028, 2, 29));
      // 31/03/2027 + 1 mês → 30/04/2027
      expect(somarMesesCivil(DateTime(2027, 3, 31), 1), DateTime(2027, 4, 30));
      // 29/02/2028 + 12 meses → 28/02/2029
      expect(somarMesesCivil(DateTime(2028, 2, 29), 12), DateTime(2029, 2, 28));
      // 31/08/2026 + 6 meses → 28/02/2027
      expect(somarMesesCivil(DateTime(2026, 8, 31), 6), DateTime(2027, 2, 28));
    });

    test(
      'calcula próximo vencimento a partir da data e km reais da conclusão',
      () {
        final original = _lembrete(
          dataAlvo: DateTime(2027, 1, 15),
          odometroAlvoKm: 28000,
          recorrenciaMeses: 6,
          recorrenciaKm: 5000,
        );
        final proximo = calcularProximoVencimento(
          original,
          DadosConclusaoLembrete(
            dataConclusao: DateTime(2027, 1, 31, 14, 0),
            odometroConclusaoKm: 28400,
          ),
        );
        expect(proximo, isNotNull);
        expect(proximo!.dataAlvo, DateTime(2027, 7, 31));
        expect(proximo.odometroAlvoKm, 33400);
        expect(proximo.antecedenciaDias, antecedenciaPadraoDias);
        expect(proximo.antecedenciaKm, antecedenciaPadraoKm);
      },
    );

    test('exige odômetro real na conclusão quando recorrente por km', () {
      final original = _lembrete(odometroAlvoKm: 20000, recorrenciaKm: 5000);
      expect(
        () => calcularProximoVencimento(
          original,
          DadosConclusaoLembrete(dataConclusao: DateTime(2027, 1, 10)),
        ),
        throwsA(isA<RegistroInvalido>()),
      );
    });
  });

  group('ordenarLembretesPrioritarios (L6)', () {
    test('ordena vencidos primeiro, próximos depois e emDia por urgência', () {
      final hoje = DateTime(2026, 12, 22);
      final lista = [
        avaliarLembrete(
          _lembrete(id: 'emdia', dataAlvo: DateTime(2027, 1, 20)),
          hoje: hoje,
        ),
        avaliarLembrete(
          _lembrete(id: 'prox2', dataAlvo: DateTime(2026, 12, 28)),
          hoje: hoje,
        ),
        avaliarLembrete(
          _lembrete(id: 'venc1', dataAlvo: DateTime(2026, 12, 10)),
          hoje: hoje,
        ),
        avaliarLembrete(
          _lembrete(id: 'prox1', dataAlvo: DateTime(2026, 12, 24)),
          hoje: hoje,
        ),
        avaliarLembrete(
          _lembrete(id: 'venc2', dataAlvo: DateTime(2026, 12, 21)),
          hoje: hoje,
        ),
      ];
      final ordenados = ordenarLembretesPrioritarios(lista);
      expect(ordenados.map((e) => e.lembrete.id), [
        'venc1',
        'venc2',
        'prox1',
        'prox2',
        'emdia',
      ]);
    });
  });

  group(
    'diferencaDiasCivis (horário de verão, virada de mês e ano bissexto)',
    () {
      test('calcula diferença civil exata independentemente de horas/offset locais (DST 23h/25h)', () {
        // Simula meias-noites e horários distintos em dias adjacentes (como ocorre
        // em transições de horário de verão onde a diferença em horas é 23h ou 25h).
        expect(
          diferencaDiasCivis(
            DateTime(2026, 10, 19, 0, 0),
            DateTime(2026, 10, 18, 23, 59),
          ),
          1,
        );
        expect(
          diferencaDiasCivis(
            DateTime(2026, 10, 18, 23, 59),
            DateTime(2026, 10, 18, 0, 0),
          ),
          0,
        );
        expect(
          diferencaDiasCivis(
            DateTime(2026, 10, 17, 23, 0),
            DateTime(2026, 10, 18, 1, 0),
          ),
          -1,
        );
      });

      test('trata virada de mês e ano bissexto corretamente', () {
        // Ano não bissexto (2027): 28/02 -> 01/03 = 1 dia.
        expect(
          diferencaDiasCivis(DateTime(2027, 3, 1), DateTime(2027, 2, 28)),
          1,
        );
        // Ano bissexto (2028): 28/02 -> 01/03 = 2 dias; 29/02 -> 01/03 = 1 dia.
        expect(
          diferencaDiasCivis(DateTime(2028, 3, 1), DateTime(2028, 2, 28)),
          2,
        );
        expect(
          diferencaDiasCivis(DateTime(2028, 3, 1), DateTime(2028, 2, 29)),
          1,
        );
        // 29/02/2028 + 12 meses = 28/02/2029.
        expect(
          somarMesesCivil(DateTime(2028, 2, 29), 12),
          DateTime(2029, 2, 28),
        );
        // 31/01/2028 + 1 mês = 29/02/2028 (bissexto).
        expect(
          somarMesesCivil(DateTime(2028, 1, 31), 1),
          DateTime(2028, 2, 29),
        );
        // 31/01/2027 + 1 mês = 28/02/2027 (não bissexto).
        expect(
          somarMesesCivil(DateTime(2027, 1, 31), 1),
          DateTime(2027, 2, 28),
        );
      });
    },
  );
}
