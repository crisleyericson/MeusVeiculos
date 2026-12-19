# Proposal

## Why

O aplicativo Flutter atual abre diretamente uma garagem local sem identidade, rede ou isolamento por usuário. A API já oferece Authorization Code com PKCE S256, portanto esta mudança cria a fronteira segura entre a identidade da API e a experiência mobile sem antecipar a sincronização.

## What Changes

- Introduzir autenticação mobile integrada ao issuer da API usando navegador externo e Authorization Code + PKCE S256.
- Definir callback seguro, renovação automática, rotação de refresh token, logout e revogação.
- Armazenar credenciais somente em armazenamento seguro nativo e tratar sessão expirada sem perder o modo offline.
- Planejar configuração separada para Development e Production, incluindo HTTPS, `adb reverse`, confiança de certificados e Android App Links, sem desabilitar TLS.
- Integrar a sessão à inicialização Flutter, preservando veículos e operações locais existentes e evitando mistura de dados entre identidades.
- Planejar telas de entrada, login, recuperação de senha, convite, estado da sessão, perfil e saída, preservando a identidade visual existente.
- Avaliar e selecionar dependências para OAuth/OIDC, armazenamento seguro, HTTP e cliente OpenAPI.
- Definir pré-requisitos verificáveis para bootstrap administrativo, registro do cliente mobile e testes no Samsung.
- Reutilizar os contratos existentes de recuperação, redefinição, convite, confirmação e alteração de senha, verificando DTOs, validações, autorização, erros e prevenção de enumeração.
- Planejar `GET /v1/conta/perfil`, autenticado por Bearer, retornando somente `id`, `email` e `emailConfirmado`, sempre resolvido pela identidade autenticada no servidor.
- Exigir confirmação explícita no primeiro login para dados locais sem proprietário, com opção de decidir posteriormente, vinculação transacional e idempotente, preservação de pendências e sem atribuição automática.
- Incluir testes automatizados, UAT no Samsung, estratégia de HTTPS local e validação OpenSpec strict antes da aprovação do planejamento.

## Capabilities

O redesign aprovado acrescenta Manrope local, identidade escura consistente, formulários com ilustração de estrada, mensagens acessíveis e garagem responsiva baseada no mockup. A garagem usa apenas dados reais do repositório escopado; dados simulados são exclusivos de testes. A investigação de TLS e Mailpit é independente e não bloqueia a interface.

### New Capabilities
- `mobile-authentication`: autenticação, ciclo de vida da sessão, callback, armazenamento de tokens e experiência de identidade no aplicativo mobile.
- `mobile-auth-connectivity`: configuração e garantias de conectividade segura entre o aplicativo, o ambiente local e a API.
- `mobile-identity-data-isolation`: preservação, migração e isolamento dos dados locais durante a introdução de identidade, sem implementar sincronização.

### Modified Capabilities
- Nenhuma; não existem capacidades principais publicadas para modificar.

## Impact

Afeta a composição e o fluxo de inicialização em `src/mobile/lib`, o manifesto e configurações Android, dependências Flutter e testes unitários/integração. Depende dos metadados OIDC e clientes autorizados na API, de URLs/certificados de ambiente e de decisões de produto para recuperação de senha e convites. Não altera a API, não registra cliente, não cria usuários, não acessa VPS e não implementa sincronização nesta mudança.
