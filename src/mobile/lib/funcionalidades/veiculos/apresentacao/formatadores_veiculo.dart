import '../dominio/calculo_abastecimento.dart';

String formatarOdometro(int? quilometros) {
  if (quilometros == null) return 'Não informado';
  final sinal = quilometros < 0 ? '-' : '';
  return '$sinal${formatarDecimal(quilometros.abs(), 0)} km';
}

String _dois(int valor) => valor.toString().padLeft(2, '0');

String formatarDia(DateTime data) => '${_dois(data.day)}/${_dois(data.month)}';

String formatarData(DateTime data) => '${formatarDia(data)}/${data.year}';

String formatarHora(DateTime data) =>
    '${_dois(data.hour)}:${_dois(data.minute)}';

String formatarMes(DateTime data) {
  const meses = [
    'Janeiro',
    'Fevereiro',
    'Março',
    'Abril',
    'Maio',
    'Junho',
    'Julho',
    'Agosto',
    'Setembro',
    'Outubro',
    'Novembro',
    'Dezembro',
  ];
  return '${meses[data.month - 1]} ${data.year}';
}
