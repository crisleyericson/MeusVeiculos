# tool/

`demo_financeiro.dart`: ambiente de demonstração **isolado** da UI financeira (repositório em memória, dados fictícios) para validação visual no emulador. **Não é ponto de entrada do aplicativo oficial** (que é `lib/main.dart`) e não é referenciado por `lib/`, pelo Gradle nem pelo `pubspec.yaml` (guardado por `test/estrutura/demo_isolado_test.dart`).

```
flutter run -d emulator-5554 -t tool/demo_financeiro.dart
flutter build apk --debug -t tool/demo_financeiro.dart   # instala como pacote .debug
```

Use só em emulador (nunca no Samsung pessoal).
