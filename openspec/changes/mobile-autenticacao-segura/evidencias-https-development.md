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
