# Design

## Estrutura

- `Pages/Shared/_Layout.cshtml`: documento, `viewport` com `interactive-widget=resizes-content`, ilustração, marca e painel.
- `Pages/Account/Login.cshtml`: apenas marcação. `Login.cshtml.cs` não muda.
- `Pages/Account/Recuperar.cshtml(.cs)` e `Redefinir.cshtml(.cs)`: Razor Pages que chamam `RecoveryQueue.Schedule` e `Accounts.Reset`.
- `wwwroot/`: `conta.css`, `conta.js`, `manrope.ttf` (com `OFL.txt`) e `estrada.webp`, derivada de `estrada-azul.png` com as linhas realçadas.

## Segurança

- Antiforgery automático das Razor Pages em todos os formulários.
- `returnUrl` só vira link quando é local e começa com `/connect/authorize?`, a mesma regra do login. Nunca há redirecionamento automático a partir das páginas de recuperação.
- Pedir o código responde igual para conta existente ou não.
- A redefinição mantém política de senha, validade de 30 minutos, uso único, revogação das sessões e auditoria. O erro é único.
- O código e a senha só trafegam no corpo do POST. Espaços e quebras de linha colados junto ao código são removidos.
- `/Account/*` continua na cota `identidade` (20 por minuto por IP).
- `UseStaticFiles` fica depois da exigência de HTTPS e antes de `UseRateLimiter`. Só os arquivos estáticos recebem cache público; as páginas continuam `no-store`.
- Sem script ou estilo inline.

## Comportamento

- Sem JavaScript os formulários funcionam; o botão de ver senha fica oculto.
- Com JavaScript: ver/ocultar senha, carregamento no envio e prevenção de envio duplo.
- Teclado: o viewport redimensiona o conteúdo e, abaixo de 620 px de altura, a ilustração recolhe. Onde o navegador não redimensiona (iOS), `visualViewport` aplica a mesma classe.
- Microinterações respeitam `prefers-reduced-motion`.

## Ajustes após a aprovação visual

- O e-mail fica em `sessionStorage` (só a aba, sem cookie nem URL). Sem JavaScript o campo apenas não vem preenchido.
- 400 e 429 de navegação usam `wwwroot/erro-400.html` e `erro-429.html`, sem reexecutar o pipeline nem consumir a cota. Só valem para respostas vazias, com `Accept: text/html`, em `/Account/*` e `/connect/authorize`.

## Alternativas rejeitadas

- Link de redefinição no e-mail: altera o contrato do e-mail usado pelo aplicativo.
- Orientar o usuário a voltar ao app: substituída pela decisão de ter a página web.
- CSS e fonte embutidos na página: aumentam cada resposta e impedem cache.

## Migração e rollback

Sem migrations nem mudança de dados. O rollback é remover as páginas novas e `wwwroot/` e restaurar `Login.cshtml`.
