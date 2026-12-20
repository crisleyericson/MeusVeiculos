# Roteiro de implantação em Staging (VPS) — rascunho para aprovação

Este roteiro **não foi executado**. Nenhum destes passos acessou a VPS, fez push ou implantou qualquer coisa; é a proposta a ser avaliada e aprovada antes de qualquer execução remota. Ele assume os parâmetros abaixo, informados para esta consolidação, e deve ser revisto por quem detém acesso à VPS antes de rodar qualquer comando nela. Onde um valor depende de inspeção do ambiente de destino (ex.: IP do proxy), o roteiro diz isso explicitamente em vez de presumir.

## Parâmetros considerados

| Item | Valor |
| --- | --- |
| Acesso SSH | `ssh vps` |
| Diretório na VPS | `/home/crisley/meusveiculos-staging` |
| Rede externa do proxy (NPM) | `proxy-network` |
| Host da API | `meusveiculos-api.srv1921690.hstgr.cloud` |
| Host do App Links | `meusveiculos-auth.srv1921690.hstgr.cloud` |
| Painel do Mailpit (privado) | `127.0.0.1:18025` (somente loopback, via túnel SSH) |
| Client ID do app mobile | `meusveiculos-mobile-dev` |
| Redirect URI proposto | `https://meusveiculos-auth.srv1921690.hstgr.cloud/mobile/callback` |
| Pacote Android | `com.meusveiculos.meus_veiculos.dev` |

Observação sobre os hosts: a API e o App Links usam **subdomínios distintos** (`meusveiculos-api...` e `meusveiculos-auth...`). Isso exige dois hosts configurados no Nginx Proxy Manager, cada um com seu próprio certificado TLS, apontando para os serviços `meusveiculos-staging-api` e `meusveiculos-staging-app-links`, ambos na porta 8080. O `ISSUER` e o `ALLOWED_HOST` da API devem usar o host da própria API (`meusveiculos-api...`), não o do App Links.

## 0. Pré-condições a confirmar antes de iniciar (não presumir)

- Que `/home/crisley/meusveiculos-staging` existe, pertence ao usuário correto e tem espaço e permissões adequadas; se for a primeira implantação, criar com permissões restritas (não world-readable), já que vai conter segredos.
- Que a rede `proxy-network` já existe na VPS e é a mesma usada pelo NPM (`docker network inspect proxy-network`); **não recriar**.
- O IP efetivo e estável do NPM dentro de `proxy-network`, para `TRUSTED_PROXY_IP` — não documentado aqui porque depende de inspeção do ambiente real; deve ser obtido na própria VPS no momento da implantação (pode mudar se o NPM for recriado).
- Que os dois hosts (`meusveiculos-api...` e `meusveiculos-auth...`) já resolvem via DNS para a VPS e que certificados TLS válidos podem ser emitidos/renovados para ambos no NPM.
- Que a porta local `18025` está livre na VPS para o painel do Mailpit, e que o acesso a ela será sempre via túnel SSH (`ssh -N -L 18025:127.0.0.1:18025 vps`), nunca exposta publicamente.
- Que a assinatura do aplicativo Android que será de fato distribuído (debug/dev, conforme o pacote `com.meusveiculos.meus_veiculos.dev`) está confirmada, e que o `assetlinks.json` publicado em `staging-docs/assetlinks.json` corresponde a essa assinatura — hoje o arquivo no repositório reflete a assinatura de desenvolvimento local; confirmar se é essa que será usada antes de publicar.

## 1. Preparar os arquivos externos (fora do repositório, na VPS)

Em `/home/crisley/meusveiculos-staging` (fora da árvore versionada), gerar/posicionar, com permissões restritas:

- Os 8 segredos já previstos antes do Mailpit: `admin_password`, `migration_password`, `runtime_password`, `migration_connection`, `runtime_connection`, `signing_password`, `encryption_password`, `smtp_password` (ver `staging/README.md` e `staging-docs/operacional.md`).
- Os certificados `sign.pfx`/`encrypt.pfx` (distintos, com chave privada) em `CERT_DIR`.
- A CA interna exclusiva de Staging: gerar offline, manter a chave privada da CA **fora** da VPS de execução (ou em local protegido e não versionado), e expor apenas `ca.crt` em um diretório (`SMTP_CA_DIR`) que contenha **somente** esse arquivo.
- Certificado de servidor do Mailpit com `SAN=DNS:mailpit`, assinado por essa CA, mais os arquivos `MAILPIT_TLS_CERT_FILE`/`MAILPIT_TLS_KEY_FILE`.
- `MAILPIT_SMTP_AUTH_FILE`/`MAILPIT_UI_AUTH_FILE`, com credenciais de painel e de SMTP **distintas** entre si; a credencial SMTP deve corresponder ao `SMTP_USER`/`SMTP_PASSWORD_FILE` configurados para a API.
- Confirmar leitura desses arquivos pelo UID/GID efetivo dos containers (`10001:10001` no Mailpit, UID da imagem da API) no Linux de destino — permissões não se comportam da mesma forma observada em Windows/Docker Desktop.

Nenhum desses arquivos deve ir para o repositório Git.

## 2. Levar o código para a VPS

- Preferir `git fetch`/`git checkout` de uma tag ou commit identificado dentro de `/home/crisley/meusveiculos-staging`, para manter rastreabilidade de qual versão está publicada — evitar copiar arquivos soltos.
- Registrar o commit/tag publicado e a versão anterior, para permitir rollback (ver seção "Recuperação e rollback" em `operacional.md`).

## 3. Configurar as variáveis de ambiente específicas desta VPS

Com base nos parâmetros acima (os valores entre `<>` dependem de inspeção do ambiente real, não presumidos aqui):

```sh
export PROXY_NETWORK=proxy-network
export TRUSTED_PROXY_IP=<IP do NPM confirmado na rede proxy-network>
export ISSUER=https://meusveiculos-api.srv1921690.hstgr.cloud/
export ALLOWED_HOST=meusveiculos-api.srv1921690.hstgr.cloud
export SMTP_FROM=<remetente definido para Staging>
export SMTP_USER=<usuário SMTP combinado com MAILPIT_SMTP_AUTH_FILE>
export CERT_DIR=/home/crisley/meusveiculos-staging/certs
export SMTP_CA_DIR=/home/crisley/meusveiculos-staging/ca
export ADMIN_PASSWORD_FILE=/home/crisley/meusveiculos-staging/secrets/admin_password
export MIGRATION_PASSWORD_FILE=/home/crisley/meusveiculos-staging/secrets/migration_password
export RUNTIME_PASSWORD_FILE=/home/crisley/meusveiculos-staging/secrets/runtime_password
export MIGRATION_CONNECTION_FILE=/home/crisley/meusveiculos-staging/secrets/migration_connection
export RUNTIME_CONNECTION_FILE=/home/crisley/meusveiculos-staging/secrets/runtime_connection
export SIGNING_PASSWORD_FILE=/home/crisley/meusveiculos-staging/secrets/signing_password
export ENCRYPTION_PASSWORD_FILE=/home/crisley/meusveiculos-staging/secrets/encryption_password
export SMTP_PASSWORD_FILE=/home/crisley/meusveiculos-staging/secrets/smtp_password
export MAILPIT_TLS_CERT_FILE=/home/crisley/meusveiculos-staging/mailpit/tls.crt
export MAILPIT_TLS_KEY_FILE=/home/crisley/meusveiculos-staging/mailpit/tls.key
export MAILPIT_SMTP_AUTH_FILE=/home/crisley/meusveiculos-staging/mailpit/smtp-auth
export MAILPIT_UI_AUTH_FILE=/home/crisley/meusveiculos-staging/mailpit/ui-auth
```

Os caminhos acima são sugestões de organização dentro do diretório informado; ajustar conforme convenção já em uso na VPS, se houver.

## 4. Validar, construir e subir (somente após autorização específica para esta etapa)

```sh
cd /home/crisley/meusveiculos-staging/src/api
docker compose -f docker-compose.staging.yml config --quiet
docker compose -f docker-compose.staging.yml up -d --build
docker compose -f docker-compose.staging.yml ps -a
```

Conferir, nessa ordem: PostgreSQL saudável; `provision`, `migrations` e `grants` concluídos com sucesso; `meusveiculos-staging-api` saudável; `mailpit` sem porta publicada no host; `mailpit-panel` publicado apenas em `127.0.0.1:18025`.

### Bootstrap administrativo

Após a autorização de implantação e com a API saudável, execute `bash staging/bootstrap-admin.sh` em terminal seguro. O script solicita o e-mail e a senha sem eco e encaminha a senha pela entrada padrão para um arquivo temporário privado no `/tmp` do container, removido ao término. A senha não aparece nos argumentos ou na configuração persistente do Docker. O acesso administrativo ao host ou ao Docker continua permitindo acesso ao container e à sua memória. O bootstrap preserva a regra existente: se já houver administrador, não cria outro nem redefine a senha. Valide o acesso com o procedimento de cliente aprovado; não registre a senha ou tokens.

## 5. Configurar o Nginx Proxy Manager

- Host 1: `meusveiculos-api.srv1921690.hstgr.cloud` → alias `meusveiculos-staging-api`, porta 8080 (HTTP interno), com TLS terminado no NPM, repassando `X-Forwarded-For`/`X-Forwarded-Proto` corretos.
- Host 2: `meusveiculos-auth.srv1921690.hstgr.cloud` → alias `meusveiculos-staging-app-links`, porta 8080, para servir `assetlinks.json` e, futuramente, a página/endpoint de retorno do fluxo mobile (`/mobile/callback`). Confirmar com o time mobile se esse callback já é tratado pela própria API, por `app-links`, ou se depende de um recurso ainda não implementado — este roteiro **não presume** a existência desse endpoint; ele apenas reserva o host e o caminho propostos.
- Antes de configurar os hosts, confirme que os aliases específicos ainda não são usados na rede compartilhada. Não use os nomes genéricos `api` ou `app-links` no NPM: podem pertencer a outros projetos.
- Não configurar nenhum host do NPM para o Mailpit ou seu painel.

## 6. Acesso ao painel do Mailpit (sempre via túnel)

```sh
ssh -N -L 18025:127.0.0.1:18025 vps
```

E então abrir `http://127.0.0.1:18025` localmente, autenticando com as credenciais de `MAILPIT_UI_AUTH_FILE`. Nunca publicar essa porta além do loopback da VPS.

## 7. Registro do cliente mobile (procedimento próprio, não coberto por este roteiro)

Os valores abaixo são a **proposta** a registrar quando o procedimento de bootstrap/registro de cliente (já mencionado como pendente em `operacional.md`) for executado — este roteiro não o substitui nem o executa:

- Client ID: `meusveiculos-mobile-dev`.
- Redirect URI proposto: `https://meusveiculos-auth.srv1921690.hstgr.cloud/mobile/callback` — confirmar que é exatamente esse o caminho servido/validado como App Link antes de registrar, e que corresponde ao pacote Android abaixo.
- Pacote Android: `com.meusveiculos.meus_veiculos.dev` — confirmar que `assetlinks.json` publicado em `meusveiculos-auth.srv1921690.hstgr.cloud` declara este pacote com o fingerprint da assinatura que será de fato distribuída.

## 8. Verificações após a implantação

Mesma lista de `operacional.md` (seção "Verificações após publicação autorizada"), aplicada aos dois hosts e ao painel do Mailpit via túnel: saúde/discovery HTTPS, certificado válido, rejeição de cabeçalhos encaminhados não confiáveis, grants e permissões Linux, persistência das chaves após reinício, captura de uma mensagem de teste pelo Mailpit (sem dados reais), App Links nos dois lados (domínio e app).

## 9. Rollback

Seguir a seção "Recuperação e rollback" de `operacional.md`: backup testado de PostgreSQL e chaves antes de atualizar; imagem/commit anterior identificado; nunca `down --volumes` em dados a preservar.

## Fora do escopo deste roteiro

- Qualquer execução na VPS, push ou deploy — este documento só será executado após aprovação explícita, passo a passo, e nenhuma etapa foi disparada ao redigi-lo.
- Qualquer alteração em Production ou Development.
- O conteúdo exato do endpoint `/mobile/callback` e a lógica de App Links do lado do app, que pertencem ao workstream mobile e exigem sua própria aprovação.
