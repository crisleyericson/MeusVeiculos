# Revisão de código e segurança

## Controles revisados

- Mailpit isolado em rede interna, sem porta SMTP publicada, sem relay ou encaminhamento configurado; sem privilégios adicionais, com sistema de arquivos somente leitura.
- Painel por proxy dedicado vinculado a 127.0.0.1:18025; a autenticação é aplicada pelo Mailpit. O painel e sua API podem conter mensagens sensíveis e exigem controle de acesso ao host.
- STARTTLS e autenticação obrigatórios; CA adicional restrita à imagem Staging; certificado com SAN correspondente. Chaves privadas e credenciais são montadas externamente.
- Retenção máxima configurada em 24 horas com expurgo periódico; o limite padrão de 500 mensagens pode antecipar a remoção e o armazenamento temporário é perdido na recriação.
- Production e Development não foram alterados. A mudança não adiciona endpoints de API nem altera contratos públicos.

## Evidências locais

- WSL: Compose config, build, provisionamento, migrations, grants, saúde e painel autenticado; inspeção de bind e rede SMTP interna.
- WSL: cliente SMTP independente rejeitou conexão sem STARTTLS, envio sem autenticação, senha incorreta, CA não confiável e SAN incorreto. O adaptador .NET real entregou mensagem e rejeitou CA não confiável e SAN incorreto.
- WSL: teste de integração da API em processo de teste, com SmtpTls real e Mailpit privado, percorreu convite, confirmação e recuperação pela Outbox. Não equivale a um teste de ponta a ponta da API Staging publicada.
- WSL, com SDK em container e PostgreSQL e Mailpit descartáveis: build .NET sem avisos ou erros e suíte completa com 75 testes aprovados. A mesma suíte também passou no Windows. OpenSpec strict passou.

### Consolidação (revalidação completa, nesta máquina)

- `openspec validate staging-mailpit-privado --strict` executado novamente: sem erros.
- `validate-suite-linux.sh` reexecutado (Windows, com `MSYS_NO_PATHCONV=1` para o bind mount — sem essa variável o git-bash corrompe o caminho do container): build .NET sem avisos/erros, suíte completa com 75 testes aprovados, 0 falhas, 0 ignorados.
- `validate-local.ps1`, corrigido (ver abaixo), reexecutado do início ao fim no Windows: build com as imagens já fixadas por digest, App Links 200, rejeição de segredo de assinatura ausente, de certificados de assinatura/criptografia idênticos e de `Issuer` não-HTTPS, checagens do proxy TLS de teste, persistência do key ring após reinício, negação de DDL e de acesso a tabelas legadas; limpeza automática (containers e rede) confirmada.
- `validate-linux.sh` reexecutado no WSL como `root` (exigido pelos `chown` para os grupos do Mailpit/API; o usuário padrão do WSL não tem essas permissões) a partir de uma cópia em sistema de arquivos nativo do WSL (necessário porque `/mnt/<drive>` não preserva posse/permissões Unix): repetiu com sucesso as validações já descritas acima (STARTTLS/autenticação/CA/hostname aceitos e rejeitados corretamente pelo cliente Python e pelo adaptador .NET real; subconjunto xUnit real de convite/confirmação/recuperação via Outbox contra Mailpit privado; grants e query de runtime).

## Limitações e pendências para implantação

- A expiração não foi observada por 24 horas; a verificação cobre a configuração e o comportamento periódico documentado pelo Mailpit.
- Permissões, porta, DNS, certificados, CA, credenciais, acesso por túnel e integrações devem ser verificados na VPS após autorização. Nenhuma inspeção ou implantação remota ocorreu nesta etapa. Um roteiro de implantação foi redigido (`staging-docs/roteiro-implantacao.md`), mas não executado.
- **Resolvido nesta consolidação:** o teste legado `validate-local.ps1` foi corrigido — não apenas documentado como substituído — para gerar sua própria CA e certificado do Mailpit (SAN=`mailpit`, chave privada da CA mantida fora do diretório `SMTP_CA_DIR`) e os arquivos de autenticação do Mailpit, que a composição passou a exigir. Ele continua coexistindo com `validate-linux.sh`/`validate-suite-linux.sh`, pois cobre verificações que eles não cobrem (proxy TLS reverso de teste, negação de DDL e de privilégios de superusuário/propriedade).
- **Resolvido nesta consolidação:** as imagens externas da composição publicada (`postgres:17-alpine`, usada por `postgres`/`provision`/`grants`; `nginxinc/nginx-unprivileged:alpine`, usada por `mailpit-panel`/`app-links`) foram fixadas por digest em `docker-compose.staging.yml`; `axllent/mailpit` já estava fixado. Decisão de escopo: as imagens usadas somente por ferramentas de teste efêmeras (`validate-linux.sh`, `validate-suite-linux.sh`, `test.override.yml`) e as imagens-base do `Dockerfile` de Staging (iguais às de `src/api/Dockerfile`, usado em Production) não foram fixadas — estão fora de "a composição e imagem de Staging" publicada, e fixá-las no `Dockerfile` afetaria igualmente Production, o que pertenceria a uma mudança própria.
- Confirmar acesso ao painel após recriar Mailpit devido à resolução DNS do proxy. Administradores do host ou do Docker mantêm acesso aos recursos.
