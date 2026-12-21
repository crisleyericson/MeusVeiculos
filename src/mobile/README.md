# MeusVeiculos — Mobile (Flutter)

## Comandos úteis

- `flutter analyze` — análise estática.
- `flutter test` — testes unitários e de widget.

## Build Development (Android)

O app tem um `buildType` Android dedicado chamado `development`
(`android/app/build.gradle.kts`), com `applicationIdSuffix = ".local"` e ponto de entrada
próprio (`lib/main_development.dart`). A API local é `https://localhost:7443`, alcançada no
aparelho por `adb reverse tcp:7443 tcp:7443`.

### HTTPS local

**Obrigatório antes do primeiro `assembleDevelopment`** (Staging e Production não usam a CA): `dev_ca.pem`
é ignorado pelo Git (`*.pem`) e, sem ele, o build falha ao resolver `@raw/dev_ca`.

`../api/infra/dev-https.sh <diretorio-novo> <ca-publica.pem>` gera o certificado do
servidor e uma CA restrita ao nome `localhost`, cuja chave privada é destruída ao
final. A CA pública vai em `android/app/src/development/res/raw/dev_ca.pem`; o diretório
gerado, somado a `sign.pfx` e `encrypt.pfx`, é o `CERT_DIR` do Compose. Após gerar uma CA
nova, recompile o app e reinstale a CA no aparelho.

A CA é usada em três lugares, sem desativar a validação TLS:

- cliente Dart (`cliente_https_development.dart`), restrito a `https://localhost:7443`;
- AppAuth nativo (`res/xml/network_security_config.xml`), somente para `localhost`;
- navegador externo: instale a CA em Configurações → Segurança → Instalar do
  armazenamento → Certificado CA. Remova-a ao terminar os ensaios.

O callback usa o esquema privado `com.meusveiculos.local:/oauth2redirect`, aceito pela API
somente em Development. Registre o cliente na API local com o comando `client`,
`Client:Id=meusveiculos-mobile-local` e esse `Client:Redirect`.

Para compilar o pacote Development:

```sh
cd android
./gradlew.bat assembleDevelopment   # Windows
# ./gradlew assembleDevelopment     # macOS/Linux
```

O APK gerado fica em `build/app/outputs/apk/development/app-development.apk`.

Comando confirmado em 19/12/2026 (ver
`openspec/changes/mobile-autenticacao-segura/evidencias-https-development.md`).

## Build Staging (Android)

Pacote `.dev` (o publicado no `assetlinks.json`), App Link verificado e sem CA local:

```sh
cd android
./gradlew.bat assembleStaging
```

APK em `build/app/outputs/apk/staging/app-staging.apk`.

## Pacotes por tipo de build

| Comando | Pacote | Ambiente |
|---|---|---|
| `flutter run`, `flutter run --profile` | `.debug`, `.profile` | nenhum (não autentica) |
| `gradlew assembleDevelopment` | `.local` | Development |
| `gradlew assembleStaging` | `.dev` | Staging |
| `gradlew assemblePessoal` | sem sufixo | uso local, sem rede |
| `flutter build apk --release` | sem sufixo | Production |

`pessoal` e release usam o `applicationId` do aplicativo com dados reais. O `pessoal` é assinado
com a chave debug deste computador: guarde uma cópia de `~/.android/debug.keystore` e compile uma
variante por vez. Um ponto de entrada de
outro ambiente (`-t` ou `-Ptarget`) faz a compilação falhar; `gradlew assemble` também falha,
porque um único ponto de entrada não serve a todas as variantes.

## Build Production (ainda não implantado)

Não há domínio de Production aprovado no repositório. Todos os valores vêm do build e, se
faltarem ou repetirem Development/Staging, o app não autentica.

```sh
export MEUSVEICULOS_APP_LINK_HOST=<dominio-de-callback>
export MEUSVEICULOS_RELEASE_STORE_FILE=<keystore fora do repositório>
export MEUSVEICULOS_RELEASE_STORE_PASSWORD=... MEUSVEICULOS_RELEASE_KEY_ALIAS=... MEUSVEICULOS_RELEASE_KEY_PASSWORD=...
flutter build apk --release \
  --dart-define=MV_ISSUER=https://<dominio-da-api>/ \
  --dart-define=MV_CLIENT_ID=<cliente-de-production> \
  --dart-define=MV_REDIRECT_URL=https://<dominio-de-callback>/mobile/callback
```

O pacote release tem o mesmo `applicationId` do aplicativo já instalado no aparelho: não o
instale sobre dados reais sem backup e decisão explícita.

## Testes no aparelho

**Não use `flutter test integration_test -d <aparelho>`**: ele instala o build `debug`
(mesmo pacote do app com dados reais) e o desinstala ao terminar. Use um pacote separado:

```sh
cd android
./gradlew assembleDevelopment -Ptarget=integration_test/bootstrap_garagem_test.dart -PpacoteTeste
adb install ../build/app/outputs/apk/development/app-development.apk
adb shell monkey -p com.meusveiculos.meus_veiculos.itest -c android.intent.category.LAUNCHER 1
adb logcat -s flutter     # aguarde "All tests passed!"
adb uninstall com.meusveiculos.meus_veiculos.itest
```

## Conta administrativa sintética (Development)

O bootstrap do primeiro administrador em Development é feito pela API
(`dotnet MeusVeiculos.Api.dll bootstrap`, com `Admin:Email`/`Admin:Password` fornecidos por
variável de ambiente — nunca comitados). Essa conta serve apenas para habilitar ensaios
manuais/UAT nesse ambiente. Para recuperar o acesso, use sempre o fluxo público de
recuperação de senha (`POST /v1/conta/recuperar` → token via Mailpit →
`POST /v1/conta/redefinir`); não existe nem deve ser criada uma rota administrativa para
redefinir a senha diretamente.
