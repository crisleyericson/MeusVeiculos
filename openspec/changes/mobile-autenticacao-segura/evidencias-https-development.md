# Evidências HTTPS e recuperação — Development

- Samsung RXCY603D0CB, `adb reverse tcp:7443 tcp:7443`; Compose local com API, PostgreSQL e Mailpit ativos.
- Antes da correção, instrumentação temporária no cliente Dart registrou `HandshakeException` e `CERTIFICATE_VERIFY_FAILED`; a requisição não recebeu resposta HTTP.
- Certificado apresentado: autoassinado, CN e SAN `localhost`, SAN IP `127.0.0.1`, válido de 19/12/2026 até 19/12/2027; SHA-256 `7811B457F9D4EFC7314E22A711FBD67315AC85E7EDCE1B6A6905AD3A03209048`.
- Development usa somente o certificado público em contexto TLS restrito à origem local. Inspeção do APK não encontrou arquivos PFX, P12 ou KEY nem chave privada no certificado. Não há callback permissivo nem certificado instalado no aparelho.
- Banco Development sem usuários antes do ensaio; bootstrap suportado criou uma conta sintética confirmada. Recuperação solicitada no Samsung resultou na mensagem genérica de sucesso, correspondente exclusivamente a HTTP 202 no cliente. Outbox apresentou duas entradas enviadas e o Mailpit recebeu uma mensagem de recuperação para a conta sintética. A redefinição com o token recebido retornou HTTP 204 via cliente local com validação de TLS. Segredo e token não foram registrados.
- A confiança do navegador externo não foi comprovada; a confiança específica de Dart não a estabelece. Callback OIDC permanece não configurado.
- `flutter analyze`: aprovado. `flutter test`: 103 aprovados. `dotnet build --no-restore`: aprovado. `dotnet test --no-build` em PostgreSQL e Mailpit descartáveis: 73 aprovados e 2 falhas em `AccountsTests` por fixture de bootstrap compartilhada, que supõe poder criar um novo administrador apesar da existência de outro. Contêineres descartáveis removidos. `assembleDevelopment` com target Development e `openspec validate mobile-autenticacao-segura --strict`: aprovados.

## 19/12/2026 — Correção das 2 falhas de `AccountsTests` e revisão complementar

### Causa raiz (fixture de bootstrap compartilhada)

`ApiFactory.Database` (`src/api/testes/ApiFactory.cs`) é um `static readonly Lazy<string>`:
um único banco Postgres é criado e reaproveitado por todo o processo de teste, por todas as
classes derivadas de `ApiFactory` (incluindo `AccountFactory`). `Accounts.Bootstrap` (regra de
negócio real do primeiro administrador) é idempotente por desenho — protegido por
`pg_advisory_xact_lock` — e não cria um segundo administrador se a role já tiver membro.

`Flow.Create(admin: true)` (helper de teste) chamava diretamente `Accounts.Bootstrap`, supondo
que cada chamada criaria "o seu próprio" administrador. Em `AccountsTests`, três testes
(`Perfil_exige_bearer_e_retorna_somente_a_identidade_da_sessao`,
`Perfil_nao_aceita_identidade_fornecida_pelo_cliente`,
`Bootstrap_convites_confirmacao_e_recuperacao`) dependiam disso. Qualquer um que rodasse depois
do primeiro `Bootstrap` bem-sucedido no banco compartilhado encontrava o bootstrap como no-op:
o usuário do teste nunca era criado, e `FindByEmailAsync(...)!.Id` lançava
`NullReferenceException` — exatamente as "2 falhas" relatadas acima. A ordem de execução dos
testes dentro da classe não é garantida pelo xUnit, por isso a falha não era determinística.

### Correção aplicada (sem alterar `Accounts.cs` nem a regra de bootstrap)

1. `src/api/testes/Flow.cs`: `Create(admin: true)` deixou de chamar `Accounts.Bootstrap`.
   Agora garante a role "Administrador" e o usuário diretamente (`RoleManager`/`UserManager`),
   sempre com sucesso, independente de já existir outro administrador em qualquer lugar do
   banco. Corrige os dois testes "Perfil_*", tornando-os independentes de ordem de execução.
2. `src/api/testes/AccountsTests.cs`: `Bootstrap_convites_confirmacao_e_recuperacao` — que
   testa diretamente a idempotência/concorrência do `Accounts.Bootstrap` real e precisa ser o
   único a popular a role "Administrador" para o `Assert.Single` continuar válido — passou a
   usar um banco Postgres isolado e exclusivo (`BootstrapFactory`, criado e descartado só
   dentro desse teste), em vez do banco compartilhado da fixture de classe.
3. `src/api/testes/OutboxTransactionFlowTests.cs`: ao rodar a suíte completa para validar a
   correção acima, apareceu uma 2ª causa raiz da mesma família —
   `Convite_reverte_negocio_auditoria_e_outbox` (4 casos) também supunha "existe só um
   administrador no banco inteiro" via `.Single()`, e passou a falhar quando a correção do
   item 1 passou a permitir, corretamente, 2 administradores legítimos e independentes no
   banco global compartilhado. Troquei a chamada solta a `Accounts.Bootstrap` + `.Single()`
   pelo mesmo helper `Flow.Create(true)` já corrigido, localizando o administrador pelo
   próprio e-mail do seed em vez de presumir unicidade na role inteira.
4. Nenhuma regra de autenticação/autorização foi alterada; nenhum teste foi removido nem teve
   asserção enfraquecida — inclusive o `Assert.Single` original permanece, agora validado em
   banco isolado, onde é correto.

### Verificação de estabilidade (Postgres + Mailpit descartáveis, 3 execuções)

`docker compose -p mv-test-bootstrap` (portas alternativas 55329/11099/18099, para não
interferir no Compose Development já em execução nas portas padrão) + `dotnet build` (0 erros)
+ `dotnet test --no-build` executado 3 vezes seguidas, cada uma em processo novo (banco novo a
cada processo, pelo `Guid` no nome do banco): **75 aprovados / 0 falhas / 0 ignorados nas três
vezes**. Contêineres e volumes descartáveis removidos ao final (`down -v`).

### Revisão da conta sintética administrativa (Development) — não alterada nesta execução

A conta criada pelo bootstrap em Development (linha "Banco Development sem usuários..." acima)
tem finalidade exclusiva de habilitar login administrativo para ensaios manuais e UAT nesse
ambiente; é criada via `dotnet MeusVeiculos.Api.dll bootstrap`
(`src/api/MeusVeiculos.Api/Program.cs`), que exige `Admin:Email`/`Admin:Password` só por
variável de ambiente — não há e-mail/senha padrão no repositório. O procedimento seguro de
recuperação de acesso, já demonstrado na linha acima, é o fluxo público de recuperação de senha
(`POST /v1/conta/recuperar` com o e-mail, token recebido via Mailpit, depois
`POST /v1/conta/redefinir`); não há (e não deve haver) rota administrativa para redefinir senha
alheia nem edição direta no banco. A conta não foi excluída, alterada ou re-bootstrapada nesta
execução.

### SecurityContext customizado — confirmado restrito ao Development

`SecurityContext` customizado (`src/mobile/lib/nucleo/identidade/cliente_https_development.dart`,
classe `ClienteHttpsDevelopment`) só é referenciado por `src/mobile/lib/main_development.dart`
(o entry point do build type Development) e pelo próprio teste da classe; `src/mobile/lib/main.dart`
(entry point de produção) não importa nem referencia essa classe — usa o `ContaServico` padrão
sem contexto TLS customizado. O próprio `ClienteHttpsDevelopment` já se autorrestringe a
`https://localhost:7443`, com `withTrustedRoots: false` (não herda a cadeia de confiança padrão
do sistema) e sem seguir redirecionamentos, então mesmo um uso indevido não ampliaria a
superfície de confiança a outras origens.

### Comando de build Development — reverificado e registrado

`./gradlew.bat assembleDevelopment` (executado em `src/mobile/android/`, com `local.properties`
apontando para o Android SDK local) — **BUILD SUCCESSFUL** nesta execução, gerando
`src/mobile/build/app/outputs/apk/development/app-development.apk`. Comando registrado em
`src/mobile/README.md` (novo).

## 21/12/2026 — Perfil, HTTPS Development, Production e revisão

### Contrato do perfil

`GET /v1/conta/perfil` passou a declarar `PerfilDto`, 401 e Bearer no OpenAPI. Testes novos: resposta com exatamente os três campos, Bearer inválido recusado, contrato OpenAPI sem parâmetros nem corpo; no Flutter, requisição sem identificador do cliente e recusa de perfil de outra identidade.

### HTTPS e TLS

- Causas: certificado autoassinado não confiável (já diagnosticado); Development sem redirect, com scopes recusados pelo servidor e com perfil/logout em cliente HTTP sem a CA local.
- Achado no aparelho: name constraint por IP gera `CERTIFICATE_VERIFY_FAILED: unsupported name constraint type` no Dart. Corrigido restringindo por DNS.
- No PC: `/health` 200 com a CA, recusa sem ela. A verificação inicial em TLS 1.3 foi feita com a primeira CA, antes da correção.
- No Samsung (`.itest`, `adb reverse`): `integration_test` 2/2 — sem sessão a garagem fica fechada e sem rede; a CA local é aceita e o cliente padrão recebe `HandshakeException`.
- Banco local: dump anterior em `%LOCALAPPDATA%/MeusVeiculos/dev/backup-20261221/dev.dump`; certificados antigos preservados em `dev/certs`; novos em `dev/certs-ca`. Cliente `meusveiculos-mobile-dev` registrado na API local.

### Preservação no aparelho

- Aplicativo original: não atualizado (`lastUpdateTime` 19/12/2026 11:56:41).
- `.dev`: abrir o build Development apagou a sessão de Staging (issuer diferente). O armazenamento seguro foi restaurado da cópia prévia e o build Staging reinstalado; o banco (4 veículos sintéticos) ficou idêntico byte a byte. A sessão restaurada não foi exercitada depois (aparelho bloqueado).
- A CA copiada para Downloads foi removida; nenhuma CA foi instalada.

### Production

Manifest release conferido (`processReleaseMainManifest` com host de exemplo): `INTERNET` presente, sem `taskAffinity`, App Link com o host do build. `production.env.example` lista as variáveis da API. Sem deploy, sem build release e sem acesso à VPS.

### Revisão de código e segurança

Corrigido: release sem permissão `INTERNET`; `taskAffinity` no release; clientes HTTP de Development; `integration_test` obsoleto.

Riscos residuais:

- Login em Development não comprovado em aparelho (6.2).
- Se a gravação falhar após a rotação do refresh token, será preciso entrar de novo.
- Logout sem rede limpa o aparelho, mas não revoga a sessão no servidor.
- Falha da saída local após trocar a senha exibe "serviço indisponível", embora a senha tenha mudado.
- `BancoLocal.inserirVeiculo` e `buscarVeiculoPorId` não aplicam escopo (usados só em testes).
- Em Development, se o App Link não for interceptado, o código de autorização local chega ao host de callback de Staging (uso único, protegido por PKCE).
- O `WindowManager` do Android registra a URL de callback; o SQLite local não é cifrado.
- Alternar o `.dev` entre Staging e Development encerra a sessão.
- `dev_ca.pem` não é versionado (`*.pem`); em um clone limpo, `assembleDevelopment` exige rodar `dev-https.sh` antes.
- O release usa o mesmo `applicationId` do aplicativo com dados reais.

## 21/12/2026 — Dependências, separação de ambientes e build limpo

### Separação

- APKs inspecionados com `aapt2`: Development `com.meusveiculos.meus_veiculos.local` (esquema `com.meusveiculos.local`, CA e `network_security_config`); Staging `com.meusveiculos.meus_veiculos.dev` (App Link `autoVerify`, sem CA). O `kernel_blob` de cada um contém só o próprio ponto de entrada; o cliente TLS de Development não entra no de Staging.
- Assinatura de ambos: certificado debug `51b1f93c…0dbf2380`, o mesmo já publicado para o `.dev`.
- Gradle recusou `assembleDevelopment -Ptarget=lib/main_staging.dart` e os dois ambientes na mesma execução.
- Nada foi instalado no Samsung; o aplicativo original não foi tocado.

### Build limpo sem a CA local

- `flutter clean`, `flutter pub get` e `dev_ca.pem` movido para fora do projeto.
- `gradlew clean assembleStaging --no-build-cache`: sucesso.
- `flutter build apk --release`: falhou somente em `packageRelease` por `storeFile` ausente (nenhuma keystore criada).
- CA restaurada com o mesmo SHA-256 de arquivo; depois `assembleDevelopment`: sucesso.
- `gradlew assembleRelease` chamado direto, após `flutter pub get`, falha no registrante com `integration_test`; o comando suportado é `flutter build apk --release`.

### Preparação da 6.2

- CA: `android/app/src/development/res/raw/dev_ca.pem`, SHA-256 `48:86:41:B4:8C:EE:07:69:78:4F:C4:50:29:93:0E:79:04:00:6C:2D:17:E5:79:49:C6:A6:36:05:42:64:02:B8`, `pathlen:0`, restrita a `DNS:localhost`, válida até 21/12/2027.
- O certificado de `certs-ca/https.pfx` é assinado por ela (`openssl verify`: OK; SAN `localhost`).
- API local reconstruída; cliente `meusveiculos-mobile-local` registrado; `/health` 200, `/connect/authorize` redireciona para o login, e sem a CA o PC recusa a conexão. Contêineres parados ao final. O cliente anterior permanece no banco.

### Testes

`flutter analyze` sem apontamentos; `flutter test` 128 aprovados; `dotnet build` sem avisos; `dotnet test` 84 aprovados (PostgreSQL e Mailpit descartáveis, removidos). Inclui PKCE com o redirect privado (verifier correto e incorreto) e recusa do registro fora de Development.

### Riscos residuais desta execução

- Substitui o item sobre o código local chegar ao host de Staging e o de alternar o `.dev` encerrar a sessão: não se aplicam mais.
- Esquema privado pode ser declarado por outro aplicativo (ver design).
- `debug` e `profile` seguem sem sufixo: `flutter run` sem variante substituiria o aplicativo original. Não usar no aparelho com dados reais.

## 21/12/2026 — UAT 6.2 no Samsung (Development)

Samsung RXCY603D0CB, pacote `com.meusveiculos.meus_veiculos.local`, API local por `adb reverse`, CA `48:86:41:…:02:B8` instalada manualmente pela pessoa usuária. Contas e veículos sintéticos; telas operadas por `adb`.

| Item | Resultado |
|---|---|
| TLS no navegador externo | Samsung Internet mostrou "Conexão segura" em `localhost`. |
| Recuperação | Mensagem genérica, código recebido no Mailpit, senha redefinida no app. |
| Login e callback | OIDC + PKCE concluído; retorno pelo esquema `com.meusveiculos.local`. |
| Perfil | E-mail, confirmação e identificador corretos. |
| Offline | Com token válido e expirado: garagem disponível após reinício; aviso de sem conexão com token expirado; cadastro offline preservado. |
| Refresh | Ao religar a rede: refresh anterior `redeemed`, novo `valid`, aviso removido, perfil carregado. |
| Logout | Tela de entrada mantida após reinício; sessão revogada no servidor. |
| Callback forjado | Sem login pendente, ignorado; app continuou sem sessão. |
| Convite | Emitido por script no PC como administrador (não há tela no app); aceite e confirmação de e-mail no aparelho. |
| Troca de conta | B começou vazia e cadastrou o próprio veículo, inclusive offline; A reencontrou só os seus dois. |

- Logs: nenhum JWT nem segredo no processo do app, sem `FATAL EXCEPTION`. O Android registrou a URL de callback truncada (`com.meusveiculos.local:/...`). Senhas sintéticas apareceram no log do `adbd` por causa dos comandos `input text` do próprio teste; o log foi limpo.
- `integration_test` no pacote `.itest` (instalado e removido): 2/2.
- Isolamento ao final: original e `.dev` com o mesmo APK (SHA-256) e `lastUpdateTime` de antes; arquivos de dados do `.dev` anteriores à UAT; esquema local resolvido só pelo `.local`; App Link de Staging `verified` no `.dev`.
- Não coberto nesta rodada: alteração de senha, callback com `state` divergente durante login pendente e revogação remota com o app aberto (cobertos em Staging e por testes, não repetidos aqui).
- Observação fora do escopo: a página de login da API não tem estilo nem `viewport` e fica minúscula no celular.
- Certificado copiado para Download foi apagado. CA removida pela pessoa usuária: lista de certificados de usuário vazia e Samsung Internet recusando `localhost` com `NET::ERR_CERT_AUTHORITY_INVALID`. API local parada e `adb reverse` removido; original, `.dev` e `.local` sem mudança de APK desde a UAT.

## 21/12/2026 — Builds isolados (após a UAT)

- APKs inspecionados: Debug `.debug`, Profile `.profile`, Staging `.dev`, Development `.local`, teste `.itest`. Nada instalado no aparelho.
- Recusados com "Ponto de entrada … incompatível": Debug com `main_staging`/`main_development`; Release com `main_staging`; Development com `main_staging`; Staging com `main`; os dois ambientes juntos; `gradlew assemble`.
- `flutter build apk --release` falha somente por falta de keystore.
- `flutter analyze` sem apontamentos, `flutter test` 128, `dotnet test` 84.
- `integration_test` não reexecutado: Samsung desconectado.
