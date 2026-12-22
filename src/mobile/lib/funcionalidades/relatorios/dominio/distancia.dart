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
  // Busca binária: só as leituras do período são percorridas, não o histórico
  // inteiro. [de, ate) é a fatia do período; de-1 é a última leitura anterior.
  final de = _primeiroIndiceNaoAntes(ordenadas, inicio);
  final ate = _primeiroIndiceNaoAntes(ordenadas, fimExclusivo);
  final dentro = ate > de ? ate - de : 0;
  int anterior;
  int primeiroSeguinte;
  if (de > 0) {
    if (dentro == 0) return DistanciaPeriodo.indisponivel;
    anterior = ordenadas[de - 1].km;
    primeiroSeguinte = de;
  } else {
    if (dentro < 2) return DistanciaPeriodo.indisponivel;
    anterior = ordenadas[de].km;
    primeiroSeguinte = de + 1;
  }
  var soma = 0;
  var ajustes = 0;
  for (var i = primeiroSeguinte; i < ate; i++) {
    final l = ordenadas[i];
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

/// Primeiro índice cuja data não é anterior a [limite] ([ordenadas] em ordem
/// cronológica); `length` quando todas são anteriores.
int _primeiroIndiceNaoAntes(List<Leitura> ordenadas, DateTime limite) {
  var lo = 0;
  var hi = ordenadas.length;
  while (lo < hi) {
    final meio = (lo + hi) >> 1;
    if (ordenadas[meio].dataHora.isBefore(limite)) {
      lo = meio + 1;
    } else {
      hi = meio;
    }
  }
  return lo;
}
