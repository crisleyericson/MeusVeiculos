import 'veiculo.dart';

/// Valida os campos de cadastro, retornando erro específico ou null.
class VeiculoRegras {
  static String? textoObrigatorio(String valor, String campo) =>
      valor.trim().isEmpty ? 'Informe $campo.' : null;

  static String? ano(String valor, {DateTime? agora}) {
    final numero = int.tryParse(valor.trim());
    if (numero == null ||
        numero < 1886 ||
        numero > (agora ?? DateTime.now()).year + 1) {
      return 'Informe um ano válido.';
    }
    return null;
  }

  static String? odometro(String valor) {
    final numero = int.tryParse(valor.trim());
    if (numero == null || numero < 0) return 'Informe um odômetro válido.';
    return null;
  }

  static int comparar(Veiculo a, Veiculo b) {
    final resultado = (a.apelido ?? '').toLowerCase().compareTo(
      (b.apelido ?? '').toLowerCase(),
    );
    return resultado != 0 ? resultado : a.id.compareTo(b.id);
  }
}
