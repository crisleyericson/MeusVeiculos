/// Regras puras de avaliação, ordenação, validação e recorrência de lembretes.
library;

import '../../veiculos/dominio/registros.dart' show RegistroInvalido;
import 'lembretes.dart';

/// Normaliza um [DateTime] para data civil local (meia-noite).
DateTime dataCivil(DateTime data) => DateTime(data.year, data.month, data.day);

/// Diferença em dias civis entre [alvo] e [base] (`alvo - base`), imune a
/// transições de horário de verão (dias locais com 23h ou 25h).
int diferencaDiasCivis(DateTime alvo, DateTime base) {
  final alvoUtc = DateTime.utc(alvo.year, alvo.month, alvo.day);
  final baseUtc = DateTime.utc(base.year, base.month, base.day);
  return alvoUtc.difference(baseUtc).inDays;
}

/// Último dia válido do mês civil [mes] (1..12) em [ano], tratando anos bissextos.
int ultimoDiaDoMes(int ano, int mes) => DateTime(ano, mes + 1, 0).day;

/// Soma [meses] à data civil [base], ajustando o dia para o último dia válido
/// do mês de destino (ex.: 31/01 + 1 mês → 28/02 ou 29/02 em ano bissexto).
DateTime somarMesesCivil(DateTime base, int meses) {
  final totalMeses = (base.year * 12 + (base.month - 1)) + meses;
  final ano = totalMeses ~/ 12;
  final mes = totalMeses % 12 + 1;
  final maxDia = ultimoDiaDoMes(ano, mes);
  final dia = base.day > maxDia ? maxDia : base.day;
  return DateTime(ano, mes, dia);
}

/// Soma [dias] em calendário civil (imune a transições de horário de verão).
DateTime somarDiasCivil(DateTime base, int dias) =>
    DateTime(base.year, base.month, base.day + dias);

/// Valida os campos de entrada de um lembrete antes da persistência.
void validarDadosLembrete(DadosLembrete dados) {
  if (dados.titulo.trim().isEmpty) {
    throw const RegistroInvalido('Informe o título do lembrete.');
  }
  if (dados.dataAlvo == null && dados.odometroAlvoKm == null) {
    throw const RegistroInvalido(
      'Informe uma data, uma quilometragem ou ambos.',
    );
  }
  if (dados.odometroAlvoKm != null && dados.odometroAlvoKm! < 0) {
    throw const RegistroInvalido('A quilometragem alvo não pode ser negativa.');
  }
  if (dados.horaNotificacaoMinutos < 0 || dados.horaNotificacaoMinutos > 1439) {
    throw const RegistroInvalido('Horário de notificação inválido.');
  }
  if (dados.antecedenciaDias != null && dados.antecedenciaDias! < 1) {
    throw const RegistroInvalido(
      'A antecedência em dias deve ser maior que zero.',
    );
  }
  if (dados.antecedenciaKm != null && dados.antecedenciaKm! < 1) {
    throw const RegistroInvalido(
      'A antecedência em km deve ser maior que zero.',
    );
  }
  if (dados.recorrenciaDias != null && dados.recorrenciaDias! < 1) {
    throw const RegistroInvalido(
      'A recorrência em dias deve ser maior que zero.',
    );
  }
  if (dados.recorrenciaMeses != null && dados.recorrenciaMeses! < 1) {
    throw const RegistroInvalido(
      'A recorrência em meses deve ser maior que zero.',
    );
  }
  if (dados.recorrenciaKm != null && dados.recorrenciaKm! < 1) {
    throw const RegistroInvalido(
      'A recorrência em km deve ser maior que zero.',
    );
  }
}

int _severidade(StatusLembrete? status) => switch (status) {
  StatusLembrete.vencido => 3,
  StatusLembrete.proximo => 2,
  StatusLembrete.emDia => 1,
  StatusLembrete.concluido => 0,
  null => 0,
};

/// Avalia dinamicamente o status de [lembrete] a partir da data civil [hoje] e
/// do [odometroAtualKm] real do veículo (L1, L5, RN-05).
AvaliacaoLembrete avaliarLembrete(
  Lembrete lembrete, {
  required DateTime hoje,
  int? odometroAtualKm,
}) {
  if (lembrete.concluido) {
    return AvaliacaoLembrete(
      lembrete: lembrete,
      status: StatusLembrete.concluido,
    );
  }

  final hojeCivil = dataCivil(hoje);
  int? diasRestantes;
  StatusLembrete? statusData;
  if (lembrete.dataAlvo != null) {
    diasRestantes = diferencaDiasCivis(lembrete.dataAlvo!, hojeCivil);
    if (diasRestantes <= 0) {
      statusData = StatusLembrete.vencido;
    } else if (lembrete.antecedenciaDias != null &&
        diasRestantes <= lembrete.antecedenciaDias!) {
      statusData = StatusLembrete.proximo;
    } else {
      statusData = StatusLembrete.emDia;
    }
  }

  int? kmRestantes;
  StatusLembrete? statusOdometro;
  if (lembrete.odometroAlvoKm != null) {
    if (odometroAtualKm != null) {
      kmRestantes = lembrete.odometroAlvoKm! - odometroAtualKm;
      if (kmRestantes <= 0) {
        statusOdometro = StatusLembrete.vencido;
      } else if (lembrete.antecedenciaKm != null &&
          kmRestantes <= lembrete.antecedenciaKm!) {
        statusOdometro = StatusLembrete.proximo;
      } else {
        statusOdometro = StatusLembrete.emDia;
      }
    } else {
      statusOdometro = StatusLembrete.emDia;
    }
  }

  final sevData = _severidade(statusData);
  final sevKm = _severidade(statusOdometro);

  final StatusLembrete statusFinal;
  final CriterioLembrete? criterio;
  if (sevData > sevKm) {
    statusFinal = statusData!;
    criterio = CriterioLembrete.data;
  } else if (sevKm > sevData) {
    statusFinal = statusOdometro!;
    criterio = CriterioLembrete.odometro;
  } else if (sevData > 0 && sevKm > 0) {
    statusFinal = statusData!;
    criterio = CriterioLembrete.ambos;
  } else {
    statusFinal = StatusLembrete.emDia;
    criterio = null;
  }

  return AvaliacaoLembrete(
    lembrete: lembrete,
    status: statusFinal,
    criterioPrincipal: criterio,
    diasRestantes: diasRestantes,
    kmRestantes: kmRestantes,
    statusData: statusData,
    statusOdometro: statusOdometro,
  );
}

int _ordemGrupo(StatusLembrete status) => switch (status) {
  StatusLembrete.vencido => 0,
  StatusLembrete.proximo => 1,
  StatusLembrete.emDia => 2,
  StatusLembrete.concluido => 3,
};

/// Ordena lembretes ativos por prioridade (L6): vencidos primeiro, próximos
/// depois e demais por urgência, sem inventar taxa de km/dia (L5).
List<AvaliacaoLembrete> ordenarLembretesPrioritarios(
  Iterable<AvaliacaoLembrete> avaliacoes,
) {
  final lista = avaliacoes.toList()
    ..sort((a, b) {
      final grupo = _ordemGrupo(a.status).compareTo(_ordemGrupo(b.status));
      if (grupo != 0) return grupo;

      // Dentro do mesmo status, compara margem real de data quando ambos têm.
      final aTemData = a.diasRestantes != null;
      final bTemData = b.diasRestantes != null;
      if (aTemData && bTemData) {
        final cmpDias = a.diasRestantes!.compareTo(b.diasRestantes!);
        if (cmpDias != 0) return cmpDias;
      } else if (aTemData != bTemData) {
        // Quando apenas um tem data civil e ambos estão no mesmo grupo de status,
        // quem tem data definida aparece primeiro de forma determinística.
        return aTemData ? -1 : 1;
      }

      // Depois compara margem real em km quando ambos têm.
      final aTemKm = a.kmRestantes != null;
      final bTemKm = b.kmRestantes != null;
      if (aTemKm && bTemKm) {
        final cmpKm = a.kmRestantes!.compareTo(b.kmRestantes!);
        if (cmpKm != 0) return cmpKm;
      }

      final cmpCriado = a.lembrete.criadoEm.compareTo(b.lembrete.criadoEm);
      if (cmpCriado != 0) return cmpCriado;
      return a.lembrete.id.compareTo(b.lembrete.id);
    });
  return lista;
}

/// Calcula o próximo lembrete a partir da data e quilometragem reais da
/// conclusão (L2). Retorna `null` se [original] não for recorrente.
DadosLembrete? calcularProximoVencimento(
  Lembrete original,
  DadosConclusaoLembrete conclusao,
) {
  if (!original.recorrente) return null;

  DateTime? proximaData;
  if (original.recorrentePorData) {
    var base = dataCivil(conclusao.dataConclusao);
    if (original.recorrenciaMeses != null) {
      base = somarMesesCivil(base, original.recorrenciaMeses!);
    }
    if (original.recorrenciaDias != null) {
      base = somarDiasCivil(base, original.recorrenciaDias!);
    }
    proximaData = base;
  }

  int? proximoKm;
  if (original.recorrentePorKm) {
    final kmBase = conclusao.odometroConclusaoKm;
    if (kmBase == null || kmBase < 0) {
      throw const RegistroInvalido(
        'Informe a quilometragem real da conclusão para calcular o próximo lembrete.',
      );
    }
    proximoKm = kmBase + original.recorrenciaKm!;
  }

  return DadosLembrete(
    titulo: original.titulo,
    observacao: original.observacao,
    dataAlvo: proximaData,
    horaNotificacaoMinutos: original.horaNotificacaoMinutos,
    odometroAlvoKm: proximoKm,
    antecedenciaDias: proximaData != null ? original.antecedenciaDias : null,
    antecedenciaKm: proximoKm != null ? original.antecedenciaKm : null,
    recorrenciaDias: original.recorrenciaDias,
    recorrenciaMeses: original.recorrenciaMeses,
    recorrenciaKm: original.recorrenciaKm,
    categoriaManutencao: original.categoriaManutencao,
  );
}
