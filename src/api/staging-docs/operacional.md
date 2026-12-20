# Operação da composição Staging

Esta é uma preparação para homologação, não uma autorização de publicação. Production possui validações próprias; a publicação depende de verificação do ambiente e autorização. Os comandos operacionais devem ser revistos e validados no ambiente de destino; não foram executados na VPS. Consulte também `../staging/README.md`.

## Antes de iniciar

- Preserve a árvore `src/api`, incluindo Dockerfile, projetos, `staging/` e `staging-docs/`; o Compose compila a imagem a partir desse contexto. Use uma versão identificável e registre a imagem anterior e a versão do banco antes de qualquer atualização.
- Verifique a rede externa existente com `docker network inspect "$PROXY_NETWORK"`. `PROXY_NETWORK` pode apontar para `proxy-network`; não a recrie se estiver em uso. Configure `TRUSTED_PROXY_IP` com o IP efetivo e estável do NPM nessa rede, sem presumir um valor fixo. Restrinja os participantes da rede.
- O NPM termina HTTPS e encaminha **HTTP para a porta 8080** do serviço `meusveiculos-staging-api` na rede externa. Confirme o nome DNS efetivo do serviço na rede e configure o proxy para substituir `X-Forwarded-For` e `X-Forwarded-Proto`. Configure `ISSUER` HTTPS e `ALLOWED_HOST` igual ao host do issuer. Não exponha diretamente o PostgreSQL nem a porta da API ao público.
- Defina fora do repositório os oito arquivos indicados no README: senhas do administrador, migrations e runtime, as duas conexões, duas senhas de certificados e senha SMTP. As conexões usam host `postgres`, banco `meusveiculos_staging` e os respectivos usuários `mv_migrations` e `mv_runtime`.
- Configure `CERT_DIR` com `sign.pfx` e `encrypt.pfx`, distintos e com chave privada, e as variáveis SMTP indicadas no README. Staging usa Mailpit privado em `mailpit:1025`, com STARTTLS e autenticação obrigatórios. Nunca use credenciais reais nos testes locais.
- Restrinja diretórios e arquivos externos aos usuários autorizados; confirme UID/GID da imagem e permissões efetivas no host e nos containers. As montagens dos certificados e secrets devem ser somente leitura para a API. O volume de chaves deve ser gravável pela API e persistente. Valide no Linux de destino, inclusive após atualização de imagens.
- Confirme o fingerprint da assinatura Android e a publicação do `assetlinks.json` correto antes de configurar App Links; o arquivo atual corresponde à assinatura de desenvolvimento local.

## Sequência prevista

### Mailpit privado

- Antes de implantar, prepare fora do repositório uma CA interna exclusiva de Staging e um certificado de servidor com SAN `DNS:mailpit` e uso de autenticação de servidor. Guarde a chave da CA offline e não a inclua no contexto de build. `SMTP_CA_DIR` deve apontar para uma pasta contendo **somente** o certificado público `ca.crt`; a imagem específica de Staging incorpora esse certificado à cadeia normal do sistema, sem desabilitar validações TLS. A rotação da CA exige reconstrução da imagem da API e procedimento coordenado de rotação do certificado.
- Configure `MAILPIT_TLS_CERT_FILE` e `MAILPIT_TLS_KEY_FILE`, além de `MAILPIT_SMTP_AUTH_FILE` e `MAILPIT_UI_AUTH_FILE` externos. Os arquivos de autenticação seguem o formato do Mailpit `usuario:senha` ou hash suportado; o usuário e a senha SMTP devem corresponder a `SMTP_USER` e `SMTP_PASSWORD_FILE`. Use credenciais distintas para painel e SMTP. Confirme leitura dos arquivos pelo UID/GID `10001:10001`, com diretórios protegidos, e que a API leia apenas seus próprios secrets.
- O SMTP não publica porta no host. Um proxy dedicado ao painel participa da rede SMTP interna e de uma rede própria e publica apenas `127.0.0.1:18025`; o Mailpit autentica o painel. Acesse futuramente com `ssh -N -L 18025:127.0.0.1:18025 vps`, se a porta local estiver livre. Não configure host NPM para o painel. Usuários locais com acesso ao Docker ou à máquina podem alcançar recursos internos: o isolamento não é uma barreira contra administradores do host.
- `MP_MAX_AGE=24h` usa expurgo periódico, não exclusão no instante exato de 24 horas. O limite padrão de 500 mensagens pode causar remoção antecipada. A base temporária do Mailpit é descartada ao recriar o container; trate mensagens como sensíveis. Após recriar o Mailpit, confirme o acesso ao painel e reinicie o proxy dedicado se necessário para atualizar a resolução DNS. Não configure relay nem encaminhamento externo. O comportamento não substitui a validação de SMTP real exigida em Production.
- Em uma futura sessão autorizada, confirmar a porta de loopback livre, materiais TLS, permissões e nome do serviço; validar configuração, construir e iniciar a composição, verificar o painel autenticado, rede privada, entrega pela Outbox e rejeições SMTP/TLS. Não registrar conteúdo de mensagens nem credenciais.

Após revisão e autorização operacional, com variáveis e arquivos externos configurados, execute na pasta `src/api`:

```sh
docker compose -f docker-compose.staging.yml config --quiet
docker compose -f docker-compose.staging.yml up -d --build
docker compose -f docker-compose.staging.yml ps -a
```

O Compose espera o PostgreSQL saudável e executa `provision`, `migrations` e `grants` nessa ordem antes da API. Confira o sucesso de cada serviço e o health da API. A identidade runtime não deve executar migrations nem possuir objetos ou privilégios administrativos. Bootstrap administrativo e registro do cliente exigem procedimentos próprios validados.

## Recuperação e rollback

Antes de atualizar, produza e teste em ambiente isolado um backup consistente do PostgreSQL, das chaves Data Protection e dos certificados necessários para lê-las. Proteja os backups e documente versões e compatibilidade de schema. Nunca remova volumes persistentes com `down --volumes`.

Os scripts `staging/backup-staging.sh` e `staging/restore-staging.sh` exigem GnuPG, Python 3 e fingerprints de 40 caracteres. O backup é criptografado para a chave pública indicada e assinado pela chave privada indicada; os arquivos de dados e os metadados são vinculados por manifesto assinado. Prepare e valide a confiança dos fingerprints fora de banda, mantenha a chave de descriptografia e sua recuperação fora da VPS e copie o backup criptografado para armazenamento externo. O assinante deve estar disponível ao GnuPG do operador e desbloqueado no agente quando necessário; os scripts não recebem senhas em argumentos. Uma restauração precisa de acesso controlado à chave de descriptografia, por exemplo mediante agente seguro, sem presumir que ela já esteja no servidor.

Com janela de manutenção autorizada, suspenda a API e qualquer outro gravador do banco e das chaves, mantenha o PostgreSQL e o container parado da API disponíveis e execute, a partir de `src/api`:

```sh
bash staging/backup-staging.sh /caminho/externo/backup-novo FINGERPRINT_DESTINATARIO FINGERPRINT_ASSINANTE
```

O diretório de destino precisa ser novo. O pacote contém dump do PostgreSQL, anel Data Protection, conteúdo de `CERT_DIR`, as duas senhas dos certificados da API e os arquivos externos do Mailpit: certificado, chave, CA pública e autenticação SMTP/painel. A chave privada da CA não é incluída. O operador precisa ter permissão de leitura dos arquivos externos para produzir o backup; não amplie o acesso dos containers. Para a restauração automatizada, `CERT_DIR` deve conter somente `sign.pfx` e `encrypt.pfx`; outros arquivos são rejeitados na extração. Se houve rotação e chaves antigas exigem outros certificados ou senhas, preserve-os separadamente e valide a recuperação de todo o histórico antes de confiar no backup.

Para um ensaio isolado, configure outro `COMPOSE_PROJECT_NAME` e os arquivos externos exigidos pelo Compose. Crie apenas PostgreSQL e roles, confira que `provision` terminou com código zero e prepare o volume vazio; não execute migrations nem inicie a API antes de restaurar:

```sh
docker compose -f docker-compose.staging.yml up -d provision
docker compose -f docker-compose.staging.yml ps -a
docker volume create --label "com.docker.compose.project=$COMPOSE_PROJECT_NAME" --label com.docker.compose.volume=keys "${COMPOSE_PROJECT_NAME}_keys"
```

Em seguida use, somente depois de confirmar o projeto e o destino:

```sh
bash staging/restore-staging.sh /caminho/externo/backup /caminho/novo/materiais-restaurados FINGERPRINT_ASSINANTE
```

O script copia os arquivos criptografados para um diretório temporário privado antes da verificação; reserve espaço suficiente no filesystem temporário ou configure `TMPDIR` protegido com capacidade adequada. Ele verifica assinaturas e manifesto antes de alterar o banco, rejeita banco com objetos e volume de chaves não vazio, restaura as chaves no volume e aplica o dump em transação única. Certificados e senhas ficam no diretório novo, com acesso restrito: configure `CERT_DIR`, `SIGNING_PASSWORD_FILE` e `ENCRYPTION_PASSWORD_FILE` para os arquivos restaurados. Em `mailpit/` ficam os arquivos do SMTP e painel: configure os respectivos caminhos, copie somente `ca.crt` para o diretório de `SMTP_CA_DIR` e ajuste proprietário/grupo e permissões para os UID/GID efetivos da API e Mailpit. Confirme a leitura antes de iniciar serviços. Esse diretório contém material sensível em claro e precisa permanecer protegido. Se uma etapa falhar, trate o destino como restauração parcial; não reutilize nem apague dados existentes automaticamente.

O arquivo `README.txt` assinado registra a imagem de origem. Use a mesma imagem identificada no teste de restauração; antes de usar outra versão, confirme explicitamente a compatibilidade do schema e das migrations. O teste descartável não prova que backups reais são íntegros nem substitui cópia externa, gestão de chaves, retenção ou ensaios periódicos.

O rollback exige uma imagem anterior identificada e compatibilidade comprovada com o schema atual; o Compose atual usa uma imagem local construída do código, portanto `--build` reconstruiria o código corrente e não garante retorno à versão anterior. Caso o schema não seja retrocompatível, planeje restauração coordenada de banco e chaves a partir de backups compatíveis. O procedimento de restauração, incluindo perda de dados entre backup e falha, deve ser testado e aprovado antes da publicação. Não execute comandos de restauração sobre dados reais sem autorização operacional.

## Verificações após publicação autorizada

- Confirmar saúde e discovery via HTTPS, certificado válido, host permitido e rejeição de cabeçalhos encaminhados por origem não confiável.
- Confirmar rede privada, permissões Linux, grants, persistência e recuperação de dados protegidos após reinício.
- Validar captura pelo Mailpit com dados controlados e autorização específica; verificar App Links no domínio e no aplicativo distribuído. Para Production, permanece necessária validação separada de SMTP real.
- Registrar versão da imagem, resultado das migrations, backup e procedimento de rollback. A preparação local não comprova estes controles no destino.
