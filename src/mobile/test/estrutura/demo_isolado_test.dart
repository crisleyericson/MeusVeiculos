import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// `tool/demo_financeiro.dart` é só para validação visual: nunca pode virar
/// ponto de entrada nem ser referenciado pelo aplicativo oficial.
void main() {
  test(
    'o demo financeiro não é referenciado por lib/ nem pelo build Android',
    () {
      final referencias = <String>[];
      for (final raiz in ['lib', 'android/app']) {
        for (final f in Directory(raiz).listSync(recursive: true)) {
          if (f is! File ||
              f.path.contains(
                '${Platform.pathSeparator}build${Platform.pathSeparator}',
              )) {
            continue;
          }
          if (!RegExp(r'\.(dart|gradle|kts|xml|properties|yaml)$')
              .hasMatch(f.path)) {
            continue;
          }
          if (f.readAsStringSync().contains('demo_financeiro')) {
            referencias.add(f.path);
          }
        }
      }
      expect(referencias, isEmpty);
    },
  );

  test('o ponto de entrada oficial continua lib/main.dart', () {
    expect(File('lib/main.dart').existsSync(), isTrue);
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec.contains('demo_financeiro'), isFalse);
    expect(pubspec.contains('tool/'), isFalse);
  });
}
