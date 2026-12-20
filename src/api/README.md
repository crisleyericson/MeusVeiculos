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

O cliente público deve ser registrado pelo comando operacional `client`, com `Client:Id` e `Client:Redirect` fornecidos pela configuração. O redirect registrado é HTTPS e não pode conter fragmento. O aplicativo inicia `/connect/authorize` no navegador externo com `response_type=code`, `client_id`, `redirect_uri`, `state`, `nonce` e um desafio PKCE S256. O servidor autentica a pessoa pela página de login do Identity e devolve o código ao redirect registrado. O cliente valida o `state` e troca o código em `/connect/token` com o mesmo `redirect_uri` e o `code_verifier` original. O OpenIddict emite e valida os tokens; não há password grant. O cliente deve manter o verifier e os tokens protegidos e nunca registrá-los em logs.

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

A autorização por proprietário é obrigatória na aplicação: o proprietário é derivado do token validado e as consultas de veículos são filtradas antes da materialização. RLS no PostgreSQL pode adicionar defesa em profundidade, mas exige identidade de conexão confiável, configuração transacional e atenção ao pooling e a papéis que ignoram políticas. Não está ativado nesta fase. O banco local do Compose é publicado somente em loopback para desenvolvimento e testes; eventual ambiente publicado deve manter o banco privado e restringir acesso à API e às operações administrativas autorizadas. O perfil publicado permanece bloqueado até que seus controles sejam validados.

Recomendação: avaliar RLS antes de habilitar acesso publicado, com papel sem bypass, políticas negativas entre contas e definição transacional do contexto de identidade; pooling, manutenção e migrações exigem testes específicos. Sem RLS, um filtro omitido continua sendo risco da aplicação; com RLS, os filtros e a autorização da API continuam obrigatórios. O Compose local permite também conexões diretas ao banco pelo host e, portanto, não comprova acesso exclusivo pela API.

## Outbox de mensagens

Mensagens são persistidas protegidas pelo Data Protection na transação da operação e processadas após o commit. O processamento é pelo menos uma vez: uma falha depois da aceitação pelo SMTP e antes do registro de sucesso pode causar duplicação. Conservar o key ring e os certificados necessários para descriptografar mensagens pendentes durante reinícios e rotações. Mensagens expiradas ou em falha definitiva não são enviadas; monitorar esses estados e prever tratamento operacional seguro, sem expor conteúdo sensível. Registros terminais com data de conclusão são expurgados automaticamente em lotes, por padrão após sete dias para mensagens enviadas e 30 dias para falhas ou expiração; os prazos são configuráveis. Registros pendentes e terminais legados sem data de conclusão não são elegíveis ao expurgo. A política e sua operação em produção ainda exigem validação antes de uso publicado.

## Prepara??o de produ??o ? n?o liberar

A composi??o `docker-compose.production.yml` ? uma prepara??o local; o perfil Production continua bloqueado, inclusive para migrations. Ela n?o constitui implanta??o nem valida??o positiva de Production. N?o a combine com o Compose local ou de Staging. O Nginx Proxy Manager existente n?o ? criado pela composi??o.

- Escolha imagens da API e PostgreSQL por digest confi?vel e confirme `POSTGRES_UID_GID` n?o root conforme a imagem. Compose exige os valores, mas n?o valida o digest nem impede UID 0.
- Configure `PROXY_NETWORK` como rede externa existente e `TRUSTED_PROXY_IP`, `ISSUER` HTTPS e `ALLOWED_HOST` coerentes. O proxy precisa substituir os cabe?alhos encaminhados, servir HTTPS v?lido e manter a administra??o restrita. A rede de borda tamb?m permite sa?da SMTP; restrinja seus participantes e o tr?fego. Nenhuma porta da API ou do banco ? publicada pelo Compose.
- Forne?a os arquivos externos `ADMIN_PASSWORD_FILE`, `MIGRATION_PASSWORD_FILE`, `RUNTIME_PASSWORD_FILE`, `MIGRATION_CONNECTION_FILE`, `RUNTIME_CONNECTION_FILE`, `SIGNING_PASSWORD_FILE`, `ENCRYPTION_PASSWORD_FILE` e `SMTP_PASSWORD_FILE`. As conex?es usam host `postgres`, banco `meusveiculos` e os respectivos pap?is `mv_migrations` e `mv_runtime`. Compose monta arquivos, n?o fornece um cofre: limite leitura aos UIDs efetivos, proteja diret?rios, confirme permiss?es no Linux alvo e n?o registre valores. Uma senha administrativa alterada em arquivo n?o atualiza automaticamente um banco j? inicializado.
- Forne?a `CERT_DIR` com `sign.pfx` e `encrypt.pfx` distintos, separados do certificado HTTPS do proxy e dos certificados de desenvolvimento, e configure SMTP. Proteja e preserve certificados e o volume de Data Protection; planeje rota??o com sobreposi??o e teste backup e restaura??o. Proteja tamb?m o volume PostgreSQL. Nunca remova volumes persistentes durante atualiza??o.
- `infra/provision.sql` cria pap?is distintos, enquanto `infra/grants.sql` concede ao runtime acesso expl?cito ?s tabelas e sequ?ncias necess?rias. Novas migrations exigem revis?o dos grants. O PostgreSQL participa apenas da rede interna; acesso privilegiado ao Docker ou host continua permitindo acesso aos recursos.
- A valida??o de HTTPS, issuer, proxy confi?vel, arquivos de secrets e certificados foi implementada para Staging, n?o para Production. O bloqueio impede tanto a API quanto as migrations de Production. As verifica??es positivas exigidas pelo desenho OpenSpec, inclusive aplica??o de grants ap?s migrations de Production, continuam pendentes; qualquer altera??o futura do bloqueio requer avalia??o e autoriza??o pr?prias. A rede NPM real, dom?nio, SMTP, UID/permiss?es, backups, restaura??o e controles da VPS precisam ser validados no ambiente de destino antes de qualquer publica??o.
