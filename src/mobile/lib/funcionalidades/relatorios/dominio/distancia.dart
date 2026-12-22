import '../../veiculos/dominio/registros.dart';

/// Distância percorrida em um período (R6).
class DistanciaPeriodo {
  const DistanciaPeriodo({this.km, this.ajustes = 0});

  /// Nulo quando não há como determinar (indisponível).
  final int? km;

  /// Regressões e correções de odômetro, que não contam como deslocamento.
  final int ajustes;

  static const indisponivel = DistanciaPeriodo();

  bool get disponivel => km != null;

  /// Com ajuste, o deslocamento entre as leituras não é conhecido: o valor
  /// pode estar subestimado.
  bool get estimada => disponivel && ajustes > 0;

  /// Disponível, sem ajustes e positiva: base do custo por km.
  bool get confiavel => disponivel && ajustes == 0 && km! > 0;
}

/// Função única de distância, usada pelo Início e pelos Relatórios.
///
/// Base: a última leitura estritamente antes de [inicio]; sem ela, a primeira
/// leitura do período. Cada leitura seguinte soma `km − anterior` quando não
/// é correção e não recua. Regressão ou correção que muda o km é ajuste: soma
/// zero e o novo km passa a ser a base. Leituras repetidas somam zero.
/// [leituras] pode vir em qualquer ordem; o empate de data respeita a ordem
/// de entrada invertida (a lista do repositório vem do mais recente ao mais
/// antigo).
DistanciaPeriodo calcularDistancia(
  Iterable<Leitura> leituras,
  DateTime inicio,
  DateTime fimExclusivo,
) => calcularDistanciaOrdenada(
  ordenarLeiturasCronologicamente(leituras),
  inicio,
  fimExclusivo,
);

/// Ordena uma vez, do mais antigo ao mais recente. O empate de data respeita
/// a ordem de entrada invertida (a lista do repositório vem do mais recente
/// ao mais antigo). Use com [calcularDistanciaOrdenada] ao calcular vários
/// períodos sobre as mesmas leituras.
List<Leitura> ordenarLeiturasCronologicamente(Iterable<Leitura> leituras) {
  final entrada = leituras.toList().reversed.toList();
  final ordem = List<int>.generate(entrada.length, (i) => i)
    ..sort((a, b) {
      final c = entrada[a].dataHora.compareTo(entrada[b].dataHora);
      return c != 0 ? c : a.compareTo(b);
    });
  return [for (final i in ordem) entrada[i]];
}

/// Igual a [calcularDistancia], mas exige [ordenadas] já em ordem
/// cronológica (ver [ordenarLeiturasCronologicamente]).
DistanciaPeriodo calcularDistanciaOrdenada(
  List<Leitura> ordenadas,
  DateTime inicio,
  DateTime fimExclusivo,
) {
  final antes = [
    for (final l in ordenadas)
      if (l.dataHora.isBefore(inicio)) l,
  ];
  final dentro = [
    for (final l in ordenadas)
      if (!l.dataHora.isBefore(inicio) && l.dataHora.isBefore(fimExclusivo)) l,
  ];
  int anterior;
  Iterable<Leitura> seguintes;
  if (antes.isNotEmpty) {
    if (dentro.isEmpty) return DistanciaPeriodo.indisponivel;
    anterior = antes.last.km;
    seguintes = dentro;
  } else {
    if (dentro.length < 2) return DistanciaPeriodo.indisponivel;
    anterior = dentro.first.km;
    seguintes = dentro.skip(1);
  }
  var soma = 0;
  var ajustes = 0;
  for (final l in seguintes) {
    final corrige = l.motivoCorrecao != null && l.km != anterior;
    if (corrige || l.km < anterior) {
      ajustes++;
    } else {
      soma += l.km - anterior;
    }
    anterior = l.km;
  }
  return DistanciaPeriodo(km: soma, ajustes: ajustes);
}
