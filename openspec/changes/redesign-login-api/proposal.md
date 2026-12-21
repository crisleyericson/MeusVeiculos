# Proposal

Estado: **em implementação**. Em 21/12/2026 foi escolhida a proposta B — Estrada, com refinamentos, e aprovada a página web de recuperação de senha.

## Why

A tela de login da API, aberta pelo navegador externo no fluxo do aplicativo, não tem identidade visual nem adaptação a celular. Em 21/12/2026 a prioridade passou a ser o redesign das telas de autenticação, começando por ela.

## Diagnóstico da interface atual

- `Pages/Account/Login.cshtml` contém apenas um `<form>`: sem `doctype`, `head`, `viewport`, `lang`, layout ou CSS.
- Não há visualização de senha, link de recuperação nem estado de carregamento.
- O erro de credenciais é uma lista sem estilo. As validações automáticas do ASP.NET podem aparecer em inglês.
- A API não serve arquivos estáticos (`wwwroot` e `UseStaticFiles` não existem).
- O limitador global conta qualquer caminho fora das categorias específicas como `identidade` (20 por minuto por IP). CSS, fonte e imagem servidos depois de `UseRateLimiter` consumiriam a cota do login.
- Respostas 400 (`returnUrl` inválido) e 429 (limite) não têm página.

## What Changes

- Substituir a marcação do login pela proposta B — Estrada: tema escuro, mobile-first, português, Manrope e a paleta do Flutter.
- Refinamentos aprovados: ilustração cerca de 15% mais baixa, linhas azuis levemente destacadas, campos arredondados, microinterações discretas, adaptação ao teclado e remoção do rodapé "Conexão protegida".
- Criar recuperação de senha na web em dois passos, porque o e-mail entrega um código e não um link: `/Account/Recuperar` (pedir o código) e `/Account/Redefinir` (e-mail, código e nova senha).
- Reutilizar `RecoveryQueue` e `Accounts.Reset`, sem alterar os serviços, o e-mail ou os endpoints `/v1`.
- Servir CSS, JavaScript, fonte e imagem pela própria API, antes do limitador de requisições, sem CDN.

## Preservado

OIDC, Authorization Code com PKCE S256, validação de `returnUrl`, antiforgery, cookie vinculado à tentativa (`flow`), lockout, limite de requisições, auditoria, mensagem única contra enumeração, `no-store` e `no-referrer`. `Login.cshtml.cs` não muda de comportamento.

## Escolha visual

Proposta B — Estrada (`mockups/proposta-b.png`). As demais (`proposta-a.png`, `proposta-c.png`) ficam como registro.

## Fora de escopo

Telas Flutter, convite e confirmação na web, páginas próprias para respostas 400 e 429, mudança de contrato, migrations, deploy.

## Pendências anteriores (não bloqueiam)

A mudança `mobile-autenticacao-segura` continua ativa, com 25 de 33 tarefas concluídas. Suas pendências, incluindo o redesign Flutter (7.1–7.5) e a investigação de TLS/Mailpit (7.6), permanecem registradas no `tasks.md` dela. As pendências do staging não são alteradas.

## Capabilities

### New Capabilities
- `api-login-ui`: apresentação e acessibilidade das páginas de login e recuperação de senha da API.

### Modified Capabilities
- Nenhuma.

## Impact

`src/api/MeusVeiculos.Api` (`Pages/`, novo `wwwroot/`, ordem do pipeline em `Program.cs` para os arquivos estáticos) e testes de integração do fluxo de login. `Program.cs` já tem alterações não commitadas, que serão preservadas.
