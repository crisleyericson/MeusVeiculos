/// Domínio de lembretes e vencimentos por veículo, independente de
/// persistência e interface.
library;

import '../../veiculos/dominio/manutencoes.dart';

/// Padrão aprovado (L1): 7 dias de antecedência para vencimentos por data.
const antecedenciaPadraoDias = 7;

/// Padrão aprovado (L1): 200 km de antecedência para vencimentos por odômetro.
const antecedenciaPadraoKm = 200;

/// Padrão aprovado (L3): 08:00 (480 minutos desde 00:00) para lembretes por data.
const horarioPadraoNotificacaoMinutos = 8 * 60;

enum StatusLembrete {
  vencido('Vencido'),
  proximo('Próximo'),
  emDia('Em dia'),
  concluido('Concluído');

  const StatusLembrete(this.rotulo);
  final String rotulo;
}

enum CriterioLembrete { data, odometro, ambos }

class DadosLembrete {
  const DadosLembrete({
    required this.titulo,
    this.observacao,
    this.dataAlvo,
    this.horaNotificacaoMinutos = horarioPadraoNotificacaoMinutos,
    this.odometroAlvoKm,
    this.antecedenciaDias,
    this.antecedenciaKm,
    this.recorrenciaDias,
    this.recorrenciaMeses,
    this.recorrenciaKm,
    this.categoriaManutencao,
    this.manutencaoOrigemId,
  });

  final String titulo;
  final String? observacao;

  /// Data civil alvo (sem horário relevante; horário vive em [horaNotificacaoMinutos]).
  final DateTime? dataAlvo;

  /// Minutos desde 00:00 (0..1439). Padrão 480 (08:00).
  final int horaNotificacaoMinutos;

  final int? odometroAlvoKm;

  /// Nulo indica antecedência por data desabilitada individualmente.
  final int? antecedenciaDias;

  /// Nulo indica antecedência por odômetro desabilitada individualmente.
  final int? antecedenciaKm;

  final int? recorrenciaDias;
  final int? recorrenciaMeses;
  final int? recorrenciaKm;

  final CategoriaManutencao? categoriaManutencao;
  final String? manutencaoOrigemId;

  bool get recorrente =>
      recorrenciaDias != null ||
      recorrenciaMeses != null ||
      recorrenciaKm != null;

  bool get recorrentePorData =>
      recorrenciaDias != null || recorrenciaMeses != null;

  bool get recorrentePorKm => recorrenciaKm != null;

  int get horaNotificacao => horaNotificacaoMinutos ~/ 60;
  int get minutoNotificacao => horaNotificacaoMinutos % 60;
}

class Lembrete extends DadosLembrete {
  const Lembrete({
    required this.id,
    required this.veiculoId,
    required this.criadoEm,
    required this.atualizadoEm,
    required super.titulo,
    super.observacao,
    super.dataAlvo,
    super.horaNotificacaoMinutos,
    super.odometroAlvoKm,
    super.antecedenciaDias,
    super.antecedenciaKm,
    super.recorrenciaDias,
    super.recorrenciaMeses,
    super.recorrenciaKm,
    super.categoriaManutencao,
    super.manutencaoOrigemId,
    this.manutencaoConclusaoId,
    this.lembreteOrigemId,
    this.concluidoEm,
    this.odometroConclusaoKm,
    this.notificadoProximoEm,
    this.notificadoVencidoEm,
    this.revisaoCriterios = 1,
  });

  final String id;
  final String veiculoId;
  final DateTime criadoEm;
  final DateTime atualizadoEm;
  final String? manutencaoConclusaoId;
  final String? lembreteOrigemId;
  final DateTime? concluidoEm;
  final int? odometroConclusaoKm;
  final DateTime? notificadoProximoEm;
  final DateTime? notificadoVencidoEm;

  /// Revisão persistente de vigência (metadado técnico local; ver tabela).
  final int revisaoCriterios;

  bool get concluido => concluidoEm != null;
}

class DadosConclusaoLembrete {
  const DadosConclusaoLembrete({
    required this.dataConclusao,
    this.odometroConclusaoKm,
    this.manutencaoConclusaoId,
  });

  final DateTime dataConclusao;
  final int? odometroConclusaoKm;
  final String? manutencaoConclusaoId;
}

class AvaliacaoLembrete {
  const AvaliacaoLembrete({
    required this.lembrete,
    required this.status,
    this.criterioPrincipal,
    this.diasRestantes,
    this.kmRestantes,
    this.statusData,
    this.statusOdometro,
  });

  final Lembrete lembrete;
  final StatusLembrete status;
  final CriterioLembrete? criterioPrincipal;

  /// Negativo quando vencido; 0 no dia do vencimento.
  final int? diasRestantes;

  /// Negativo quando ultrapassado; 0 quando atingido.
  final int? kmRestantes;

  final StatusLembrete? statusData;
  final StatusLembrete? statusOdometro;
}
