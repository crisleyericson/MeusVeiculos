# security-controls Specification

## Purpose

Define controles operacionais mínimos para rejeitar entradas inválidas, limitar abuso, auditar eventos relevantes e manter configuração segura, além de registrar avaliações de proteção local e isolamento de banco.

## Requirements

### Requirement: Entradas inválidas devem ser rejeitadas sem mutação
A API SHALL validar contratos e regras no servidor e rejeitar solicitações inválidas sem criar, alterar ou excluir dados.

#### Scenario: Contrato inválido
- **WHEN** uma solicitação contém formato, campo ou valor não permitido
- **THEN** recebe erro de validação sanitizado e o estado persistido permanece idêntico

### Requirement: Endpoints sensíveis devem possuir limitação verificável
Autenticação, recuperação, convites e endpoints custosos SHALL possuir políticas de rate limiting verificáveis, considerando IP e identidade quando aplicável. Os valores iniciais e janelas SHALL ser seguros, configuráveis e cobertos por testes de comportamento.

#### Scenario: Limite excedido
- **WHEN** um cliente ultrapassa o limite aprovado em uma janela
- **THEN** a API recusa temporariamente a solicitação com resposta controlada e registra o evento sem expor segredo

### Requirement: Eventos de segurança devem ser auditáveis e sanitizados
Eventos relevantes SHALL ser auditáveis por 90 dias, com expurgo automático e minimização de dados, enquanto logs e respostas SHALL excluir senhas, tokens e segredos.

#### Scenario: Incidente de autenticação
- **WHEN** ocorre reuso de refresh token, revogação ou tentativa de acesso negado
- **THEN** o evento auditável contém contexto mínimo suficiente para investigação, sem credenciais ou tokens

### Requirement: Configuração deve aplicar menor privilégio
Secrets SHALL permanecer fora do código e do repositório; ambientes publicados SHALL exigir HTTPS, PostgreSQL privado, isolamento de rede e privilégios mínimos, sem efetuar deploy nesta mudança.

#### Scenario: Verificação de configuração
- **WHEN** o ambiente é iniciado com configuração incompleta ou insegura
- **THEN** a aplicação falha de forma explícita ou bloqueia o modo publicado, sem usar segredo embutido

#### Scenario: Preparação de ambientes
- **WHEN** a configuração de produção é preparada
- **THEN** considera Docker Compose, Nginx Proxy Manager, secrets externos, certificados e chaves persistentes protegidos; desenvolvimento pode acessar PostgreSQL por loopback, enquanto RLS permanece desativado e a autorização da aplicação obrigatória

### Requirement: Mensagens transacionais devem sobreviver a falhas
A entrega de mensagens de negócio SHALL usar outbox PostgreSQL com EF Core e BackgroundService nativo do .NET, sem infraestrutura adicional ou alteração de contratos públicos. Mensagens SHALL ser persistidas na transação de negócio e enviadas somente após commit, com conteúdo sensível protegido por Data Protection. Testes de integração SHALL cobrir falhas.

#### Scenario: Falha antes do commit
- **WHEN** a transação de negócio é revertida
- **THEN** sua mensagem não é enviada

#### Scenario: Reinício ou falha de entrega
- **WHEN** o processo reinicia ou uma entrega falha
- **THEN** mensagens elegíveis são recuperadas com concorrência controlada e cinco tentativas configuráveis com backoff e jitter, respeitando expiração e falhas definitivas

### Requirement: Proteções futuras devem ser avaliadas sem serem declaradas entregues
A documentação técnica SHALL registrar avaliação de RLS, criptografia local, biometria e estratégia de UUID v7, distinguindo preparação ou recomendação de funcionalidade operacional.

#### Scenario: Revisão de proteção
- **WHEN** o plano é revisado antes da implementação
- **THEN** cada alternativa avaliada possui recomendação, limitações e impacto, sem afirmar que RLS, criptografia local ou biometria já estão ativos
