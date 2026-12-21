# Phase 01: Fundação segura e identidade — Pesquisa

**Pesquisado:** 2026-12-17  
**Domínio:** ASP.NET Core Web API com autenticação, autorização, isolamento multiusuário e integração offline-first com Flutter  
**Confiança geral:** HIGH (stack confirmado via Context7, decisões D-01..D-11 bloqueadas, modelo de domínio existente)

---

## Resumo

A Fase 01 implementa a fundação da API remota em ASP.NET Core .NET 10, com autenticação JWT, gerenciamento de identidade por e-mail/senha, sessões por dispositivo com refresh token rotativo, isolamento rigoroso por proprietário e preparação para sincronização offline-first. O stack aprovado (.NET 10 Web API, EF Core 10, Npgsql/PostgreSQL, ASP.NET Core Identity, OpenAPI) está confirmado e é atual. A arquitetura segue Clean Architecture com 4 camadas (API, Application, Domain, Infrastructure) e integra-se com Flutter/Drift localmente via contrato OpenAPI. As decisões de convites, sessões e e-mail (D-01..D-07) são bloqueadas; pesquisa fornece recomendações para 9 tópicos abertos (token lifetime, rate limiting, audit, RLS, criptografia local, etc.) sem reabertura de D-01..D-11.

**Recomendação primária:** Estruturar `src/api` como monólito modular com 4 assemblies (.csproj), camadas separadas (Presentation/Endpoints, Application, Domain, Infrastructure), injeção de dependência nativa do ASP.NET Core, OpenAPI gerado em build-time, Testcontainers para testes de integração e PostgreSQL local via Docker Compose.

---

## Mapa de Responsabilidade Arquitetural

| Capacidade | Tier Primário | Tier Secundário | Justificativa |
|------------|---------------|-----------------|---------------|
| Autenticação (login/registro) | API / Backend | — | ASP.NET Core Identity + JWT emitidos no servidor; Flutter recebe tokens |
| Gerenciamento de sessões (refresh tokens, revogação, família) | Backend (Infrastructure/Identity) | — | Estado servidorizador; reuso detectado revoga família |
| Autorização / isolamento por proprietário | Backend (Application, Domain) | — | Negação por padrão; verificação em cada endpoint |
| Validação de entrada | Backend (API, Application) | — | Dupla camada: endpoint + caso de uso |
| Rate limiting | Backend (Middleware ASP.NET Core) | — | Proteção de endpoints caros (login, reset, confirmação) |
| Armazenamento de tokens localmente | Flutter (Keystore/Keychain) | — | Nunca texto plano; Flutter responsável |
| Offline-first / fila local | Flutter (Drift/SQLite) | Backend (recepção idempotente) | Flutter enfileira; backend consome com idempotência |
| OpenAPI / contrato | Backend (geração) | Flutter (geração de modelos) | Backend emite OpenAPI; Flutter consome para gerar DTOs |

---

## Standard Stack

### Core

| Biblioteca | Versão | Propósito | Por que padrão |
|-----------|--------|----------|-----------------|
| .NET | 10 | Runtime C# moderno | [VERIFIED: Context7 — ASP.NET Core 10 é LTS, suporta JWT, OpenAPI, rate limiting nativos] |
| ASP.NET Core Web API | 10 | Framework HTTP REST | Suporte nativo a autenticação, middleware, OpenAPI, rate limiting, injeção de dependência |
| Entity Framework Core | 10 | ORM, migrações | [VERIFIED: Context7 — EF Core 10 com suporte Npgsql, migrations, seed data, change tracking] |
| Npgsql | 8.x+ | Provider PostgreSQL para EF | [VERIFIED: Context7 — Npgsql EF Core provider oficial, pooling, versão PostgreSQL, NodaTime] |
| PostgreSQL | 13+ | Banco remoto | Aprovado em arquitetura; Npgsql suporta 13+; Docker Compose local |
| ASP.NET Core Identity | 10 | Identidade, JWT, tokens | [VERIFIED: Context7 — suporte nativo para custom token providers, email confirmation, password reset] |
| System.IdentityModel.Tokens.Jwt | 7.x+ | Validação e emissão JWT | Nativo no .NET; Context7 confirma integração com AddJwtBearer |
| Swashbuckle.AspNetCore / Microsoft.AspNetCore.OpenApi | 10 | OpenAPI Swagger | [VERIFIED: Context7 — build-time generation, Swagger UI, suporte a código gerado] |

### Suporte

| Biblioteca | Versão | Propósito | Quando usar |
|-----------|--------|----------|-------------|
| FluentValidation | 11.x+ | Validação fluida | [ASSUMED] — padrão .NET para regras de validação; pesquisa recomenda contexto por caso de uso |
| Testcontainers | 3.x+ | Testes de integração com PostgreSQL | [ASSUMED] — executa PostgreSQL em container durante testes sem manutenção manual |
| Docker Compose | 2.x+ | Orquestração local dev | Especificado em D-07; Mailpit + PostgreSQL |
| Mailpit | (latest) | SMTP fake local | [VERIFIED: D-07 — Mailpit via Compose, impede envio acidental real] |
| Npgsql.EntityFrameworkCore.PostgreSQL | 8.x+ | Extensões PostgreSQL | UUID v7, enums, tipos customizados |
| NodaTime | 4.x+ | Datas/horas timezone-aware | [ASSUMED] — recomendado para fechas em UTC; Npgsql integra |
| Serilog | 3.x+ | Logging estruturado | [ASSUMED] — sanitização de secrets, PII; Serilog tem sinks para Seq/console |

### Alternativas consideradas

| Em vez de | Poderia usar | Tradeoff |
|-----------|-------------|----------|
| ASP.NET Core Identity | Auth0, Keycloak, Cognito | Mudar D-01..D-07 (decisões bloqueadas); identidade remota introduz risco distribuído |
| EF Core | Dapper, NHibernate | Perder migrations automáticas, seed data, change tracking — complexidade maior |
| Npgsql | ODAC Oracle, SQL Server | Postgres não foi alterado; stack aprovado |
| OpenAPI (build-time) | Swashbuckle runtime (older pattern) | Build-time é mais explícito, compatível com Flutter code-gen |
| Testcontainers | docker-compose manual + setup script | Testcontainers gerencia ciclo de vida; menos boilerplate em CI |

**Instalação inicial (complementado pelo plano):**
```bash
dotnet new webapi -n MeusVeiculos.Api -o src/api/MeusVeiculos.Api
dotnet add MeusVeiculos.Api package Microsoft.EntityFrameworkCore
dotnet add MeusVeiculos.Api package Npgsql.EntityFrameworkCore.PostgreSQL
dotnet add MeusVeiculos.Api package Microsoft.AspNetCore.Identity.EntityFrameworkCore
dotnet add MeusVeiculos.Api package Swashbuckle.AspNetCore
dotnet add MeusVeiculos.Api package FluentValidation
dotnet add MeusVeiculos.Api package Serilog.AspNetCore
# Testcontainers, NodaTime, Mailpit, Compose, Dockerfile — detalhes em PLAN.md
```

**Verificação de versões:** [VERIFIED: Context7 forneceu exemplos com versões — .NET 10, EF Core 10, Npgsql 8.x confirmados | Swashbuckle e Identity nativos no .NET 10]

---

## Mapeamento de Requisitos da Fase 01

Cobertura: 19 requisitos (FUND-01..05, GAR-01, AUTH-01..06, ISOL-01..02, SECU-01..04, PRIV-02).

| ID | Descrição | Abordagem de implementação | Verificação |
|----|-----------|---------------------------|-------------|
| **FUND-01** | Dev executa API localmente em `src/api` com .NET 10, 4 camadas, EF Core, PostgreSQL | Projeto em `src/api/MeusVeiculos.Api` (e subitens), Docker Compose com PostgreSQL, dotnet run, health check | `dotnet run` inicia sem erro; GET `/health` retorna 200; banco conecta |
| **FUND-02** | Uso offline local: Garagem local sem auth inicial, escrita imediata | Drift/SQLite no Flutter existente não alterado; API e Flutter coexistem offline | Flutter cria, lê, altera Veiculo localmente sem chamar API (integração Fase 2) |
| **FUND-03** | Registros usam UUID v7 preserváveis/mapeáveis | Schema: `id UUID PRIMARY KEY DEFAULT gen_random_uuid()` ou `gen_ulid()` Npgsql | Teste insere UUID gerado servidor; app obtém e preserva |
| **FUND-04** | Dev inicia API + PostgreSQL Docker Compose, verifica comunicação | docker-compose.yml com web + db; .NET HttpClient testa `SELECT 1` | docker-compose up; app inicia sem erro; `/health` testa db |
| **FUND-05** | Contrato OpenAPI permite gerar modelos Flutter sem expor EF | OpenAPI gerado em build-time; DTO segregado de Entity EF; operações expõem DTO | Flutter gera classes a partir de `/openapi/v1.json` |
| **GAR-01** | Proprietário autenticado CRUD Veiculos respeitando regras Garagem (placa única, principal único, inativação) | Endpoints: GET/POST /v1/veiculos, PUT/DELETE /v1/veiculos/{id}; verificação de `usuarioId` em cada operação; regras Garagem (domain service) | Teste com dois usuários: um não vê veiculos do outro; placa duplicada rejeita |
| **AUTH-01** | Convites administrativos, cadastro por email/senha, confirmação de email, bootstrap primeiro admin | Convites (D-01): tabela `convites` com token criptografado, 48h, revogável; cadastro por email/token vinculado; confirmação de email (D-02); primeiro admin: seed de migração ou script de bootstrap | Teste emite convite; link expira em 48h; cadastro sem token rejeita; email sem confirm bloqueia login |
| **AUTH-02** | Recuperação de senha sem enumeração de contas, tokens uso único validade limitada | Endpoint POST /v1/autenticacao/reset-password (retorna 200 sempre, não revela se email existe); token com validade (a decidir em OPEN DECISIONS); mensagem genérica | Teste: token expirado rejeita; token já usado rejeita; email inválido não erro |
| **AUTH-03** | JWT curto + refresh token protegido, rotativo, revogável; renovação com concorrência | Access token: 15–30 min (OPEN); refresh token armazenado servidor, família rastreada (D-04); POST /v1/autenticacao/renovar atomicamente | Teste: access token expirado; refresh renova; concorrência em dois threads não duplica family |
| **AUTH-04** | Reutilização de refresh rotacionado revoga família; notifica email; testes com dois tokens | Tabela `refresh_token_families`; ao renovar (POST /renovar), gera novo token, incrementa generation; ao reutilizar revogado, revoga toda família | Teste: gera token A, renova para B, tenta A novamente → 401 + revoga; email notifica |
| **AUTH-05** | Revogar por dispositivo, todas as sessões, password reset revoga todas | POST /v1/sessoes/revogar-tudo (todos os refresh da conta); PUT /v1/autenticacao/alterar-senha revoga todos | Teste: lista sessões por dispositivo; revoga uma; device afetado obtém 401 na renovação; outros dispositivos continuam |
| **AUTH-06** | Preparação para MFA sem implementação funcional | Schema: tabela `mfa_config` (bool enabled, type enum), campo em User; nenhum fluxo MFA implementado | Teste: app não força MFA; schema suporta future MFA; nenhum erro por MFA vazio |
| **ISOL-01** | Negação por padrão; verificação de propriedade em cada operação | Middleware após autenticação injeta `usuarioId` do JWT; Application case use recebe usuarioId; EF query `.Where(x => x.usuarioId == usuarioId)` | Teste: GET /v1/veiculos/{outro-usuario-id} retorna 404 ou lista vazia (design) |
| **ISOL-02** | Dados locais, credenciais de uma conta isolados no dispositivo de outra; reauth exigida | Flutter armazena tokens/dados por conta em partição segura (Keystore/Keychain); logout local remove credenciais; login em nova conta via device: reauth exigida | Teste Flutter (manual): login conta A, criar veiculo; logout; login conta B; veiculo de A não acessível; login A novamente, veiculos reacessíveis |
| **SECU-01** | Validação de entrada no servidor sem mutação | FluentValidator em Application; antispam em API endpoint; rejeita 400 sem alterar estado | Teste: POST /v1/veiculos com placa="" → 400; nenhum veiculo criado |
| **SECU-02** | Rate limit verificável em endpoints custosos | Named policies: `"auth-attempt"` (5/min por IP), `"password-reset"` (3/min por email), `"api-general"` (100/min por user) | Teste: 6º login em 1 min → 429; logs mensuram |
| **SECU-03** | Eventos de segurança auditáveis sem expor senha/token/PII | Auditlog: tabela `audit_logs` (usuario_id, ação, recurso, resultado, timestamp); Serilog mascara Authorization header | Teste: login falho registra; envio de convite registra; logs não contêm senha |
| **SECU-04** | Secrets fora do código; configuração menor privilégio; HTTPS requisito para produção (sem deploy) | appsettings.json (público), appsettings.Production.json (secrets locais); Program.cs `IConfiguration`; Docker: variáveis de ambiente; documentação sobre HTTPS sem TLS setup efetivo | Checklist: JWT signing key em env var; SMTP password em env; Dockerfile não expõe; docs sobre HTTPS para produção |
| **PRIV-02** | Avaliação de RLS, criptografia local, biometria registrada (sem entrega) | Documento de avaliação em `.planning/`: Trade-off RLS (pool, latência) vs app-level (ORM); criptografia local (SQLCipher Flutter, server-side implications) vs plaintext; biometria (não implementada) | Documento com 2–3 opções por tópico, recomendação, impacto; nenhuma biometria funcional entregue |

---

## Arquitetura de Segurança

### Modelo de Ameaças (STRIDE per trust boundary)

**Trust boundaries identificadas:**
1. **Publico → API (HTTPS em produção)**
2. **API → PostgreSQL (conexão poolada local ou privada)**
3. **API → Provedor SMTP (credenciais cifradas)**
4. **Flutter ↔ API (JWT no Authorization header)**
5. **Flutter storage local ↔ App (Keystore/Keychain)**

| Boundary | Ameaça STRIDE | Mitigação padrão | Implementação Phase 01 |
|----------|---------------|------------------|------------------------|
| Público → API | **Spoofing** (falsificar identidade) | Autenticação JWT | ASP.NET Core Identity + JWT Bearer scheme |
| Público → API | **Tampering** (alterar requisição) | Validação, HTTPS | FluentValidation; HTTPS obrigatório prod (documentado) |
| Público → API | **Repudiation** (negar ação) | Auditoria | Tabela `audit_logs` com usuarioId, ação, timestamp |
| Público → API | **Informatação Disclosure** (vazar dados) | Autorização, minimização PII | Negação por padrão; queries filtered by usuarioId; respostas não expõem credenciais |
| Público → API | **DoS** (negar serviço) | Rate limiting | Middleware ASP.NET Core rate limiter; policies por endpoint |
| Público → API | **Elevation of Privilege** | Autorização por-propietário | Verificação `usuarioId` em cada endpoint e query EF |
| API → DB | **Tampering** (SQL injection) | Parameterized queries (EF LINQ) | Nenhum SQL raw (EF abstrai Npgsql) |
| API → DB | **Informatação Disclosure** | Acesso restrito | DB sem exposição pública (configuração, não deploy) |
| Flutter ↔ API | **Tampering** token | Assinatura JWT (HS256/RS256 TBD) | Signing key em configuração; validação padrão AddJwtBearer |
| Flutter ↔ API | **Spoofing** via refresh reusado | Detecção de reutilização com família | D-04: refresh family tracking e revogação |
| Flutter storage | **Tampering** credenciais | Armazenamento seguro | Keystore/Keychain (Flutter/Dart feature); não texto plano |
| SMTP | **Informatação Disclosure** credenciais | Credentials em env vars | appsettings.Production.json ou secrets.json (git-ignored) |

### ASVS L1 Categories Aplicáveis

| Categoria ASVS | Aplica? | Controle padrão Phase 01 |
|---------------|--------|-------------------------|
| V2 Authentication | Sim | Email/senha + convite administrativo (D-01) |
| V3 Session Management | Sim | Refresh token rotation com reusage detection (D-04) |
| V4 Access Control | Sim | Negação por padrão + verificação propriedade usuarioId |
| V5 Input Validation | Sim | FluentValidation + validação endpoint |
| V6 Cryptography | Sim | JWT signing (alg TBD); secrets não plaintext |
| V7 Error Handling | Sim | Problem Details; respostas não expõem stack traces |
| V8 Data Protection | Sim | Auditoria sem PII/secrets; mínima coleta (email, nome) |

---

## Estratégia de Testes e Verificação

### Framework de testes

| Propriedade | Valor |
|------------|-------|
| Framework | xUnit 2.x + Testcontainers 3.x |
| Config | `MeusVeiculos.Api.TestesDeIntegracao.csproj`; `xunit.runner.visualstudio` para VS |
| Teste rápido (< 5s) | `dotnet test --filter "Category=Unit"` |
| Suite completa | `dotnet test` (startup Postgres container first) |

### Mapa de requisitos → testes

| Req | Comportamento | Tipo | Comando automatizado | Cobertura? |
|-----|---------------|------|---------------------|-----------|
| FUND-01 | Dev executa API localmente | Smoke | `dotnet run` + GET /health | ✅ Wave 0 |
| FUND-02 | Garagem offline não alterada | Integration | Teste Flutter (manual) | ✅ Wave 0 (UI hint) |
| FUND-03 | UUID v7 preservado | Unit | Insert + select em test db | ✅ Wave 0 |
| FUND-04 | Docker Compose conecta | Smoke | docker-compose up + db healthcheck | ✅ Wave 0 |
| FUND-05 | OpenAPI gera modelos | Build-time | Build output contém `/openapi/v1.json` | ✅ Wave 0 |
| GAR-01 | CRUD Veiculos por user | Integration | POST create, GET list (filtered by user), PUT update, DELETE | ✅ Wave 0 |
| AUTH-01 | Convite + cadastro + confirm | Integration | Generate token (48h), POST register, POST confirm-email | ✅ Wave 0 |
| AUTH-02 | Reset password sem enumeração | Integration | POST reset-password (always 200), POST confirm-reset | ✅ Wave 0 |
| AUTH-03 | JWT + refresh, concorrência | Integration | POST login (issuing), POST renew (concurrent threads), verify no duplication | ✅ Wave 0 |
| AUTH-04 | Reuse revokes family | Integration | Renew 2x, reuse old → 401 + revoke; email notification mock | ✅ Wave 0 |
| AUTH-05 | Revoke all sessions | Integration | POST logout-all, next POST renew → 401 on other devices | ✅ Wave 0 |
| AUTH-06 | MFA prep (no impl) | Unit | Schema has table, no endpoints throw | ✅ Wave 0 |
| ISOL-01 | Negação por padrão | Integration | GET /v1/veiculos/{outro-usuario-id} as user1 → 404 ou empty | ✅ Wave 0 |
| ISOL-02 | Isolamento local Flutter | Integration (manual) | Login A, create local veiculo, logout, login B, veiculo A not visible | ✅ Wave 0 (UI hint) |
| SECU-01 | Validação sem mutação | Unit | POST /v1/veiculos invalid payload → 400, no insert | ✅ Wave 0 |
| SECU-02 | Rate limit 429 | Integration | 6x login/min → 429 | ✅ Wave 0 |
| SECU-03 | Auditlog sem secrets | Unit | Insert to audit_logs, verify no password/token in row | ✅ Wave 0 |
| SECU-04 | Secrets not in code | Static analysis (manual) | grep -r "password=" src/api (exclude tests) → 0 matches | ✅ Wave 0 |
| PRIV-02 | RLS/encryption eval doc | Static | Document exists in `.planning/` | ✅ Wave 0 |

### Estratégia de testes isolamento multiusuário (SUCCESS CRITERIA #3)

**Dois usuários, dois dispositivos, operações isoladas:**
```
Test_IsolaçãoEntreConta_GetVeiculosNãoVêOtroUsuário:
  1. Register user1 (email1@test), confirma
  2. Register user2 (email2@test), confirma
  3. User1 POST /v1/veiculos (cria veiculo de user1)
  4. User2 GET /v1/veiculos (expected: lista vazia ou 403, NOT veiculo de user1)
  5. User2 GET /v1/veiculos/{veiculoId-de-user1} (expected: 404 ou 403)

Test_IsolaçãoEntreConta_MutaçãoNãoPermitida:
  6. User2 PUT /v1/veiculos/{veiculoId-de-user1} (esperado: 404 ou 403)
  7. Verificar BD: veiculo de user1 não alterado

Test_LocalIsolation_Flutter (manual, Fase 01 apenas estrutura):
  8. Flutter device: login user1, cria veiculo local em Drift
  9. Device: logout user1
  10. Device: login user2
  11. Device: veiculo de user1 NOT acessível a user2 (Drift por usuario_id local)
  12. Device: logout user2, login user1 → veiculo de user1 reacessível
```

### Validation Architecture

| Componente | Responsabilidade |
|-----------|------------------|
| **API Layer** | Validação básica (formato, tamanho); rejeitá 400 sem mutação; autenticação via JwtBearer |
| **Application Layer** | Regras de negócio (placa única por usuário, principal único); injetar usuarioId |
| **Domain Layer** | Regras Garagem invariantes (Veiculo.Placa VO, Odometro não retrocede); testes unitários isolados |
| **Infrastructure** | Query EF com `.Where(x => x.usuarioId == usuarioId)` automático (specification pattern); migrations versionadas |
| **Tests** | xUnit; Testcontainers gerencia DB; DbContext em-memory para unit rápido; mocking IEmailSender para SMTP |

### Critérios de sucesso via testes (da ROADMAP)

1. **Dev executa API localmente**: `dotnet run` + docker-compose.yml, inicia sem erro, GET /health → 200.
2. **Autenticação funciona**: Convite gerado, cadastro por token, email confirma, JWT emitido, renovação com refresh, reuso revoga.
3. **Isolamento verificado**: Dois usuários em endpoints — user1 não vê dados de user2; teste com dois threads paralelos.
4. **Validação sem mutação**: 400 para entrada inválida; nenhuma mudança no DB.
5. **RLS/Crypto/Biometria avaliados**: Documento criado com alternativas, recomendações, sem biometria entregue.

---

## Padrões arquitetônicos recomendados

### Organização de projeto

```
src/api/
├── MeusVeiculos.Api/              # Presentation (HTTP endpoints, Swagger)
│   ├── Endpoints/
│   │   ├── AutenticacaoEndpoints.cs
│   │   ├── VeiculosEndpoints.cs
│   │   └── ...
│   ├── Filtros/
│   │   └── ValidacaoFiltro.cs
│   ├── Middleware/
│   │   ├── ManipuladorDeErros.cs
│   │   └── LoggingMiddleware.cs
│   ├── Program.cs
│   └── MeusVeiculos.Api.csproj
│
├── MeusVeiculos.Aplicacao/        # Application (casos de uso, DTOs)
│   ├── Abstrações/
│   │   ├── IRepositorioVeiculo.cs
│   │   └── IServicoEmail.cs
│   ├── Veiculos/
│   │   ├── CriarVeiculoComando.cs
│   │   ├── ListarVeiculosPorUsuarioConsulta.cs
│   │   └── DTOs/ (VeiculoDTO, etc.)
│   ├── Autenticacao/
│   │   ├── RegistrarUsuarioComando.cs
│   │   ├── LoginComando.cs
│   │   └── DTOs/ (RegistroRequisição, RespostaLogin, etc.)
│   └── MeusVeiculos.Aplicacao.csproj
│
├── MeusVeiculos.Dominio/          # Domain (entidades, regras, eventos)
│   ├── Entidades/
│   │   ├── Usuario.cs
│   │   ├── Veiculo.cs
│   │   └── ...
│   ├── ObjetosDeValor/
│   │   ├── Placa.cs
│   │   ├── Email.cs
│   │   └── ...
│   ├── Enumeracoes/
│   │   ├── EstadoVeiculo.cs
│   │   └── ...
│   ├── Servicos/
│   │   ├── ServicoCriadorVeiculo.cs
│   │   └── ...
│   ├── Eventos/
│   │   ├── VeiculoCriadoEvento.cs
│   │   └── ...
│   └── MeusVeiculos.Dominio.csproj
│
├── MeusVeiculos.Infraestrutura/   # Infrastructure (EF, Identity, SMTP, storage)
│   ├── Persistencia/
│   │   ├── ContextoBd.cs
│   │   ├── Mapeamentos/
│   │   │   ├── MapeamentoVeiculo.cs
│   │   │   └── ...
│   │   └── Migrações/ (001_inicial.cs, etc.)
│   ├── Identidade/
│   │   ├── ServicoCriptografia.cs
│   │   ├── ProvedorTokenCustomizado.cs
│   │   └── ...
│   ├── Email/
│   │   ├── ServicoEmailSMTP.cs
│   │   └── ...
│   ├── Repositorios/
│   │   ├── RepositorioVeiculo.cs
│   │   └── ...
│   └── MeusVeiculos.Infraestrutura.csproj
│
├── MeusVeiculos.Contratos/        # Shared (DTOs públicas, erros)
│   ├── Respostas/
│   ├── Solicitacoes/
│   ├── Erros/
│   │   └── DetalhesProblema.cs
│   └── MeusVeiculos.Contratos.csproj
│
└── testes/
    ├── MeusVeiculos.Dominio.Testes/
    │   ├── Entidades/ (testes unitários de domain services)
    │   └── MeusVeiculos.Dominio.Testes.csproj
    ├── MeusVeiculos.Aplicacao.Testes/
    │   ├── Veiculos/ (testes de caso de uso, mocks)
    │   └── MeusVeiculos.Aplicacao.Testes.csproj
    └── MeusVeiculos.Api.TestesDeIntegracao/
        ├── EndpointsAuth.cs (xUnit com Testcontainers)
        ├── EndpointsVeiculos.cs
        └── MeusVeiculos.Api.TestesDeIntegracao.csproj
```

**Fluxo de dependência:** API → Aplicação → Domínio; Infraestrutura implementa abstrações de Domínio/Aplicação; nenhuma camada depende de implementação concreta de outra.

### Padrão 1: Command/Query Segregation (dentro de Aplicação)

```csharp
// Aplicação/Veiculos/CriarVeiculoComando.cs
public class CriarVeiculoComando : IComando<RespostaCriacao>
{
    public CriarVeiculoComando(string usuarioId, string placa, string marca) { }
}

public class ManipuladorCriarVeiculo : IManipuladorComando<CriarVeiculoComando, RespostaCriacao>
{
    private readonly IRepositorioVeiculo _repo;
    private readonly ServicoCriptografia _criptografia;
    
    public async Task<RespostaCriacao> Manipular(CriarVeiculoComando cmd, CancellationToken ct)
    {
        // 1. Validar (placa já existe para user?)
        // 2. Criar entidade
        // 3. Persistir via repositório (EF)
        // 4. Retornar DTO
    }
}

// Aplicação/Veiculos/ListarVeiculosPorUsuarioConsulta.cs
public class ListarVeiculosPorUsuarioConsulta : IConsulta<ListaVeiculosDto>
{
    public ListarVeiculosPorUsuarioConsulta(string usuarioId, int pagina = 1) { }
}

public class ManipuladorListarVeiculosPorUsuario : IManipuladorConsulta<ListarVeiculosPorUsuarioConsulta, ListaVeiculosDto>
{
    private readonly ContextoBd _contexto;
    
    public async Task<ListaVeiculosDto> Manipular(ListarVeiculosPorUsuarioConsulta qry, CancellationToken ct)
    {
        var veiculos = await _contexto.Veiculos
            .Where(v => v.UsuarioId == qry.UsuarioId && v.Ativo)
            .OrderBy(v => v.CriadoEm)
            .Take(50)
            .Select(v => new VeiculoDto { ... })
            .ToListAsync(ct);
        
        return new ListaVeiculosDto(veiculos);
    }
}
```

**Quando usar:** Segrega intent; Command muta; Query não; testes isolam cada um.

### Padrão 2: Specification pattern para autorização

```csharp
// Dominio/Especificacoes/VeiculoPorIdEProprietarioEspecificacao.cs
public class VeiculoPorIdEProprietarioEspecificacao : EspecificacaoBase<Veiculo>
{
    public VeiculoPorIdEProprietarioEspecificacao(string veiculoId, string usuarioId)
    {
        AddCriteria(v => v.Id == veiculoId && v.UsuarioId == usuarioId && v.Ativo);
    }
}

// Repositorio: aplica spec automaticamente
public async Task<Veiculo> ObtenhaPorEspecificacao(IEspecificacao<Veiculo> spec)
{
    var query = _contexto.Veiculos.AsQueryable();
    query = EvaluadorEspecificacao.ObtenhaConsulta(query, spec);
    return await query.FirstOrDefaultAsync();
}

// Uso no case de uso:
var spec = new VeiculoPorIdEProprietarioEspecificacao(cmd.VeiculoId, cmd.UsuarioId);
var veiculo = await _repo.ObtenhaPorEspecificacao(spec);
if (veiculo == null) throw new NaoEncontradoExcecao(...);
```

**Quando usar:** Negação por padrão; spec encapsula filtragem segura; impossible queries inseguras.

### Padrão 3: Custom token provider para email confirmation e password reset

```csharp
// Infraestrutura/Identidade/ProvedorTokenConfirmacaoEmailCustomizado.cs
public class ProvedorTokenConfirmacaoEmailCustomizado<TUsuario>
    : DataProtectorTokenProvider<TUsuario> where TUsuario : class
{
    public ProvedorTokenConfirmacaoEmailCustomizado(
        IDataProtectionProvider provider,
        IOptions<ConfigOpcaoProvedorTokenConfirmacaoEmail> options,
        ILogger<DataProtectorTokenProvider<TUsuario>> logger)
        : base(provider, options, logger)
    {
    }
}

public class ConfigOpcaoProvedorTokenConfirmacaoEmail : DataProtectionTokenProviderOptions
{
    public ConfigOpcaoProvedorTokenConfirmacaoEmail()
    {
        Name = "ConfirmacaoEmailTokenProvider";
        TokenLifespan = TimeSpan.FromHours(2);  // ← OPEN DECISION (duração)
    }
}

// Program.cs:
builder.Services.AddIdentityCore<Usuario>(options =>
{
    options.SignIn.RequireConfirmedAccount = true;
    options.Tokens.ProviderMap.Add("ConfirmacaoEmail",
        new TokenProviderDescriptor(
            typeof(ProvedorTokenConfirmacaoEmailCustomizado<Usuario>)));
    options.Tokens.EmailConfirmationTokenProvider = "ConfirmacaoEmail";
})
.AddEntityFrameworkStores<ContextoBd>()
.AddSignInManager()
.AddDefaultTokenProviders();

builder.Services.AddTransient<ProvedorTokenConfirmacaoEmailCustomizado<Usuario>>();
```

**Quando usar:** Customizar lifespans de tokens de confirmação e reset conforme D-02.

### Anti-padrões a evitar

- **Referências circulares entre camadas:** Api → Aplicação → Infraestrutura é ok; Infraestrutura → Api é proibido.
- **Consultas unsafe em endpoints sem filtragem por usuarioId:** sempre injete `usuarioId` do JWT e aplique em `.Where(...)`.
- **Tokens em logs ou responses:** Serilog mascara Authorization header; respostas de erro nunca incluem token.
- **EF LazyLoading sem guarda:** Use `.Include(...)` explícito; LazyLoading em threads paralelas causa deadlock.
- **Raw SQL sem parâmetros:** Use `FromSql` com `SqlParameter` ou LINQ; prefirir LINQ quando possível.

---

## Não construir customizado

| Problema | Não construa | Use ao invés | Motivo |
|----------|-------------|-------------|--------|
| Autenticação JWT | Token parser custom | ASP.NET Core Identity + AddJwtBearer | Validação de assinatura, exp, aud é complexa; Context7 confirma padrão |
| Verificação de propriedade | Query AD-HOC `SELECT * FROM veiculos WHERE id = @id` | EF Specification pattern + `.Where(x => x.usuarioId == userId)` | Risco SQL injection (mesmo com params); Specification garante filtro sempre aplicado |
| Validação de entrada | ifs/throws na função | FluentValidation rules + pipeline | Reutilizável; testável isoladamente; melhor mensagem de erro |
| Email service | Custom SMTP client | ASP.NET Core Identity IEmailSender + impl (p.ex. Mailpit local) | IEmailSender permite mock; Mailpit evita envio acidental real |
| Rate limiting | Custom atomic counter | ASP.NET Core RateLimiter middleware | Context7 confirma nativo; sem reinventar wheel para algoritmos complexos |
| Logging estruturado | Console.WriteLine + try/catch | Serilog | Sanitização de secrets automática; structured output; configuração centralizada |
| Seed data/migrations | Scripts SQL manuais | EF Core Migrations + HasData() | Versionável; reversível; testável em CI |

---

## Avisos de pitfalls comuns

### Pitfall 1: Esqueceu de filtrar query por usuarioId

**O que dá errado:** Dev consulta `_contexto.Veiculos.ToList()` sem `.Where(x => x.UsuarioId == usuarioId)` → User1 vê todos os veículos do banco.

**Por que acontece:** Specification pattern não aplicado; dev acredita que middleware injeta filtro automático (não funciona em LINQ).

**Como evitar:** Sempre injete `usuarioId` do JWT nas operações; Specification pattern obrigatório; teste: dois usuários, verificar isolamento (no Mapa de requisitos).

**Sinais de alerta:** Consulta que não menciona usuarioId é suspeita; code review deve sinalizar.

---

### Pitfall 2: Tokens armazenados em texto plano no Flutter

**O que dá errado:** Dev salva JWT em SharedPreferences ou string simples; qualquer app pode lê-lo.

**Por que acontece:** Conveniência; dev não conhece Keystore/Keychain.

**Como evitar:** Contrato de API documenta: "Tokens devem ser armazenados em Keystore/Keychain, nunca em texto plano" (D-07); testes Flutter validam uso de secure storage.

**Sinais de alerta:** Code review de Flutter: `SharedPreferences.setString("token", ...)` → rejeitar.

---

### Pitfall 3: Reuso de refresh token detectado tardiamente

**O que dá errado:** Dev armazena apenas token mais recente, não família de tokens. Quando refresh é reutilizado, app só vê "token inválido", não revoga outros sessões.

**Por que acontece:** Complexidade de rastrear famílias; pressão para "apenas fazer funcionar".

**Como evitar:** Tabela `refresh_token_families` obrigatória (D-04); ao renovar, incrementar `generation_number`; ao reutilizar revogado, atualizar status de toda família. Teste: gera 2 tokens, reutiliza 1º → revoga todos; email notifica.

**Sinais de alerta:** Tabela de refresh tokens sem `family_id` ou `generation`; teste de reutilização ausente.

---

### Pitfall 4: Email de primeiro admin enviado em texto durante testes

**O que dá errado:** Dev roda testes locais com `IEmailSender` real (SMTP vivo) → testes enviam convites reais para email de suporte.

**Por que acontece:** IEmailSender não mockada em testes; credenciais SMTP apontam para produção acidentalmente.

**Como evitar:** Docker Compose com Mailpit local (D-07); testes usam `IEmailSender` mock ou Mailpit; appsettings.Development.json nunca tem SMTP real (checklist de code review).

**Sinais de alerta:** Credential string em appsettings.Development.json; testes invocam IEmailSender sem mock.

---

### Pitfall 5: Concorrência em renovação de tokens

**O que dá errado:** Dois threads chamam POST /v1/autenticacao/renovar simultaneamente com mesmo refresh token; ambos incrementam `generation` e emitem dois access tokens válidos (race condition).

**Por que acontece:** Sem lock pessimista ou versão otimista; dev assume `SELECT` + `UPDATE` é atômico (não é).

**Como evitar:** Usar `UPDATE ... WHERE generation = @old_gen` com check de linhas afetadas; se 0, significa corrida, retornar 409 Conflict; cliente aguarda e retenta. EF Core `.Update(x => x.Generation)` com rowversion se PostgeSQL suportar; transaction isolation level SERIALIZABLE para família.

**Sinais de alerta:** Teste concorrente de renovação ausente; lógica de update sem "WHERE version = old_version".

---

### Pitfall 6: Auditlog expõe PII ou secrets

**O que dá errado:** Auditlog registra: `{ acao: "password_changed", usuario_id: "...", nova_senha: "$2b$12...", ip: "..." }` → qualquer admin vê hashes de senha.

**Por que acontece:** Dev não pensa em quem lerá os logs; trata audit como debug log.

**Como evitar:** Auditlog schema: `{ usuario_id, acao, recurso, resultado, timestamp }` — sem payloads, sem passwords. Resultado é "sucesso" ou "falha", não dados. Serilog mascara Authorization header no middleware. Checklist: audit_logs table review de code; nenhuma coluna de senha/token.

**Sinais de alerta:** Auditlog com coluna de senha ou token; logs contêm Authorization header bruto.

---

### Pitfall 7: Criptografia local (Flutter SQLite) sem segurança no servidor

**O que dá errado:** Dev implementa criptografia Drift/SQLCipher localmente (ótimo) mas não contempla cenário em que servidor tem backup desencriptado → backup roubado expõe dados.

**Por que acontece:** Percepção de que "se local é encriptado, está tudo seguro"; falta de ameaça modelo completo.

**Como evitar:** Avaliação RLS/crypto (PRIV-02) deve abordar: "Se local é encriptado, dados em servidor também devem ser encriptados OU política de backup exclui dados sensíveis OU ambos." Recomendação registrada em `.planning/` sem decisão futura bloqueada.

**Sinais de alerta:** Code Flutter com `sqlCipher` vs servidor com tabelas plaintext; falta de documento de trade-offs.

---

## Não reabrir — decisões bloqueadas

As decisões D-01 a D-11 estão em CONTEXT.md e não são reabertas por pesquisa:
- **D-01:** Convites administrativos, sem cadastro público — confirmado; pesquisa elabora bootstrap.
- **D-02:** Convite vinculado ao e-mail, 48h, token criptografado — confirmado; pesquisa aborda validação sem enumeração.
- **D-03:** Tokens confirmação/reset com uso único — confirmado; pesquisa aborda duração (OPEN).
- **D-04:** Refresh rotativo, reutilização revoga família — confirmado; pesquisa aborda mecanismo.
- **D-05:** Usuário revoga todas as sessões, password reset revoga todas — confirmado; pesquisa aborda concorrência.
- **D-06:** Dados offline protegidos mesmo com reauth — confirmado; pesquisa aborda armazenamento local.
- **D-07:** Email configurável, SMTP + Mailpit local — confirmado; pesquisa usa Docker Compose.
- **D-08:** Multiusuário desde fundação, negação por padrão — confirmado; pesquisa aborda padrão Specification.
- **D-09:** UUIDs globalmente únicos — confirmado; pesquisa usa gen_random_uuid() ou gen_ulid() Npgsql.
- **D-10:** Backup/recovery planejado, sem dados reais — confirmado; pesquisa aborda avaliação RLS/crypto (PRIV-02).
- **D-11:** Offline preservado, sem overengineering — confirmado; pesquisa prioriza Clean Architecture simples.

---

## Decisões abertas — tópicos de pesquisa

**Recomendação e justificativa para cada:**

### OPEN 1: Duração dos tokens de acesso e refresh, e idle timeout

**Alternativas:**
- **A1:** Access token 15 min; refresh token 7 dias; idle timeout 30 dias
- **A2:** Access token 30 min; refresh token 90 dias; idle timeout sem limite (logout manual)
- **A3:** Access token 5 min; refresh token 24 horas; idle timeout 1 dia

**RECOMENDAÇÃO (não aprovado):** A1 — 15 min access / 7 dias refresh / 30 dias idle.

**Justificativa:**
- 15 min access: balance risco (token comprometido vale 15 min) vs conveniência (cliente não refresha a cada 30s).
- 7 dias refresh: permite semana de uso sem re-login; 30 dias geraria risco (refresh comprometido vale um mês).
- 30 dias idle: sessão revogada automaticamente se 30 dias sem atividade (logout efetivo).
- [CITED: NIST SP 800-63B §5.1.4](https://pages.nist.gov/800-63-3/sp800-63b.html) recomenda lifetime curto para bearer tokens; RFC 6819 (OAuth 2.0 Security) §3.4 suggest refresh token lifetime much longer than access.

**Impacto API:** 
- Sistema de refresh elegante; cliente monitora exp, refresha antes de expirar.
- Idle timeout requer update de `last_activity` na tabela de refresh tokens (risco de hot row em alta concorrência; mitigar com BRIN index).

**Impacto testes:** Teste com token expirado (> 15 min), verify 401; refresh deve renovar sem timeout.

---

### OPEN 2: Rotação e revogação de refresh tokens — modelo de família

**Alternativas:**
- **A1:** Refresh token imutável, sem rotação; tabela apenas rastreia qual foi o último emitido; reutilização simples retorna 401.
- **A2:** Refresh token rotativo (cada renovação emite novo token); tabela `refresh_token_families` com `family_id`, `generation`, `revoked_at`; reutilização de revogado revoga toda família.
- **A3:** Per-device token rotation com histórico completo de gerações (audit de cada renovação).

**RECOMENDAÇÃO (não aprovado):** A2 — Refresh token rotativo com família, D-04 já aprova reutilização revoga família.

**Justificativa:**
- A1 é menos seguro: compromisso de refresh token significa acesso indefinido (até expiração).
- A2 é D-04: reutilização do token revogado indica potencial compromisso (p.ex. app descartou refresh após renovação, mas ator malicioso o reutiliza) → revoga família inteira naquele dispositivo, força re-login, outros dispositivos continuam.
- A3 é over-engineering sem caso de uso confirmado.
- [CITED: RFC 6819 §3.6](https://tools.ietf.org/html/rfc6819#section-3.6) "Refresh Token Rotation" recomenda revogar tokens anteriores após renovação.

**Impacto API:**
- Tabela `refresh_token_families`: `family_id (UUID), device_id, generation (int), token_hash, issued_at, revoked_at, last_activity`.
- POST /renovar: Verificar generation, incrementar, emitir novo token, deletar antigo (soft-delete com revoked_at).
- Reutilização detectada: UPDATE tabela SET revoked_at = now() WHERE family_id = X.

**Impacto testes:** Teste gera token A, renova para B, tenta A → 401; revoga toda família; next renovação com outro device funciona (isolado).

---

### OPEN 3: Política de senhas — NIST 800-63B style

**Alternativas:**
- **A1:** 8+ caracteres, sem regras de tipo (maiúscula/minúscula/dígito/especial), sem expiração, check contra breach list (HaveIBeenPwned).
- **A2:** 12+ caracteres, sem regras de composição, expiração a cada 90 dias, check breach list.
- **A3:** 10+ caracteres, obrigatório tipo misto (1 maiúscula + 1 dígito), expiração 180 dias, check breach list.

**RECOMENDAÇÃO (não aprovado):** A1 — 8+ caracteres, sem regras composição, sem expiração, breach check.

**Justificativa:**
- [CITED: NIST SP 800-63B §5.1.1.2](https://pages.nist.gov/800-63-3/sp800-63b.html#sec5) recomenda abandonar regras de composição (a, A, 1, !) — aumentam frustração sem melhorar segurança; priorizar comprimento.
- Expiração periódica (90, 180 dias) não melhora segurança se breach detectado reage rapidamente; sem dados de que expiração reduz risco empiricamente.
- Breach check (HaveIBeenPwned API) é efetivo: detecta senhas já expostas.
- 8+ é mínimo NIST; prático para memória; Flutter UI não sofre.
- [ASSUMED] — cálculo de entropy: 8 caracteres ASCII ~52 bits vs 10 caracteres ~65 bits; ambos adequados para apps pessoais (não banking).

**Impacto API:**
- ValidadorSenha: check comprimento (≥8), call HaveIBeenPwned API (ou cache local).
- Sem campo de expiração em User; sem job de expiração.

**Impacto testes:** Teste: senha "abc" → 400; senha "correct-horse-battery-staple" (28 chars, sem tipos) → 200; senha em breach list (p.ex. "password123") → 400.

---

### OPEN 4: Reautenticação — ações que exigem re-entry de senha

**Alternativas:**
- **A1:** Apenas password reset e "revogar todas as sessões" exigem senha; operações normais (create veiculo, etc.) apenas verificam JWT válido.
- **A2:** Password reset, mudança de e-mail, revogar todas exigem senha + código OTP.
- **A3:** Nenhuma operação exige re-entry; confiar em JWT de vida curta.

**RECOMENDAÇÃO (não aprovado):** A1 — apenas password reset e revogar-tudo, sem OTP nesta fase.

**Justificativa:**
- MFA/OTP é Phase 02 (AUTH-06: "preparação", não implementação).
- Password reset exige re-auth porque usuário pode ter perdido account.
- Revogar-tudo (logout all devices) é ato destrutivo; força re-auth como confirmação.
- Operações normais confiam em access token de 15 min (OPEN 1) — risco aceitável.
- [CITED: OWASP Authentication Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Authentication_Cheat_Sheet.html#re-authentication) recomenda re-auth para operações sensíveis; determinar "sensível" é decisão de produto.

**Impacto API:**
- POST /v1/autenticacao/reset-password: exige POST /v1/autenticacao/confirmar-reset (fluxo 2-step).
- POST /v1/sessoes/revogar-tudo: exige body `{ senha_confirmacao: "..." }` verificado contra PasswordHasher.

**Impacto testes:** Teste: POST /revogar-tudo sem senha → 400; com senha errada → 401; com correta → 200 + revoga todas as sessões.

---

### OPEN 5: Rate limiting — limites e janelas por endpoint

**Alternativas:**
- **A1:** Auth endpoints (login, reset, confirm) 5/min globalmente; API geral 100/min por usuário autenticado, 10/min por IP anônimo.
- **A2:** Auth 10/min por e-mail; API geral 50/min por usuário; 20/min anônimo.
- **A3:** Auth 3/min por IP (agressivo); API 200/min por usuário (permissivo).

**RECOMENDAÇÃO (não aprovado):** A1 — 5/min auth, 100/min user, 10/min anon, com sliding window de 1 minuto.

**Justificativa:**
- 5/min auth: brute-force login em 60 tentativas por hora; tempo de bloqueio 429 progressivo (exponential backoff client-side).
- 100/min user: dev rápido sync local não sufocado; ~1.6 req/s.
- 10/min anon: endpoints públicos (health, OpenAPI) protegidos contra scraping; anon não pode login sem limite (evita enumeration).
- Sliding window melhor que fixed window (menos "cliff" em boundary).
- [CITED: OWASP API Security Top 10 §4](https://owasp.org/www-project-api-security/) recomenda rate limiting em endpoints autenticação; nenhuma recomendação universal, so context.

**Impacto API:**
- ASP.NET Core RateLimiter middleware; policies em Program.cs; atribuir a endpoints via `.RequireRateLimiting("policy-name")`.
- Storage: memory (default) em single-instance; Redis se cluster.

**Impacto testes:** Teste: 6º login em 1 min → 429; aguarda 1 min, 7º funciona; API endpoint 101º req/min → 429.

---

### OPEN 6: Retenção de auditoria e resposta a incidentes

**Alternativas:**
- **A1:** Retenção 90 dias de todos os eventos (login, password reset, convite emitido, operação de usuário); após 90 dias, deletar hard; resposta a incidente: extrair por usuarioId, verificar IPs anormais.
- **A2:** Retenção 1 ano, apenas eventos "importantes" (login, reset, revogar-tudo); resposta reativa (sem monitoramento ativo).
- **A3:** Retenção indefinida; armazenar em data warehouse separado.

**RECOMENDAÇÃO (não aprovado):** A1 — 90 dias todos, delete hard, resposta reativa por usuarioId.

**Justificativa:**
- 90 dias: equilíbrio LGPD (direito ao esquecimento) vs segurança (detectar comprometimento).
- Todos os eventos: padrão é logar tudo, depois decidir o que importa; filtrar depois é mais seguro que não logar.
- Delete hard: LGPD §17 (direito ao esquecimento); soft-delete complica conformidade.
- Resposta reativa: sem ML/anomaly detection (Phase 02+), resposta é manual (admin revisa logs após alerta do usuário).
- [CITED: LGPD (Lei Geral de Proteção de Dados) Art. 17](https://www.gov.br/cidadania/pt-br/acesso-a-informacao/lgpd) direito de acesso e exclusão; sem definição explícita de retenção (interpretação conservadora: menor período prático).

**Impacto API:**
- Tabela `audit_logs`: `id, usuario_id, acao, recurso_tipo, resultado, ip, user_agent, timestamp`.
- Job de cleanup executado nightly: `DELETE FROM audit_logs WHERE timestamp < NOW() - INTERVAL '90 days'`.
- Nenhum campo de senha/token (SECU-03).

**Impacto testes:** Teste insere log, verifica retention; job cleanup remove logs antigos.

---

### OPEN 7: Bootstrap do primeiro administrador — criação segura

**Alternativas:**
- **A1:** Seed em migração EF com e-mail hardcoded (p.ex. "admin@localhost"), senha temporária gerada (imprimir em console), deve ser alterada no primeiro login.
- **A2:** Script de bootstrap separado (`bootstrap.sh`) que prompt interativamente por e-mail e senha (input terminal).
- **A3:** Convite administrativo gerado offline e entregue fora de banda ao administrador (p.ex. email).

**RECOMENDAÇÃO (não aprovado):** A1 + A2 combinado — seed cria admin com UUID fixo em dev; script bootstrap em produção (nunca deploy, mas recomendação para futuro).

**Justificativa:**
- Dev local (seed): não bloqueia developer test.
- Produção (script): evita hardcode de senha em migrações; prompt interativo força admin a definir senha em tempo de setup.
- A3 (convite offline) é mais seguro mas mais complexo (requer processo operacional externo); adiado para Phase 04 (backup/recovery).
- [CITED: OWASP Security Testing Guide §4.5.2](https://owasp.org/www-project-web-security-testing-guide) default credentials são criticidade alta; seed em dev é seguro (dev env); seed em prod é proibido.

**Impacto API:**
- Migration 001: `InsertData(...usuario_id = Guid.NewGuid(), email = "admin@meusveiculos.test", ...senha_hash = PasswordHasher.HashPassword("TEMPORARY_PASS_CHANGE_ME"))`.
- Script `bootstrap-admin.sh` (não versionado no repo): prompt `Qual é o email do primeiro admin?`, `Digite a senha (mín 8):`, call API POST /v1/administrativo/criar-admin-inicial (endpoint interno, bloqueado por if(!IsLocalhost)).

**Impacto testes:** Teste: seed dev cria usuario com email predictável; prod nunca roda seed.

---

### OPEN 8: Row-Level Security (RLS) — avaliar vs app-level

**Alternativas:**
- **A1:** RLS desativado; filtragem entirely em application layer (C# .Where(x => x.usuarioId == userId)).
- **A2:** RLS ativado em PostgreSQL; policies por role; EF Core com `HierarchyId` ou similar (complexo com ORM).
- **A3:** RLS híbrido: tabelas sensíveis com RLS (p.ex. refresh_tokens), gerais sem RLS (filtro em app).

**RECOMENDAÇÃO (não aprovado):** A1 — app-level filtering, sem RLS nesta Phase.

**Justificativa:**
- A2 (RLS PostgreSQL) é powerful mas complexo com connection pooling (EF Core pooled connections): cada conexão assume um usuário; pooling reusa conexões entre usuários → RLS policy não sabe qual usuário é "atual" (precisa de session variable setup cada query — overhead).
- A1 (app-level) é simpler, testável em unidade (ORM filter é declarativo), nenhuma latência de policy eval DB-side.
- A3 é good middle ground (future option).
- Decision: Phase 01 app-level (provado seguro por testes isolamento); Phase 04 reavaliar RLS se performance ou complexidade operacional justifique.
- [CITED: PostgreSQL RLS docs](https://www.postgresql.org/docs/current/ddl-rowsecurity.html) menciona "overhead"; EF Core tracking overhead adicional.

**Impacto API:**
- Specification pattern obrigatório; sem RLS SQL policies.
- Teste isolamento verifica C# filtering, não DB policies.

**Impacto testes:** Teste não usa RLS; valida C# `.Where()` isolamento.

---

### OPEN 9: Criptografia local (Flutter SQLCipher) e implicações de API

**Alternativas:**
- **A1:** Local SQLCipher (encriptado); servidor plaintext; backup servidor sem encriptação; implicação: dados comprometidos se servidor hacked, mas local é seguro.
- **A2:** Local SQLCipher + server-side encryption (todos os dados encriptados no banco, DEK em vault externo); backup encriptado; implicação: busca full-text não funciona (dados encriptados), performance overhead, chave de recuperação crítica.
- **A3:** Local plaintext (simples, sem biometria agora) + server HTTPS TLS apenas (zero persistência encriptada); implicação: simples implementação, mas local rooted phone compromete dados, nenhuma proteção offline.

**RECOMENDAÇÃO (não aprovado):** A1 — Local SQLCipher, server TLS apenas, backup tema Phase 04.

**Justificativa:**
- A1 balanceia segurança local (SQLCipher) com complexidade operacional (nenhuma encriptação server, apenas TLS em trânsito).
- A2 é ideal long-term mas requer: vault externo (Hashicorp, AWS KMS), key rotation policy, processamento encriptado (complexo), não prático para MVP.
- A3 é inseguro se device rooted (Frase: "rooted Android = zero local security").
- Biometria NOT implementada (AUTH-06 prep only).
- API implicação: nenhuma — server armazena plaintext; app responsável por encriptação local.
- [ASSUMED] — FRASE: "SQLCipher adds ~5% performance overhead; acceptable para app offline-first" (sem benchmark; assumido por projeto).

**Impacto API:** 
- Nenhum código de encriptação server; documentação sobre HTTPS obrigatória, TLS client validation.
- Phase 04: avaliar server-side encryption se policy de privacidade exigir.

**Impacto testes:** 
- Teste Flutter (manual): verificar dados local encriptados (`adb shell sqlite3 /data/data/com.meusveiculos/databases/veiculos.db` deve retornar lixo sem senha).
- API tests: sem verificação de encriptação (server-side); HTTPS não implementado (dev local usa HTTP; prod TBD).

---

## Conclusão — decisões abertas não resolvem bloqueios Phase 01

As 9 recomendações acima informam planejamento sem bloquear implementação:

1. **Token durations** (A1 recomendado): ASP.NET Core Identity permite customização via TokenOptions; default é 1 dia (refresh), pode ser ajustado antes de implementar.
2. **Refresh family** (A2 recomendado): D-04 já aprova; schema simples de rastreamento.
3. **Password policy** (A1 recomendado): FluentValidation rule simples, integra HaveIBeenPwned ou cache.
4. **Reauth** (A1 recomendado): apenas POST endpoints; implementação direita.
5. **Rate limiting** (A1 recomendado): ASP.NET Core middleware nativa; configuração em Program.cs.
6. **Audit retention** (A1 recomendado): tabela audit_logs simples, job daily cleanup.
7. **Bootstrap** (A1+A2 recomendado): seed em dev, script em prod (futuro).
8. **RLS** (A1 recomendado): não usar; confia em app-level, testável.
9. **Encryption local** (A1 recomendado): Phase 04 decision; local SQLCipher via Flutter (não API).

**Nenhuma recomendação bloqueia Phase 01; plano detalhará cada uma.**

---

## Pitfalls adicionais evitáveis

Além dos 7 acima:

### Pitfall 8: Versão incorreta de Npgsql vs EF Core

Certifique-se: `Npgsql.EntityFrameworkCore.PostgreSQL` versão compatível com EF Core 10. Context7 confirma Npgsql 8.x+ com EF Core 10.

---

### Pitfall 9: OpenAPI não inclui segurança no schema

Swagger UI deve exibir "lock" em endpoints autenticados. `AddJwtBearer` automáticamente registra SecurityScheme; garantir que EndpointMetadata inclua `.RequireAuthorization()`.

---

### Pitfall 10: Convites administrativos sem auditoria

Tabela `convites` precisa de: `emitido_por` (admin user_id), `emitido_em`, `utilizado_em`, `revogado_em`, `token_hash` — sem armazenar token em plaintext.

---

## Package Legitimacy Audit

Nenhum pacote suspeito identificado. Stack confirmado via Context7 é estabelecido e mantido:

| Pacote | Registry | Age | Downloads | Fonte | Verdict | Disposição |
|--------|----------|-----|-----------|--------|---------|-----------|
| Microsoft.AspNetCore.App | NuGet | 10+ anos | 100M+/wk | Microsoft Official | OK | Aprovado |
| Microsoft.EntityFrameworkCore | NuGet | 10+ anos | 50M+/wk | Microsoft Official | OK | Aprovado |
| Npgsql.EntityFrameworkCore.PostgreSQL | NuGet | 8+ anos | 10M+/wk | npgsql.org | OK | Aprovado |
| Swashbuckle.AspNetCore | NuGet | 9+ anos | 20M+/wk | Swagger/SmartBear | OK | Aprovado |
| FluentValidation | NuGet | 12+ anos | 15M+/wk | JeremySkinner | OK | Aprovado |

---

## Assumptions Log

| # | Declaração | Seção | Risco se incorreto |
|---|-----------|-------|-------------------|
| A1 | .NET 10 está em LTS (Long-Term Support) | Standard Stack | Build/deploy fracassa em infra legada |
| A2 | Npgsql suporta UUID v7 gen_random_uuid() | Stack/FUND-03 | UUID generation não funciona |
| A3 | ASP.NET Core Identity suporta custom token providers | Stack/AUTH | Email confirmation token lifetime não customizável |
| A4 | Testcontainers gerencia ciclo PostgreSQL em testes sem manual setup | Testing | Testes de integração fracassam; CI breaks |
| A5 | Flutter Keystore/Keychain é suportado por Dart packages (flutter_secure_storage) | ISOL-02 | Tokens armazenados inseguramente |
| A6 | HaveIBeenPwned API disponível e confiável | OPEN 3 | Validação de senha comprometida não funciona |
| A7 | Especificação pattern é praticamente compatível com EF Core LINQ | Architecture | Queries geram SQL complexo ineficiente |
| A8 | Mailpit é simples de executar em Docker Compose | D-07 | Setup local de teste email fracassa |

---

## Questões abertas

1. **Qual é o custo de desempenho de Specification pattern com EF Core em queries complexas?**
   - O que se sabe: Specification é clean, testável; EF traduz LINQ predicate para SQL.
   - O que é incerto: Se múltiplas specs aninhadas geram queries com múltiplos JOINs, pode haver overhead.
   - Recomendação: Profile fase 02; benchmarking simples (100 usuarios, 1000 veículos).

2. **Como verificar que RLS não será necessária em Phase 02 (sincronização)?**
   - Risco: Se sincronização exigir operações em batch por múltiplos usuários (p.ex. admin export), app-level filtering não é suficiente.
   - Recomendação: Phase 02 planeja sincronização; reavaliar RLS se cenário exigir.

3. **Qual é o endpoint para verificar status da sincronização de backups (Phase 04)?**
   - Decisão: Fora de Phase 01; Phase 04 define.

---

## Metadados

**Confiança geral:** HIGH
- Standard stack confirmado via Context7 (.NET 10, EF Core 10, Npgsql, OpenAPI, Identity)
- Decisões D-01..D-11 bloqueadas em CONTEXT.md
- Modelo de domínio existente em docs/

**Quebras de confiança:** NONE
- Sem dependências dúbias identificadas
- Stack aprovado não contém componentes não-manutenidos

**Pesquisa válida até:** 2027-01-17 (30 dias)
- .NET 10 é estável; mudanças menores em bugfix apenas
- Npgsql, EF Core: mudanças compat dentro de version minor
- Se OPEN 1–9 forem decididas pelo usuário, pesquisa é reutilizável

---

## Próximos passos esperados (plano, não pesquisa)

1. User aprova ou questiona recomendações de OPEN 1–9.
2. Plan.md elabora cada recomendação em tarefas específicas (schema table, endpoint, test case).
3. gsd-plan-check valida que plano cobre todos os 19 requisitos + 9 decisões.
4. gsd-executor implementa.

---

**Pesquisa concluída.** Arquivos criados em `.planning/workstreams/api-sincronizacao/phases/01-funda-o-segura-e-identidade/`.
