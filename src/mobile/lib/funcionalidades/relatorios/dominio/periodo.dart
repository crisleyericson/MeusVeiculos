/// Período de análise dos relatórios: dias inteiros no fuso local, com início
/// inclusivo e fim exclusivo.
library;

enum TipoPeriodo {
  mensal('Mensal'),
  anual('Anual'),
  personalizado('Personalizado'),
  tudo('Tudo');

  const TipoPeriodo(this.rotulo);
  final String rotulo;
}

DateTime inicioDoDiaLocal(DateTime d) => DateTime(d.year, d.month, d.day);

int _diasNoMes(int ano, int mes) => DateTime(ano, mes + 1, 0).day;

int _dias(DateTime a, DateTime b) => DateTime.utc(
  b.year,
  b.month,
  b.day,
).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

class Periodo {
  const Periodo._(this.tipo, this.inicio, this.fimExclusivo);

  factory Periodo.mensal(int ano, int mes) =>
      Periodo._(TipoPeriodo.mensal, DateTime(ano, mes), DateTime(ano, mes + 1));

  factory Periodo.anual(int ano) =>
      Periodo._(TipoPeriodo.anual, DateTime(ano), DateTime(ano + 1));

  /// [fim] é o último dia, inclusive. Exige [inicio] ≤ [fim].
  factory Periodo.personalizado(DateTime inicio, DateTime fim) {
    final i = inicioDoDiaLocal(inicio);
    final f = inicioDoDiaLocal(fim);
    if (f.isBefore(i)) {
      throw ArgumentError('A data final não pode ser anterior à inicial.');
    }
    return Periodo._(
      TipoPeriodo.personalizado,
      i,
      DateTime(f.year, f.month, f.day + 1),
    );
  }

  factory Periodo.tudo() =>
      Periodo._(TipoPeriodo.tudo, DateTime(1900), DateTime(9999));

  final TipoPeriodo tipo;
  final DateTime inicio;
  final DateTime fimExclusivo;

  bool contem(DateTime d) => !d.isBefore(inicio) && d.isBefore(fimExclusivo);

  /// Último dia, inclusive.
  DateTime get ultimoDia =>
      DateTime(fimExclusivo.year, fimExclusivo.month, fimExclusivo.day - 1);

  bool emAndamento(DateTime agora) => contem(agora);

  /// Período realmente equivalente para comparação, ou nulo (tudo).
  ///
  /// Em andamento, compara só os dias já decorridos (mês: dia 1 até o mesmo
  /// dia do mês anterior, limitado ao seu último dia; ano: 1º/jan até o mesmo
  /// dia e mês do ano anterior, 29/fev → 28/fev). Concluído, o período
  /// anterior completo. Personalizado: a mesma quantidade de dias antes.
  Periodo? anteriorEquivalente(DateTime agora) {
    final hoje = inicioDoDiaLocal(agora);
    final decorrido = emAndamento(agora);
    switch (tipo) {
      case TipoPeriodo.tudo:
        return null;
      case TipoPeriodo.mensal:
        final ini = DateTime(inicio.year, inicio.month - 1);
        final cheio = DateTime(inicio.year, inicio.month);
        if (!decorrido) return Periodo._(tipo, ini, cheio);
        final dia = hoje.day.clamp(1, _diasNoMes(ini.year, ini.month));
        return Periodo._(tipo, ini, DateTime(ini.year, ini.month, dia + 1));
      case TipoPeriodo.anual:
        final ini = DateTime(inicio.year - 1);
        if (!decorrido) return Periodo._(tipo, ini, DateTime(inicio.year));
        final dia = hoje.day.clamp(1, _diasNoMes(ini.year, hoje.month));
        return Periodo._(tipo, ini, DateTime(ini.year, hoje.month, dia + 1));
      case TipoPeriodo.personalizado:
        final fimEfetivo = decorrido
            ? DateTime(hoje.year, hoje.month, hoje.day + 1)
            : fimExclusivo;
        final n = _dias(inicio, fimEfetivo);
        return Periodo._(
          tipo,
          DateTime(inicio.year, inicio.month, inicio.day - n),
          inicio,
        );
    }
  }

  @override
  bool operator ==(Object other) =>
      other is Periodo &&
      other.tipo == tipo &&
      other.inicio == inicio &&
      other.fimExclusivo == fimExclusivo;

  @override
  int get hashCode => Object.hash(tipo, inicio, fimExclusivo);
}
