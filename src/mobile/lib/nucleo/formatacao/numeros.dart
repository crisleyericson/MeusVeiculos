/// Leitura e formatação de números em PT-BR, só com inteiros.
library;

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
