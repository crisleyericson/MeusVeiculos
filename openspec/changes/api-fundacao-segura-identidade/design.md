# Design

## Context

Consulte `proposal.md` para a motivação. O repositório contém Flutter com Drift/SQLite, mas não contém `src/api`; a API é uma capacidade planejada. O roadmap e `01-CONTEXT.md` aprovam monólito modular, PostgreSQL, identidade desde a fundação, uso offline-first e ausência de deploy nesta fase.

## Goals / Non-Goals

**Goals:**

- Criar limites claros entre transporte HTTP, aplicação, domínio, infraestrutura e contratos.
- Implementar uma fundação local reproduzível com API, PostgreSQL e Mailpit, além de testes unitários e de integração.
- Modelar identidade, sessões, propriedade e auditoria de forma compatível com renovação concorrente e pendências offline protegidas.
- Produzir contrato OpenAPI estável e DTOs independentes do EF Core.
- Resolver no plano as políticas indispensáveis para os comportamentos especificados e registrar recomendações para as decisões ainda abertas.

**Non-Goals:**

- Não implementar sincronização funcional, associação de dados locais, backup integral, MFA ou biometria.
- Não alterar Flutter, Drift, migrations remotas, VPS, deploy ou publicação.
- Não introduzir microserviços, compartilhamento de veículos ou papéis de colaboração.

## Decisions

### Estrutura modular

Usar uma solução em `src/api` com projetos/limites equivalentes a API, Aplicacao, Dominio, Infraestrutura e Contratos. A API referencia Aplicacao e Contratos; Aplicacao referencia Dominio e abstrações; Infraestrutura implementa persistência, Identity, e-mail e sessões. Entidades EF não atravessam a fronteira HTTP.

**Alternativas:** um projeto único seria mais rápido, mas misturaria transporte e persistência; microserviços aumentariam custo operacional sem necessidade. A separação modular é o menor limite que preserva testabilidade e evolução.

### Identidade e tokens

Usar ASP.NET Core Identity para usuários, política de senha e tokens de confirmação/recuperação, com provedor de e-mail abstraído e Mailpit em desenvolvimento. Usar OpenIddict integrado à própria aplicação .NET, EF Core e PostgreSQL, sem servidor de identidade separado. Para o cliente público nativo, o fluxo será OAuth 2.0/OpenID Connect Authorization Code com PKCE S256, iniciado no navegador externo e retornando ao aplicativo por redirect registrado. Validar compatibilidade da versão estável suportada pelo .NET 10, armazenamento de chaves e requisitos operacionais em documentação oficial antes de consolidar os pacotes.

Access token terá 10 minutos. Refresh token será rotativo, com validade deslizante de 30 dias e limite absoluto de 90 dias, armazenado apenas como material não reversível/identificador suficiente para revogação e associado a família, sessão e dispositivo. Rotação ocorrerá sob transação e concorrência controlada; reuso revogará a família comprometida. A expiração remota não bloqueará o uso offline autorizado nem descartará pendências; sincronização exigirá autenticação válida.

Confirmação de e-mail terá validade de 24 horas e recuperação de senha, 30 minutos; ambos serão de uso único. A senha terá mínimo de 15 caracteres, aceitará pelo menos 64 caracteres, não exigirá composição artificial, rejeitará senhas comuns/comprometidas por blocklist local e não expirará periodicamente. Reautenticação recente será exigida para troca autenticada de senha, recuperação de pendências após troca de conta, revogação global e demais operações sensíveis. Esquecimento de senha usará token válido sem exigir senha anterior. MFA ficará apenas preparado por extensão de claims/fluxo, sem tela ou requisito funcional.

### Convites e bootstrap

Cadastro público permanece desabilitado. O primeiro administrador será criado por comando operacional local de bootstrap, executável apenas quando não houver administrador e exigindo segredo/credencial fornecido pelo ambiente; o comando será idempotente e não imprimirá a senha. Convites posteriores serão emitidos por administrador autenticado, vinculados a e-mail e armazenados com hash do token.

**Alternativas:** inserir administrador diretamente no banco é frágil e não auditável; endpoint público quebraria D-01. O bootstrap operacional limita a superfície e pode ser removido/limitado após inicialização.

### Autorização e isolamento

Cada caso de uso recebe o usuário autenticado de um serviço de contexto de identidade, nunca de um campo enviado pelo cliente. Consultas serão filtradas por proprietário antes da materialização; mutações verificarão proprietário e versão. A autorização por aplicação será a fonte obrigatória nesta fase. RLS será avaliado como defesa adicional, mas não será ativado sem definir como o contexto de conexão será propagado com segurança.

### Dados e identificadores

Usar UUID v7 nativo do .NET 10 por meio de `Guid.CreateVersion7()` para IDs gerados pela API, encapsulando a geração apenas onde necessário e sem adicionar dependência ou fallback desnecessário. Identificadores gerados offline pelo mobile serão aceitos e preservados/mapeados com segurança. UUID não será usado como cursor de sincronização. O servidor não dependerá de `atualizadoEm` para sincronização futura. Veículos terão restrições de unicidade por proprietário para placa e principal único, e versão de concorrência explícita.

### Rate limiting e auditoria

Aplicar políticas nomeadas e configuráveis por categoria: autenticação/recuperação, convite e endpoints custosos, considerando IP e identidade quando aplicável. Definir valores iniciais seguros e permitir ajuste por configuração, com respostas que não revelem existência de conta. Auditoria estruturada conterá tipo do evento, resultado, instante UTC, sessão/dispositivo pseudonimizado e correlação; nunca senha, token bruto ou payload pessoal desnecessário. Reter eventos de segurança por 90 dias e executar expurgo automático.

### Proteção local e criptografia

O contrato da API não presume controle sobre o armazenamento Flutter nesta mudança. Será produzida avaliação comparativa de armazenamento seguro do sistema operacional, criptografia local em repouso e biometria como desbloqueio futuro. Tokens nunca serão gravados em texto plano pelo cliente planejado; a implementação Flutter correspondente permanece fora do escopo.

## Risks / Trade-offs

- **[Políticas abertas podem bloquear implementação]** → listar como decisões de aprovação no plano e não codificar defaults sem registro.
- **[Rotação concorrente pode revogar sessão legítima]** → transação, controle de versão da família, testes concorrentes e janela explícita de corrida.
- **[Filtro de proprietário omitido em novo caso de uso]** → testes negativos obrigatórios, abstração de consulta autorizada e revisão de segurança.
- **[E-mail real enviado em teste]** → Mailpit por configuração de teste, fake verificável e falha quando SMTP real estiver configurado no ambiente de testes.
- **[JWT/refresh mal configurados]** → chaves somente por configuração segura, validação de issuer/audience, expiração curta e testes de revogação/reuso.
- **[RLS aumenta complexidade sem benefício imediato]** → tratá-lo como avaliação documentada e manter autorização na aplicação como controle obrigatório.
- **[UUID v7 não disponível no conjunto final de bibliotecas]** → encapsular geração atrás de uma abstração e usar UUID seguro alternativo sem expor detalhes ao contrato.

## Migration Plan

Não há migração de dados reais nem deploy nesta mudança. Criar apenas schema/migrations locais versionadas quando o modelo estiver aprovado, executar Compose limpo em testes e preservar estratégia de rollback por remoção/recriação do ambiente local. Antes de eventual publicação futura, exigir revisão de segurança, backup/restauração e validação de configuração HTTPS/banco privado.

## Open Questions

- Definir os valores iniciais concretos de cada categoria de rate limiting e o formato de identificação/apresentação de dispositivos.
- Confirmar a versão final suportada do OpenIddict, armazenamento de chaves e redirect seguro do aplicativo nativo após consulta à documentação oficial.
- Confirmar o conjunto completo de operações sensíveis além de troca de senha, recuperação de pendências e revogação global.
- Confirmar o formato de preservação/mapeamento dos IDs offline legados, sem usar UUID como cursor.
