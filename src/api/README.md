# API MeusVeiculos

Fundação .NET 10 em monólito modular. O Compose local inicia PostgreSQL e Mailpit somente em loopback:

```powershell
docker compose -f src/api/docker-compose.yml up -d
dotnet restore src/api/MeusVeiculos.Api.slnx
dotnet build src/api/MeusVeiculos.Api.slnx
dotnet test src/api/MeusVeiculos.Api.slnx
```

As credenciais locais são fornecidas por variáveis de ambiente; certificados distintos de assinatura e criptografia são fornecidos pelo ambiente. Testes usam chaves efêmeras.

## Autenticação do cliente nativo

O cliente público deve ser registrado pelo comando operacional `client`, com `Client:Id` e `Client:Redirect` fornecidos pela configuração. O redirect registrado é HTTPS e não pode conter fragmento; a única exceção é `com.meusveiculos.local:/oauth2redirect`, aceito somente em `Development`. O aplicativo inicia `/connect/authorize` no navegador externo com `response_type=code`, `client_id`, `redirect_uri`, `state`, `nonce` e um desafio PKCE S256. O servidor autentica a pessoa pela página de login do Identity e devolve o código ao redirect registrado. O cliente valida o `state` e troca o código em `/connect/token` com o mesmo `redirect_uri` e o `code_verifier` original. O OpenIddict emite e valida os tokens; não há password grant. O cliente deve manter o verifier e os tokens protegidos e nunca registrá-los em logs.

## Páginas de conta

O navegador externo usa `/Account/Login`; a recuperação de senha usa `/Account/Recuperar` (pede o código) e `/Account/Redefinir` (aplica a nova senha), sobre os mesmos serviços dos endpoints `/v1/conta`. Os recursos visuais ficam em `MeusVeiculos.Api/wwwroot`, são públicos e servidos antes do limitador de requisições.

## Geração temporária de cliente Dart

Com a API local em execução, exporte `/openapi/v1.json` para um arquivo temporário. Em uma pasta temporária vazia, use Java, Dart e o JAR oficial `openapi-generator-cli` **7.28.0** (SHA-256 `5790e99b92fb0d3c423aebe524222fbb7b835e7088bafcc4f241f93f73845b00`); verifique a origem e o hash antes de executá-lo. Em PowerShell, forneça os caminhos absolutos do JAR, do contrato e da saída temporária:

```powershell
java -jar $jar generate -i $openapi -g dart-dio -o $saida --additional-properties serializationLibrary=built_value
dart pub get --directory $saida
dart run --directory $saida build_runner build --delete-conflicting-outputs
dart analyze $saida/lib
```

Não copie modelos para o Flutter nesta fase nem edite os modelos gerados. A análise do cliente gerado com esta versão apresentou avisos de imports/campo não usados, sem erros; examine novamente a saída após mudanças no gerador ou contrato. O contrato exige `versao` como inteiro JSON nas edições de veículo; `idOffline` é anulável. A autenticação e a configuração TLS do cliente real deverão ser integradas e testadas na fase mobile; testes locais com certificado temporário não comprovam a cadeia de produção.

## Uso offline e proteção local

A expiração ou revogação da sessão remota não autoriza apagar dados ou operações pendentes locais. O uso offline autorizado permanece disponível; uma futura sincronização precisará de autenticação válida e deverá manter as pendências vinculadas à conta original. Após troca de conta, pendências da conta anterior não devem ser exibidas nem enviadas pela nova conta. A API ainda não implementa sincronização nem controla a persistência local do aplicativo; a comprovação dessas garantias no cliente pertence à implementação futura.

Na revisão desta API não foi encontrado fluxo de sincronização ou de exclusão de pendências locais; isso não prova o comportamento do aplicativo existente. Antes de implementar sincronização, testes de ponta a ponta deverão comprovar preservação após expiração e revogação, isolamento após troca de conta e rejeição de envio sem autenticação válida, sem descartar pendências em falhas ou ao recuperar a sessão.

Para PRIV-02, o futuro cliente deve guardar credenciais no armazenamento seguro do sistema operacional, evitar tokens em texto plano e proteger dados locais em repouso conforme avaliação específica da plataforma. Armazenamento seguro protege chaves e credenciais, mas não cifra automaticamente todo o banco local; criptografia do banco requer gestão de chaves, recuperação e tratamento de perda de dispositivo. Biometria poderá desbloquear uma chave local futuramente, sem substituir autenticação remota. Criptografia local e biometria não são funcionalidades entregues por esta API.

## Isolamento no banco

A autorização por proprietário é obrigatória na aplicação: o proprietário é derivado do token validado e as consultas de veículos são filtradas antes da materialização. RLS no PostgreSQL pode adicionar defesa em profundidade, mas exige identidade de conexão confiável, configuração transacional e atenção ao pooling e a papéis que ignoram políticas. Não está ativado nesta fase. O banco local do Compose é publicado somente em loopback para desenvolvimento e testes; eventual ambiente publicado deve manter o banco privado e restringir acesso à API e às operações administrativas autorizadas. Os perfis publicados exigem configuração segura e sua implantação depende de validação específica do ambiente.

Recomendação: avaliar RLS antes de habilitar acesso publicado, com papel sem bypass, políticas negativas entre contas e definição transacional do contexto de identidade; pooling, manutenção e migrações exigem testes específicos. Sem RLS, um filtro omitido continua sendo risco da aplicação; com RLS, os filtros e a autorização da API continuam obrigatórios. O Compose local permite também conexões diretas ao banco pelo host e, portanto, não comprova acesso exclusivo pela API.

## Outbox de mensagens

Mensagens são persistidas protegidas pelo Data Protection na transação da operação e processadas após o commit. O processamento é pelo menos uma vez: uma falha depois da aceitação pelo SMTP e antes do registro de sucesso pode causar duplicação. Conservar o key ring e os certificados necessários para descriptografar mensagens pendentes durante reinícios e rotações. Mensagens expiradas ou em falha definitiva não são enviadas; monitorar esses estados e prever tratamento operacional seguro, sem expor conteúdo sensível. Registros terminais com data de conclusão são expurgados automaticamente em lotes, por padrão após sete dias para mensagens enviadas e 30 dias para falhas ou expiração; os prazos são configuráveis. Registros pendentes e terminais legados sem data de conclusão não são elegíveis ao expurgo. A política e sua operação em produção ainda exigem validação antes de uso publicado.

## Preparação de Production

A composição `docker-compose.production.yml` foi validada localmente com recursos descartáveis. Isso não constitui implantação ou validação da VPS. Não combine essa composição com as de desenvolvimento ou Staging. O Nginx Proxy Manager existente não é criado pela composição.

- Forneça imagens confiáveis por digest e `POSTGRES_UID_GID` não root compatível com a imagem. O Compose exige esses valores, mas não valida o digest nem impede UID 0.
- Configure `PROXY_NETWORK` como rede externa existente, `TRUSTED_PROXY_IP`, `ISSUER` HTTPS e `ALLOWED_HOST` correspondente. O proxy deve substituir os cabeçalhos encaminhados e servir HTTPS válido. Restrinja os participantes da rede e a administração do proxy. A composição não publica portas da API ou do banco.
- Forneça arquivos externos `ADMIN_PASSWORD_FILE`, `MIGRATION_PASSWORD_FILE`, `RUNTIME_PASSWORD_FILE`, `MIGRATION_CONNECTION_FILE`, `RUNTIME_CONNECTION_FILE`, `SIGNING_PASSWORD_FILE`, `ENCRYPTION_PASSWORD_FILE` e `SMTP_PASSWORD_FILE`. As conexões usam host `postgres`, banco `meusveiculos` e papéis `mv_migrations` e `mv_runtime`, respectivamente. Compose monta arquivos e não fornece cofre de secrets. Restrinja a leitura aos UIDs efetivos, proteja os diretórios e confirme as permissões no Linux de destino. A senha administrativa alterada em arquivo não atualiza automaticamente o banco existente.
- Forneça `CERT_DIR` com `sign.pfx` e `encrypt.pfx` válidos, com chaves privadas distintas entre si e do TLS do proxy, sem reutilizar certificados de desenvolvimento. O anel Data Protection usa `/app/keys` persistente e protegido pelo certificado de criptografia; preserve os certificados antigos durante a rotação. Faça backup e teste a restauração tanto das chaves quanto do banco. Nunca remova volumes persistentes em atualizações.
- Configure SMTP autenticado com STARTTLS. A aplicação valida a configuração e o adaptador exige TLS na conexão; teste o certificado e a entrega com o provedor real antes da publicação. O teste local usa servidor e CA descartáveis, confiada somente no ambiente isolado de teste.
- Os scripts `infra/provision.sql` e `infra/grants.sql` separam migrations e runtime. Revise os grants ao adicionar tabelas ou sequências. O banco participa apenas da rede interna; administradores do host ou Docker ainda têm acesso aos recursos.
- A validação local não comprova domínio, NPM existente, rede, firewall, permissões, SMTP, certificados, backups, restauração ou monitoramento da VPS. Esses itens requerem verificação no destino e autorização própria antes de publicação.

As variáveis exigidas estão listadas em `production.env.example`.

Para o aplicativo mobile, após a autorização de deploy: registre um cliente público próprio de Production (comando `client`, com `Client:Id` diferente do usado em Development/Staging e `Client:Redirect` no formato `https://<dominio-de-callback>/mobile/callback`) e publique em `https://<dominio-de-callback>/.well-known/assetlinks.json` o pacote `com.meusveiculos.meus_veiculos` com a impressão SHA-256 do certificado de release. O build do aplicativo está descrito em `../mobile/README.md`.

Em WSL com Docker Desktop, `staging/validate-production-linux.sh` cria e remove recursos de teste próprios. Exige root para atribuir UIDs e permissões. Não o use contra dados reais nem com redes ou volumes de produção.
