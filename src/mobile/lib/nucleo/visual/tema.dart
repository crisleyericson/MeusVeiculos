import 'package:flutter/material.dart';

abstract final class Visual {
  static const fundo = Color(0xFF080D15);
  static const superficie = Color(0xFF161C27);
  static const elevada = Color(0xFF1C2432);
  static const azul = Color(0xFF075BFF);
  static const azulClaro = Color(0xFF60A5FA);
  static const texto = Color(0xFFF8FAFC);
  static const secundario = Color(0xFFB0BAC9);
  static const borda = Color(0xFF344155);
  static const sucesso = Color(0xFF22C55E);
  static const erro = Color(0xFFEF4444);
  static const margem = 24.0;
  static const espaco = 16.0;
  static const raio = 16.0;
  static ThemeData get tema {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: azul,
          brightness: Brightness.dark,
        ).copyWith(
          primary: azul,
          onPrimary: texto,
          surface: superficie,
          error: erro,
        );
    final base = ThemeData(
      brightness: Brightness.dark,
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: 'Manrope',
    );
    return base.copyWith(
      scaffoldBackgroundColor: fundo,
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: elevada,
        contentTextStyle: TextStyle(color: texto, fontFamily: 'Manrope'),
        behavior: SnackBarBehavior.floating,
      ),
      chipTheme: ChipThemeData(
        selectedColor: azul,
        checkmarkColor: texto,
        side: const BorderSide(color: borda),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      textTheme: base.textTheme.apply(bodyColor: texto, displayColor: texto),
      appBarTheme: const AppBarTheme(
        backgroundColor: fundo,
        foregroundColor: texto,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(raio),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          foregroundColor: texto,
          side: const BorderSide(color: borda),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(raio),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: superficie,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(raio),
          borderSide: const BorderSide(color: borda),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(raio),
          borderSide: const BorderSide(color: borda),
        ),
      ),
    );
  }
}
