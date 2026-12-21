# Spec Delta

## Purpose

Oferecer ao aplicativo mobile uma identidade de sessão segura e observável, integrada ao provedor OIDC da API, sem exigir conectividade contínua para consultar os dados locais.

## ADDED Requirements

### Requirement: Identidade visual e acessibilidade
O aplicativo SHALL apresentar identidade visual escura consistente, Manrope local, ajuda identificável, feedback acessível e formulários responsivos com acesso à redefinição por código e requisitos reais de senha.

#### Scenario: Recuperação por código
- **WHEN** a pessoa já possui código de recuperação
- **THEN** ela pode acessar a redefinição a partir da tela de recuperação

#### Scenario: Uso com texto ampliado
- **WHEN** a pessoa usa tamanho de texto ampliado ou tela estreita
- **THEN** os campos e ações permanecem acessíveis por rolagem sem sobreposição

### Requirement: Concorrência entre logout e refresh
O sistema SHALL impedir que uma renovação em andamento restaure credenciais após logout e SHALL distinguir revogação confirmada de falhas de rede. A limpeza local SHALL ocorrer mesmo quando a revogação remota não puder ser confirmada.

#### Scenario: Logout durante refresh
- **WHEN** uma renovação pendente termina após a saída
- **THEN** suas credenciais não são restauradas nem disponibilizadas à próxima conta

#### Scenario: Operação de escrita rejeitada
- **WHEN** uma operação de escrita recebe HTTP 401
- **THEN** não é repetida automaticamente sem mecanismo de proteção contra duplicação comprovado

### Requirement: Login por navegador com PKCE
O aplicativo SHALL iniciar autenticação em navegador externo usando Authorization Code com PKCE S256 e SHALL aceitar somente um callback validado para a configuração do ambiente atual.

#### Scenario: Login concluído
- **WHEN** a pessoa conclui o login no navegador e o callback contém um código compatível com o desafio vigente
- **THEN** o aplicativo troca o código por tokens, associa a sessão à identidade retornada e exibe a área autenticada

#### Scenario: Callback inválido ou inesperado
- **WHEN** o callback não corresponde ao estado, redirect URI, issuer ou tentativa de autenticação vigente
- **THEN** o aplicativo rejeita a resposta, não armazena tokens e apresenta erro recuperável

### Requirement: Armazenamento e renovação de sessão
O aplicativo SHALL armazenar access tokens e refresh tokens em armazenamento nativo seguro, proteger seu acesso por identidade, renovar a sessão automaticamente quando possível e aplicar rotação de refresh token sem expor credenciais em logs ou na interface.

#### Scenario: Acesso com token expirado
- **WHEN** uma chamada autenticada encontra access token expirado e há refresh token válido
- **THEN** o aplicativo obtém e persiste o novo conjunto de tokens de forma atômica e repete a chamada uma vez

#### Scenario: Refresh rejeitado
- **WHEN** o provedor rejeita o refresh token ou a rotação detecta falha
- **THEN** o aplicativo remove a sessão inválida, preserva os dados locais e solicita novo login

### Requirement: Logout e sessão expirada
O aplicativo SHALL permitir saída explícita, revogar a sessão quando o provedor suportar revogação e comunicar uma sessão expirada sem apagar dados locais.

#### Scenario: Saída explícita
- **WHEN** a pessoa solicita sair da conta
- **THEN** o aplicativo tenta revogar a sessão, remove os tokens locais e retorna à garagem local (mudança `uso-local-e-backup`)

#### Scenario: Aplicativo aberto offline
- **WHEN** o aplicativo é aberto sem internet com uma sessão local previamente válida
- **THEN** o aplicativo permite acesso aos dados locais sem exigir login online, sinaliza a indisponibilidade de rede e não tenta apagar a sessão

### Requirement: Fluxos de conta existentes
O aplicativo SHALL reutilizar os contratos aprovados da API para recuperação (`POST /v1/conta/recuperar`), redefinição (`POST /v1/conta/redefinir`), aceite de convite (`POST /v1/convites/aceitar`), confirmação (`POST /v1/conta/confirmar`) e alteração autenticada de senha (`POST /v1/conta/senha`), preservando validações, autorização, respostas de erro e prevenção de enumeração.

#### Scenario: Operação de conta
- **WHEN** a pessoa envia dados válidos para um fluxo de conta
- **THEN** o aplicativo envia somente os campos do contrato e trata o status de sucesso correspondente sem expor tokens ou detalhes internos

#### Scenario: Conta não enumerável
- **WHEN** a operação recebe email inexistente ou não autorizado
- **THEN** o aplicativo apresenta resposta genérica compatível com a política da API e não revela se a conta existe

### Requirement: Perfil autenticado
O aplicativo SHALL consultar `GET /v1/conta/perfil` com Bearer e SHALL exibir somente `id`, `email` e `emailConfirmado`; a identidade SHALL ser determinada exclusivamente pelo servidor, sem aceitar identificador de proprietário enviado pelo cliente.

#### Scenario: Perfil da sessão atual
- **WHEN** uma sessão autenticada consulta o perfil
- **THEN** a API retorna os dados da identidade autenticada e o aplicativo não substitui essa identidade por valor fornecido pela interface

#### Scenario: Perfil sem autenticação
- **WHEN** o perfil é consultado sem Bearer válido
- **THEN** o aplicativo trata a resposta como não autorizada e não exibe dados de outra identidade
