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

  static String? placa(String valor) {
    final normalizada = normalizarPlaca(valor);
    if (normalizada == null) return null;
    final antiga = RegExp(r'^[A-Z]{3}[0-9]{4}$');
    final mercosul = RegExp(r'^[A-Z]{3}[0-9][A-Z][0-9]{2}$');
    return antiga.hasMatch(normalizada) || mercosul.hasMatch(normalizada)
        ? null
        : 'Informe uma placa válida.';
  }

  static String? normalizarPlaca(String valor) {
    final normalizada = valor.replaceAll(RegExp(r'[ -]'), '').toUpperCase();
    return normalizada.isEmpty ? null : normalizada;
  }

  static String formatarPlaca(String placa) {
    final normalizada = normalizarPlaca(placa)!;
    return RegExp(r'^[A-Z]{3}[0-9]{4}$').hasMatch(normalizada)
        ? '${normalizada.substring(0, 3)}-${normalizada.substring(3)}'
        : normalizada;
  }

  static String? odometroEdicao(String valor, int? atual) {
    final erro = odometro(valor);
    if (erro != null) return erro;
    final informado = int.parse(valor.trim());
    return atual != null && informado < atual
        ? 'O odômetro não pode ser menor que o valor atual.'
        : null;
  }

  static int comparar(Veiculo a, Veiculo b) {
    final resultado = (a.apelido ?? '').toLowerCase().compareTo(
      (b.apelido ?? '').toLowerCase(),
    );
    return resultado != 0 ? resultado : a.id.compareTo(b.id);
  }
}
