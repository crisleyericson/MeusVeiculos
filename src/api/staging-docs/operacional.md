# Operação da composição Staging

Esta é uma preparação para homologação, não uma autorização de publicação. Production possui validações próprias; a publicação depende de verificação do ambiente e autorização. Os comandos operacionais devem ser revistos e validados no ambiente de destino; não foram executados na VPS. Consulte também `../staging/README.md`.

## Antes de iniciar

- Preserve a árvore `src/api`, incluindo Dockerfile, projetos, `staging/` e `staging-docs/`; o Compose compila a imagem a partir desse contexto. Use uma versão identificável e registre a imagem anterior e a versão do banco antes de qualquer atualização.
- Verifique a rede externa existente com `docker network inspect "$PROXY_NETWORK"`. `PROXY_NETWORK` pode apontar para `proxy-network`; não a recrie se estiver em uso. Configure `TRUSTED_PROXY_IP` com o IP efetivo e estável do NPM nessa rede, sem presumir um valor fixo. Restrinja os participantes da rede.
- O NPM termina HTTPS e encaminha **HTTP para a porta 8080** do serviço `api` na rede externa. Confirme o nome DNS efetivo do serviço na rede e configure o proxy para substituir `X-Forwarded-For` e `X-Forwarded-Proto`. Configure `ISSUER` HTTPS e `ALLOWED_HOST` igual ao host do issuer. Não exponha diretamente o PostgreSQL nem a porta da API ao público.
- Defina fora do repositório os oito arquivos indicados no README: senhas do administrador, migrations e runtime, as duas conexões, duas senhas de certificados e senha SMTP. As conexões usam host `postgres`, banco `meusveiculos_staging` e os respectivos usuários `mv_migrations` e `mv_runtime`.
- Configure `CERT_DIR` com `sign.pfx` e `encrypt.pfx`, distintos e com chave privada, e as variáveis SMTP indicadas no README. O adaptador usa STARTTLS; confirme compatibilidade e autenticação com o provedor antes de usar. Nunca use credenciais reais nos testes locais.
- Restrinja diretórios e arquivos externos aos usuários autorizados; confirme UID/GID da imagem e permissões efetivas no host e nos containers. As montagens dos certificados e secrets devem ser somente leitura para a API. O volume de chaves deve ser gravável pela API e persistente. Valide no Linux de destino, inclusive após atualização de imagens.
- Confirme o fingerprint da assinatura Android e a publicação do `assetlinks.json` correto antes de configurar App Links; o arquivo atual corresponde à assinatura de desenvolvimento local.

## Sequência prevista

Após revisão e autorização operacional, com variáveis e arquivos externos configurados, execute na pasta `src/api`:

```sh
docker compose -f docker-compose.staging.yml config --quiet
docker compose -f docker-compose.staging.yml up -d --build
docker compose -f docker-compose.staging.yml ps -a
```

O Compose espera o PostgreSQL saudável e executa `provision`, `migrations` e `grants` nessa ordem antes da API. Confira o sucesso de cada serviço e o health da API. A identidade runtime não deve executar migrations nem possuir objetos ou privilégios administrativos. Bootstrap administrativo e registro do cliente exigem procedimentos próprios validados.

## Recuperação e rollback

Antes de atualizar, produza e teste em ambiente isolado um backup consistente do PostgreSQL, das chaves Data Protection e dos certificados necessários para lê-las. Proteja os backups e documente versões e compatibilidade de schema. Nunca remova volumes persistentes com `down --volumes`.

O rollback exige uma imagem anterior identificada e compatibilidade comprovada com o schema atual; o Compose atual usa uma imagem local construída do código, portanto `--build` reconstruiria o código corrente e não garante retorno à versão anterior. Caso o schema não seja retrocompatível, planeje restauração coordenada de banco e chaves a partir de backups compatíveis. O procedimento de restauração, incluindo perda de dados entre backup e falha, deve ser testado e aprovado antes da publicação. Não execute comandos de restauração sobre dados reais sem autorização operacional.

## Verificações após publicação autorizada

- Confirmar saúde e discovery via HTTPS, certificado válido, host permitido e rejeição de cabeçalhos encaminhados por origem não confiável.
- Confirmar rede privada, permissões Linux, grants, persistência e recuperação de dados protegidos após reinício.
- Validar SMTP com destinatário controlado e autorização específica; verificar App Links no domínio e no aplicativo distribuído.
- Registrar versão da imagem, resultado das migrations, backup e procedimento de rollback. A preparação local não comprova estes controles no destino.
