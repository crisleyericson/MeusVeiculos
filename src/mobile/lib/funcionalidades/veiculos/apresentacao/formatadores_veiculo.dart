String formatarOdometro(int? quilometros) {
  if (quilometros == null) return 'Não informado';
  final valor = quilometros.toString();
  final inicio = valor.startsWith('-') ? 1 : 0;
  final prefixo = valor.substring(0, inicio);
  final digitos = valor.substring(inicio);
  final grupos = <String>[];
  for (var fim = digitos.length; fim > 0; fim -= 3) {
    final inicioGrupo = fim - 3 < 0 ? 0 : fim - 3;
    grupos.insert(0, digitos.substring(inicioGrupo, fim));
  }
  return '$prefixo${grupos.join('.')} km';
}
