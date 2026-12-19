# MeusVeiculos — Mobile (Flutter)

## Comandos úteis

- `flutter analyze` — análise estática.
- `flutter test` — testes unitários e de widget.

## Build Development (Android)

O app tem um `buildType` Android dedicado chamado `development`
(`android/app/build.gradle.kts`), separado do build de produção (`debug`/`release`),
com `applicationIdSuffix = ".dev"` e ponto de entrada próprio
(`lib/main_development.dart`). Ele usa um `SecurityContext` HTTP customizado
(`lib/nucleo/identidade/cliente_https_development.dart`) restrito a
`https://localhost:7443`, para confiar no certificado HTTPS local de desenvolvimento sem
afetar o build de produção — `lib/main.dart` (produção) não referencia esse cliente.

Para compilar o pacote Development:

```sh
cd android
./gradlew.bat assembleDevelopment   # Windows
# ./gradlew assembleDevelopment     # macOS/Linux
```

O APK gerado fica em `build/app/outputs/apk/development/app-development.apk`.

Comando confirmado em 19/12/2026 (ver
`openspec/changes/mobile-autenticacao-segura/evidencias-https-development.md`).

## Conta administrativa sintética (Development)

O bootstrap do primeiro administrador em Development é feito pela API
(`dotnet MeusVeiculos.Api.dll bootstrap`, com `Admin:Email`/`Admin:Password` fornecidos por
variável de ambiente — nunca comitados). Essa conta serve apenas para habilitar ensaios
manuais/UAT nesse ambiente. Para recuperar o acesso, use sempre o fluxo público de
recuperação de senha (`POST /v1/conta/recuperar` → token via Mailpit →
`POST /v1/conta/redefinir`); não existe nem deve ser criada uma rota administrativa para
redefinir a senha diretamente.
