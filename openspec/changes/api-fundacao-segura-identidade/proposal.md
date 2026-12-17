# Proposal

## Why

A API ainda não existe em `src/api`, enquanto o aplicativo Flutter já depende de uso local offline-first. A Fase 01 precisa estabelecer uma fundação multiusuário segura, autenticada e testável antes de qualquer sincronização ou uso de dados pessoais reais, preservando o funcionamento offline existente e evitando que decisões de segurança sejam empurradas para fases posteriores.

## What Changes

- Criar a capacidade de fundação operacional da API: monólito modular em .NET 10 Web API, EF Core, PostgreSQL, Docker Compose local, OpenAPI e DTOs separados das entidades de persistência.
- Criar a capacidade de identidade e sessões: convites administrativos, confirmação de e-mail, recuperação de senha, JWT curto, refresh tokens protegidos/rotativos/revogáveis, detecção de reuso, sessões por dispositivo e preparação explícita para MFA futuro.
- Criar a capacidade de autorização e isolamento por proprietário para operações de Garagem, com negação por padrão, validação de propriedade no servidor e testes negativos entre contas.
- Criar a capacidade de proteção operacional: validação sem mutação, rate limiting verificável, auditoria sanitizada, secrets fora do código, menor privilégio e configuração compatível com HTTPS/banco não exposto em ambientes publicados.
- Registrar avaliações de RLS, proteção local, criptografia local, biometria e UUID v7, sem transformar avaliações ou preparação em funcionalidades não aprovadas.
- Manter a Garagem local offline e a persistência Drift/SQLite fora do escopo de implementação desta mudança; sincronização efetiva, associação de dados locais, backup integral e MFA/biometria funcional ficam para fases posteriores.

## Capabilities

### New Capabilities

- `api-foundation`: execução local, arquitetura modular, persistência remota, contrato OpenAPI e operações fundamentais da Garagem.
- `identity-sessions`: convite, identidade, confirmação, recuperação, tokens, sessões, revogação e preparação para MFA.
- `owner-isolation`: autorização por proprietário, isolamento de contas e operações remotas de veículos.
- `security-controls`: validação, limites de requisições, auditoria, gestão de configuração e avaliações de proteção.

### Modified Capabilities

- Nenhuma; não há especificações existentes em `openspec/specs/`.

## Impact

- **Código planejado:** novo backend em `src/api` e seus testes unitários/de integração; nenhum código existente do Flutter será alterado.
- **Contratos:** novo contrato OpenAPI versionado para autenticação e Garagem, com DTOs públicos independentes das entidades EF. Rotas e detalhes ainda abertos serão definidos no design e nas especificações, sem contrariar as decisões D-01 a D-11.
- **Infraestrutura local:** Docker Compose para API, PostgreSQL e Mailpit; não inclui deploy, alteração de VPS ou exposição pública do banco.
- **Dependências:** .NET 10 Web API, EF Core/PostgreSQL, ASP.NET Core Identity e componentes de emissão/validação de tokens a serem escolhidos no design após pesquisa oficial.
- **Decisões consolidadas:** access token de 10 minutos; refresh token rotativo com validade deslizante de 30 dias e limite absoluto de 90 dias; confirmação em 24 horas; recuperação em 30 minutos; senha mínima de 15 caracteres, até pelo menos 64, sem composição artificial e com blocklist local; reautenticação para ações sensíveis; rate limiting configurável por IP/identidade; auditoria por 90 dias com expurgo; bootstrap operacional concorrente-seguro; RLS apenas avaliado nesta fase; UUID v7 via `Guid.CreateVersion7()` na API, sem uso como cursor; ASP.NET Core Identity + OpenIddict com Authorization Code + PKCE S256.
- **Riscos:** compatibilidade final entre .NET 10, Identity, OpenIddict e o cliente nativo; armazenamento de chaves; corrida na rotação de refresh tokens; preservação de pendências offline durante expiração remota. Esses riscos serão verificados por testes e documentação oficial, sem servidor de identidade separado.
- **Rastreabilidade:** FUND-01 a FUND-05, GAR-01, AUTH-01 a AUTH-06, ISOL-01 e ISOL-02, SECU-01 a SECU-04 e PRIV-02; decisões D-01 a D-11 preservadas.
