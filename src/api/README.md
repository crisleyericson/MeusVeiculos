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

## Preparação de produção — não liberar

`docker-compose.production.yml` é um esboço isolado do Compose local, sem execução nem deploy nesta mudança. A API mantém bloqueio explícito para Production; não remova o bloqueio sem validar os itens abaixo. Não combine os dois arquivos Compose, para não herdar portas locais, Mailpit ou migração automática. Os volumes de produção são distintos e não devem ser removidos ao atualizar a aplicação.

- Fixar as três imagens por digest confiável e verificar atualizações; as variáveis de imagem e caminhos são obrigatórios, mas a sintaxe Compose não comprova que uma imagem informada seja segura ou esteja fixada.
- No proxy, provisionar domínio e certificado HTTPS válido, forçar HTTPS, configurar o destino privado da API e restringir a interface administrativa, publicada apenas em loopback. Os volumes `/data` e `/etc/letsencrypt` persistem configuração e certificados. Validar renovação, backup e restauração antes de uso.
- O PostgreSQL não publica porta e participa apenas da rede interna compartilhada com a API. Administradores do host/Docker continuam tendo acesso. Criar separadamente usuário de aplicação sem superusuário, criação de banco, criação de papéis ou bypass RLS, com apenas privilégios necessários; usar credencial distinta e temporária para migrations, nunca executar migrations automaticamente no boot. Verificar grants, rede e backups/restauração antes da liberação.
- Fornecer arquivos de secrets externos, fora do repositório, com permissões restritas ao usuário do container; Compose usa bind mounts de arquivos, não um cofre de secrets. A senha administrativa inicial do PostgreSQL não atualiza automaticamente um volume já inicializado. A API lê os arquivos e os exporta ao processo; usuários com acesso privilegiado ao host podem inspecionar o ambiente do processo. Não registrar esses valores em logs.
- Montar certificados de assinatura e criptografia distintos e persistentes, suas senhas externas e key ring persistente; preservar e testar backup dos certificados e chaves para não invalidar sessões e dados protegidos. Planejar rotação com sobreposição. O certificado HTTPS do proxy é separado.
- SMTP requer `SMTP_HOST`, `SMTP_PORT`, `SMTP_FROM`, `SMTP_USER` e arquivo externo `SMTP_PASSWORD_FILE`; validar conectividade e TLS com o provedor escolhido, sem enviar mensagens reais durante testes. O proxy compartilha com a API a rede `edge`; a API também compartilha a rede `database`, interna, com o PostgreSQL. A API precisa de saída para SMTP: a rede `edge` permite essa saída, mas também permite conexões entre seus membros; limitar seus participantes e filtrar tráfego no host. O proxy não integra a rede do banco. Nenhuma dessas garantias impede acesso privilegiado no host.
- `production-grants.sql` é modelo separado e não executado, incluindo a tabela Outbox. Ele exige papel de aplicação previamente criado, sem ownership nem privilégios herdados, e grants adicionais explicitamente revisados para tabelas novas; não o aplique sem revisar impacto de `REVOKE` em outros usuários. Os privilégios de migrations pertencem a outro papel.
- Antes de desbloquear Production, implementar e testar integração segura de proxy confiável e encaminhamento de esquema HTTPS, validação do issuer HTTPS e os controles de inicialização. O esboço não confia em cabeçalhos encaminhados e não garante que o Nginx Proxy Manager tenha um host configurado ou certificado válido. Testar ponta a ponta HTTPS, SMTP TLS, privilégios mínimos, falhas de secrets, rotação e isolamento de rede em ambiente isolado. Sem essas verificações, a configuração não é pronta para uso.
