# Tasks

## 1. Fundação da solução e contrato

- [x] 1.1 Criar a solução modular em `src/api` com limites API, Aplicacao, Dominio, Infraestrutura, Contratos e testes, verificando referências permitidas e ausência de dependência do Flutter.
- [x] 1.2 Configurar .NET 10, EF Core e provedor PostgreSQL nas versões estáveis compatíveis, verificando restauração, compilação e documentação das versões usadas.
- [x] 1.3 Criar Docker Compose local para API, PostgreSQL e Mailpit sem expor credenciais, verificando inicialização e comunicação por teste de integração.
- [x] 1.4 Publicar OpenAPI versionado com DTOs independentes das entidades EF e verificar geração de modelos sem tipos de persistência.
- [x] 1.5 Implementar geração de IDs da API com `Guid.CreateVersion7()`, preservação/mapeamento de IDs offline e restrições de veículo, verificando unicidade de placa/principal e ausência de uso do UUID como cursor.

## 2. Identidade, convites e e-mail

- [x] 2.1 Configurar ASP.NET Core Identity com senha mínima de 15 caracteres, máximo de pelo menos 64, sem composição artificial, blocklist local de senhas comuns/comprometidas e sem expiração periódica, verificando testes unitários de política.
- [x] 2.2 Implementar bootstrap operacional local idempotente do primeiro administrador, protegido contra concorrência e sem exposição de credenciais, verificando execução repetida e corrida concorrente.
- [x] 2.3 Implementar convites administrativos vinculados a e-mail, tokens seguros de uso único, expiração de 48 horas, revogação e auditoria, verificando cenários válido, expirado, revogado e e-mail divergente.
- [x] 2.4 Implementar confirmação de e-mail em 24 horas e recuperação de senha em 30 minutos, com token único, respostas anti-enumeração, sem exigir senha anterior no esquecimento e Mailpit/fake obrigatório nos testes, verificando testes de integração.
- [x] 2.5 Criar abstração de e-mail com SMTP autenticado/TLS e adaptador Mailpit local, verificando que testes nunca enviam e-mail real e que secrets ficam fora do código.

## 3. OAuth, sessões e reautenticação

- [x] 3.1 Integrar OpenIddict ao Identity, EF Core e PostgreSQL na versão compatível validada por documentação oficial, configurando chaves persistidas com segurança e verificando startup sem segredo embutido.
- [x] 3.2 Implementar Authorization Code + PKCE S256 para cliente público nativo, navegador externo e retorno por redirect registrado, documentando o fluxo e verificando rejeição de PKCE ausente/incorreto.
- [x] 3.3 Configurar access token de 10 minutos e refresh token rotativo com janela deslizante de 30 dias e limite absoluto de 90 dias, verificando expiração, rotação e concorrência.
- [x] 3.4 Implementar armazenamento não reversível/identificador de refresh token, famílias, sessões por dispositivo, revogação individual/global e revogação global após redefinição, verificando testes de sessão.
- [x] 3.5 Detectar reuso de refresh token, revogar somente a família comprometida, registrar incidente e notificar por e-mail, verificando que o token reutilizado não recupera acesso e sessões independentes permanecem válidas.
- [x] 3.6 Implementar autenticação recente para troca autenticada de senha, recuperação de pendências após troca de conta, revogação global e operações sensíveis definidas, verificando rejeição de autenticação antiga.
- [x] 3.7 Validar os contratos da API relativos à expiração remota e autenticação, documentando preservação do uso offline autorizado e das pendências. Transferir as garantias e a validação ponta a ponta no dispositivo para `mobile-autenticacao-segura`, mantendo na futura sincronização a validação integrada de preservação de pendências, autenticação e resolução de conflitos.
- [x] 3.8 Preparar extensão arquitetural para MFA/biometria sem endpoints, telas ou exigência funcional, verificando que o contrato não declara essas capacidades como entregues.

## 4. Autorização de Garagem e isolamento

- [x] 4.1 Implementar contexto de identidade autenticada e autorização por proprietário com negação por padrão, verificando que casos de uso não aceitam proprietário vindo do payload.
- [x] 4.2 Implementar casos de uso e endpoints de cadastrar, consultar, editar, definir principal, inativar e recuperar veículo, verificando validação, transação e contrato OpenAPI.
- [x] 4.3 Implementar testes negativos com duas contas para leitura, edição, inativação, recuperação e manipulação de identificadores, verificando ausência de vazamento e mutação cruzada.
- [x] 4.4 Documentar avaliação de RLS como defesa adicional, mantendo autorização da aplicação obrigatória e RLS desativado nesta fase. Permitir acesso local ao PostgreSQL por loopback em desenvolvimento; preparar isolamento de rede e privilégios mínimos para produção, com PostgreSQL privado.
- [x] 4.5 Documentar requisitos/contratos de armazenamento seguro, criptografia local e futura biometria sem alterar o mobile, verificando rastreabilidade de PRIV-02.

## 5. Controles operacionais e segurança

- [x] 5.1 Implementar validação de contratos e regras de domínio com resposta sanitizada e rollback sem mutação, verificando testes de entradas inválidas.
- [x] 5.2 Configurar rate limiting por autenticação/recuperação, convites e endpoints custosos, considerando IP e identidade quando aplicável, com valores iniciais seguros e configuração ajustável, verificando testes de limite e resposta.
- [x] 5.3 Implementar auditoria sanitizada com contexto mínimo, retenção de 90 dias e expurgo automático, verificando ausência de senhas, tokens, secrets e dados pessoais desnecessários.
- [x] 5.4 Preparar configuração de produção com Docker Compose, Nginx Proxy Manager, HTTPS obrigatório, secrets externos, certificados e chaves persistentes protegidos, PostgreSQL privado e privilégios mínimos; verificar falha explícita de configuração insegura sem executar deploy.
- [x] 5.5 Executar threat modeling e Security Review da fundação, identidade, autorização, isolamento e dados pessoais, corrigindo achados altos/críticos antes do fechamento. Implementar Transactional Outbox com PostgreSQL, EF Core e BackgroundService nativo do .NET: persistência na mesma transação da operação de negócio, envio somente após commit, cinco tentativas configuráveis com backoff e jitter, controle de concorrência e recuperação após reinício, proteção de conteúdos sensíveis com Data Protection, tratamento de mensagens expiradas e falhas definitivas, testes de integração dos cenários de falha, sem infraestrutura adicional e preservando contratos públicos.

## 6. Verificação integrada e fechamento

- [x] 6.1 Executar testes unitários dos domínios e políticas e testes de integração da API com PostgreSQL/Mailpit, verificando resultado reproduzível em ambiente local limpo.
- [x] 6.2 Executar build completo da solução e validar OpenAPI, Docker Compose, fluxos de autenticação, sessões, isolamento e Garagem sem modificar o Flutter.
- [x] 6.3 Executar revisão de código, registrar rastreabilidade dos 19 requisitos e verificar que não houve deploy, migration remota, commit ou push nesta mudança; concluir a revisão com as evidências disponíveis e registrar limitações históricas sem inventar comprovações.

## Workflow follow-up

- Após aprovação humana da mudança, iniciar o workflow de implementação OpenSpec.
- Após implementação, executar as revisões e validações exigidas pelo projeto antes de arquivar a mudança.
