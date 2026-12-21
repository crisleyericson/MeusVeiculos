## ADDED Requirements

### Requirement: Apresentação das páginas de conta
As páginas de login, recuperação e redefinição MUST usar a identidade escura do aplicativo, estar em português brasileiro e funcionar de 320 px de largura até telas de desktop sem rolagem horizontal.

#### Scenario: Tela de celular
- **Given** um viewport de 360 x 740
- **When** a página de login é aberta
- **Then** campos e botão principal ficam visíveis sem rolagem horizontal

#### Scenario: Teclado aberto
- **Given** a altura útil reduzida pelo teclado
- **When** um campo está em foco
- **Then** a ilustração recolhe e o formulário continua alcançável

### Requirement: Interação e acessibilidade
Os campos MUST ter rótulo, os erros MUST ser anunciados como alerta e os formulários MUST funcionar sem JavaScript.

#### Scenario: Ver senha e carregamento
- **Given** JavaScript habilitado
- **When** o usuário alterna a visibilidade ou envia o formulário
- **Then** a senha alterna entre oculta e visível e o botão indica carregamento, sem envio duplo

#### Scenario: Credenciais inválidas
- **Given** uma tentativa com credenciais incorretas
- **When** o formulário é enviado
- **Then** a página mostra uma única mensagem genérica em português

### Requirement: Preservação da autenticação
O redesign MUST manter OIDC, PKCE S256, antiforgery, validação de `returnUrl`, cookie vinculado à tentativa, lockout, limite de requisições e auditoria.

#### Scenario: Fluxo autorizado
- **Given** um cliente registrado iniciando `/connect/authorize` com PKCE
- **When** o usuário entra pela nova página
- **Then** o código é emitido e trocado por tokens como antes

#### Scenario: Recursos visuais não consomem a cota
- **Given** o limite de identidade em uma requisição
- **When** CSS, script, fonte e imagem são carregados
- **Then** a requisição de login seguinte não é recusada por causa deles

### Requirement: Recuperação de senha na web
A API MUST permitir pedir o código e redefinir a senha pelo navegador, reutilizando os serviços existentes.

#### Scenario: Pedido sem enumeração
- **Given** um e-mail com ou sem conta
- **When** o código é solicitado
- **Then** a resposta visível é a mesma

#### Scenario: Redefinição válida
- **Given** um código válido recebido por e-mail e uma senha de ao menos 15 caracteres
- **When** o formulário é enviado
- **Then** a senha muda, as sessões são revogadas e o código não pode ser reutilizado

#### Scenario: Retorno ao login
- **Given** um `returnUrl` externo ou ausente
- **When** a página de recuperação é exibida
- **Then** nenhum link para esse destino é criado

### Requirement: Ajustes de repetição e erros de navegação
A interface MUST ocultar o erro anterior durante um novo envio, reaproveitar na aba o e-mail informado, mantendo-o editável e fora da URL, e apresentar páginas próprias para 400 e 429 a navegadores sem alterar as respostas da API.

#### Scenario: Nova tentativa
- **Given** uma mensagem de erro visível
- **When** o formulário é reenviado
- **Then** a mensagem some e o botão indica carregamento

#### Scenario: E-mail reaproveitado
- **Given** um e-mail digitado no login ou no pedido de código
- **When** a etapa seguinte é aberta na mesma aba
- **Then** o campo vem preenchido e pode ser alterado

#### Scenario: Erro 400 ou 429
- **Given** uma requisição recusada em `/Account/*` ou `/connect/authorize`
- **When** o cliente aceita `text/html`
- **Then** recebe a página personalizada com o mesmo código, e os demais clientes seguem com corpo vazio
