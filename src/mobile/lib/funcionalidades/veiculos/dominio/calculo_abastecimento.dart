/// Cálculo do terceiro valor entre quantidade, preço e total (ABA-03), só com
/// inteiros: quantidade e preço em milésimos, total em centavos.
library;

enum CampoValor { quantidade, preco, total }

extension EscalaCampo on CampoValor {
  int get casas => this == CampoValor.total ? 2 : 3;
}

/// Tolerância entre o total digitado e quantidade × preço (D6).
const toleranciaTotalCentavos = 5;

/// Lê "1.234,567" ou "1234.567" como inteiro com [casas] decimais. Nulo quando
/// vazio, negativo, malformado ou com casas demais.
int? lerDecimal(String texto, int casas) {
  var valor = texto.trim();
  if (valor.contains(',')) {
    valor = valor.replaceAll('.', '').replaceAll(',', '.');
  }
  final partes = RegExp(r'^(\d{0,9})(?:\.(\d*))?$').firstMatch(valor);
  if (partes == null) return null;
  final inteiro = partes.group(1)!;
  final fracao = partes.group(2) ?? '';
  if ((inteiro.isEmpty && fracao.isEmpty) || fracao.length > casas) return null;
  return int.parse('$inteiro${fracao.padRight(casas, '0')}');
}

/// Lê um inteiro digitado em PT-BR (`27.664` ou `27664`); nulo se inválido.
int? lerInteiro(String texto) {
  final valor = texto.trim();
  // O ponto só separa milhares: `1.5` não é um inteiro.
  return RegExp(r'^(\d{1,9}|\d{1,3}(\.\d{3}){1,2})$').hasMatch(valor)
      ? int.parse(valor.replaceAll('.', ''))
      : null;
}

/// Formata um inteiro com [casas] decimais no padrão brasileiro.
String formatarDecimal(int valor, int casas) {
  final texto = valor.toString().padLeft(casas + 1, '0');
  final inteiro = texto.substring(0, texto.length - casas);
  final agrupado = inteiro.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
  return casas == 0
      ? agrupado
      : '$agrupado,${texto.substring(texto.length - casas)}';
}

String formatarReais(int centavos) => 'R\$ ${formatarDecimal(centavos, 2)}';

/// Divisão com arredondamento para o mais próximo, metade para cima.
int _dividir(int numerador, int denominador) =>
    (2 * numerador + denominador) ~/ (2 * denominador);

int totalDe(int quantidade, int preco) => _dividir(quantidade * preco, 10000);
int precoDe(int total, int quantidade) => _dividir(total * 10000, quantidade);
int quantidadeDe(int total, int preco) => _dividir(total * 10000, preco);

/// Estado dos três campos conforme a pessoa digita.
class CalculoAbastecimento {
  CalculoAbastecimento({int? quantidade, int? preco, int? total}) {
    informar(CampoValor.quantidade, quantidade);
    informar(CampoValor.preco, preco);
    if (total != null) informar(CampoValor.total, total);
  }

  final _valores = <CampoValor, int>{};

  /// Campos digitados, do mais antigo ao mais recente.
  final _digitados = <CampoValor>[];
  CampoValor? _calculado;

  int? operator [](CampoValor campo) => _valores[campo];
  CampoValor? get calculado => _calculado;

  /// Registra o que a pessoa digitou; nulo limpa o campo.
  void informar(CampoValor campo, int? valor) {
    _digitados.remove(campo);
    if (valor == null) {
      _valores.remove(campo);
    } else {
      _valores[campo] = valor;
      _digitados.add(campo);
    }
    if (_calculado == campo) _calculado = null;

    // Total da bomba: com quantidade e preço já digitados, os três ficam como
    // estão e a diferença apenas gera aviso.
    final totalDaBomba =
        campo == CampoValor.total && valor != null && _digitados.length == 3;
    if (totalDaBomba) {
      _calculado = null;
      return;
    }

    final anterior = _calculado;
    if (anterior != null) {
      _valores.remove(anterior);
      _calculado = null;
    }
    if (_digitados.length < 2) return;
    final base = _digitados.sublist(_digitados.length - 2);
    final alvo = CampoValor.values.firstWhere((c) => !base.contains(c));
    final calculado = _calcular(alvo);
    _digitados.remove(alvo);
    if (calculado == null) {
      _valores.remove(alvo);
    } else {
      _valores[alvo] = calculado;
      _calculado = alvo;
    }
  }

  int? _calcular(CampoValor alvo) {
    final q = _valores[CampoValor.quantidade];
    final p = _valores[CampoValor.preco];
    final t = _valores[CampoValor.total];
    final resultado = switch (alvo) {
      CampoValor.total => totalDe(q!, p!),
      CampoValor.preco => q! == 0 ? 0 : precoDe(t!, q),
      CampoValor.quantidade => p! == 0 ? 0 : quantidadeDe(t!, p),
    };
    return resultado == 0 ? null : resultado;
  }

  /// Verdadeiro quando os três digitados divergem além da tolerância.
  bool get divergente {
    final q = _valores[CampoValor.quantidade];
    final p = _valores[CampoValor.preco];
    final t = _valores[CampoValor.total];
    if (q == null || p == null || t == null || _calculado != null) return false;
    return (totalDe(q, p) - t).abs() > toleranciaTotalCentavos;
  }
}
