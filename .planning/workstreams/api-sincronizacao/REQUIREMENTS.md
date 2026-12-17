# Requirements: API e sincronização — milestone v1.0

**Definido:** 2026-12-17  
**Valor central:** gerenciar veículos com persistência confiável, inclusive offline, preservando segurança e isolamento dos dados de cada proprietário.  
**Estado:** proposta para planejamento e revisão; requisitos ainda não implementados ou validados por este documento. A evolução foi aprovada para planejamento, não para implementação ou publicação. A Fase 04 do workstream `default` permanece independente e pendente de seus gates.

## v1 Requirements

### Fundação e operação local

- [ ] **FUND-01**: Desenvolvedor consegue executar e testar localmente a API em `src/api`, organizada como monólito modular nas camadas API, Application, Domain e Infrastructure, com .NET 10 Web API, EF Core e PostgreSQL.
- [ ] **FUND-02**: Usuário consegue criar, consultar e alterar os dados de Garagem contemplados pela entrega local sem conexão, com persistência Drift/SQLite e escrita local imediata, sem exigir autenticação para o uso local inicial.
- [ ] **FUND-03**: Registros sincronizáveis usam identificadores globalmente únicos, preferencialmente UUID v7, preservados ou mapeados com segurança durante a migração.
- [ ] **FUND-04**: Desenvolvedor consegue iniciar localmente API e PostgreSQL usando Docker Compose e executar uma verificação da comunicação entre ambos, sem deploy.
- [ ] **FUND-05**: O contrato da API está documentado em OpenAPI e permite gerar modelos para o Flutter sem expor diretamente entidades EF.
- [ ] **GAR-01**: A API permite ao proprietário autenticado cadastrar, consultar, editar, definir como principal, inativar e recuperar veículos, preservando as regras e o isolamento de Garagem.

### Identidade, sessões e autorização

- [ ] **AUTH-01**: Pessoa convidada consegue criar conta com e-mail e senha usando ASP.NET Core Identity; acesso sujeito à confirmação de e-mail conforme o fluxo aprovado. Cadastro público é desabilitado; convite emitido por operação administrativa protegida é vinculado ao e-mail, usa token criptograficamente seguro de uso único, expira em 48 horas, é revogável e tem emissão e utilização auditadas. Prever criação segura do primeiro administrador.
- [ ] **AUTH-02**: Pessoa consegue confirmar seu endereço de e-mail e recuperar a senha por fluxo verificável, sem expor credenciais em respostas ou registros. Tokens de confirmação e recuperação têm validade limitada e uso único; prevenir enumeração de contas e abuso dos endpoints. Provedor de e-mail é configurável por abstração, com SMTP autenticado e TLS, credenciais em configuração segura e Mailpit local no Docker Compose; testes impedem envio acidental de e-mails reais.
- [ ] **AUTH-03**: Pessoa autenticada recebe JWT de acesso de curta duração e refresh token protegido, rotativo e revogável; o dispositivo armazena tokens em armazenamento seguro, não em texto plano. Renovação trata concorrência preservando dados e operações offline pendentes de forma protegida.
- [ ] **AUTH-04**: Reutilização de refresh token já rotacionado é detectada e revoga toda a família de refresh tokens da sessão afetada, exigindo nova autenticação nesse dispositivo, preservando as demais sessões independentes, registrando o incidente e notificando o usuário por e-mail; testes demonstram que o token reutilizado não recupera acesso.
- [ ] **AUTH-05**: Usuário consegue identificar e revogar sessões por dispositivo e encerrar todas as sessões; redefinição de senha revoga todas as sessões. Uma sessão revogada não consegue renovar acesso.
- [ ] **AUTH-06**: A estrutura de identidade é preparada para futura adoção de MFA, sem apresentar MFA como funcionalidade entregue ou exigir sua ativação neste milestone.
- [ ] **ISOL-01**: O servidor deriva a identidade da autenticação, nega acesso por padrão e verifica propriedade em cada consulta, mutação e operação de sincronização, inclusive quando recebe IDs de outro proprietário.
- [ ] **ISOL-02**: Dados locais, credenciais e operações pendentes de uma conta não ficam acessíveis a outra conta no mesmo dispositivo; reautenticação apropriada é exigida para recuperar acesso à conta original.
- [ ] **ISOL-03**: Testes negativos com pelo menos duas contas comprovam isolamento para leitura, alteração e sincronização, inclusive por manipulação de identificadores.

### Segurança e privacidade

- [ ] **SECU-01**: Entradas e contratos da API são validados no servidor e solicitações inválidas são rejeitadas sem alterar dados.
- [ ] **SECU-02**: Autenticação e endpoints custosos têm limitação de requisições verificável; limites e respostas dependem de política a definir.
- [ ] **SECU-03**: Eventos relevantes de segurança são auditáveis, e logs e respostas não expõem senhas, tokens ou dados pessoais desnecessários.
- [ ] **SECU-04**: Configuração mantém secrets fora do código e usa menor privilégio; os artefatos de configuração para ambientes publicados exigem HTTPS e PostgreSQL sem exposição pública, sem realizar deploy.
- [ ] **SECU-05**: Threat modeling e Security Review cobrem autenticação, autorização, sincronização e dados pessoais; achados altos ou críticos conhecidos são tratados antes de qualquer publicação futura.
- [ ] **PRIV-01**: O tratamento de dados pessoais minimiza coleta e exposição e contempla exportação e exclusão de dados conforme política de privacidade a definir; testes verificam a política aprovada, inclusive seu tratamento em backups.
- [ ] **PRIV-02**: Avaliar e registrar decisão sobre RLS, criptografia local e biometria; a avaliação e preparação para eventual biometria não equivalem a entregá-la como autenticação funcional.

### Sincronização e conflitos

- [ ] **SYNC-01**: Alterações locais são enfileiradas de forma persistente e retomadas após reinício ou reconexão, com retentativas controladas e sem perda silenciosa.
- [ ] **SYNC-02**: Repetir a mesma operação identificada de sincronização, inclusive após falha de resposta, produz um único efeito no servidor.
- [ ] **SYNC-03**: Cliente obtém alterações incrementais usando cursor emitido e controlado pelo servidor, sem depender apenas de `atualizadoEm`; retomada não perde alterações nem atravessa contas.
- [ ] **SYNC-04**: Servidor usa versões de registro e concorrência otimista para detectar alterações concorrentes, sem aplicar simplesmente a última gravação.
- [ ] **SYNC-05**: Alterações concorrentes são mescladas automaticamente somente quando não há perda nem ambiguidade; conflitos relevantes são apresentados para resolução manual, sem descarte silencioso.
- [ ] **SYNC-06**: Em sincronização e resolução de conflitos, testes demonstram preservação de identidade, odômetro, unicidade de placas por proprietário e veículo principal único por usuário.
- [ ] **SYNC-07**: Ao autenticar-se em outro dispositivo, o proprietário consegue recuperar seus dados sincronizados no servidor para uso local, sem acesso a dados de outras contas.
- [ ] **SYNC-08**: O aplicativo apresenta indicação visual dos estados de sincronização pendente, concluída e erro, coerente com o resultado efetivo das operações.

### Associação inicial e saída de conta

- [ ] **MIGR-01**: Antes de associar registros locais à primeira conta autenticada, o usuário recebe informação suficiente e confirma explicitamente a operação; cancelar preserva os dados locais.
- [ ] **MIGR-02**: Migração mapeia IDs e relacionamentos com segurança, detecta possíveis duplicidades e apresenta reconciliação quando a conta já possui dados, sem sobrescrever dados existentes automaticamente.
- [ ] **MIGR-03**: Migração é idempotente, transacional e recuperável após interrupção; registros legados incompletos são preservados, sem descarte silencioso.
- [ ] **SESS-01**: Antes do logout, usuário é informado das operações pendentes e recebe opção de sincronizar.
- [ ] **SESS-02**: Logout offline é possível sem descarte silencioso; pendências permanecem protegidas e vinculadas à conta original, inacessíveis a outras contas e recuperáveis mediante reautenticação apropriada.

### Backup, restauração e verificação integrada

- [ ] **BACK-01**: Backups automáticos são criptografados e armazenados fora da VPS, com retenção inicial de sete diários, quatro semanais e seis mensais, verificável em testes da política.
- [ ] **BACK-02**: Procedimento de restauração é documentado e executável, com testes periódicos de recuperação; falhas de backup ou restauração são identificáveis sem expor secrets.
- [ ] **BACK-03**: Procedimentos distinguem backup e restauração de sincronização e recuperação de conta e consideram exclusão de dados pessoais na retenção.
- [ ] **TEST-01**: Testes integrados ponta a ponta exercitam operação local offline, autenticação, associação inicial confirmada, sincronização após reconexão, conflito e resolução manual, logout offline e recuperação segura das pendências.
- [ ] **TEST-02**: Testes integrados cobrem isolamento entre contas, repetição idempotente, cursor incremental, recuperação de falhas de migração e restauração de backup; resultados são reproduzíveis em ambiente local de testes.

## v2 Requirements

MFA e biometria operacionais são possibilidades futuras, não compromissos funcionais da v1. Sua preparação ou avaliação está coberta por AUTH-06 e PRIV-02, sem presumir decisão de produto ou implementação futura.

## Out of Scope

| Funcionalidade | Motivo |
|----------------|--------|
| Deploy, alteração de VPS ou publicação | Não autorizados nesta etapa. |
| Compartilhamento de veículos e gestão de frotas empresariais | Excluídos da evolução aprovada. |
| Assinaturas financeiras e planos comerciais | Excluídos da evolução aprovada. |
| Microserviços | A arquitetura aprovada é um monólito modular. |
| Módulos futuros de produto | Não fazem parte deste milestone; não antecipar sua implementação. |
| Implementação funcional de MFA ou biometria | Somente preparação ou avaliação foram definidas. |

## Pendências de decisão

As questões abaixo não são políticas aprovadas e devem ser resolvidas no estágio GSD apropriado antes de implementar os comportamentos afetados, sem reabrir decisões já registradas sem evidência técnica relevante.

- Regras de emissão e aceite de convites, validade de links, política de senha e detalhes de confirmação e recuperação de conta.
- Duração dos tokens, critérios exatos de revogação diante de reuso, gestão de sessões e reautenticação apropriada para recuperação de pendências.
- Limites e janelas de rate limit, regras de auditoria, retenção dos eventos e resposta operacional a incidentes.
- Contrato detalhado de sincronização, retentativas, expiração ou recuperação de cursor e critérios objetivos para classificar e apresentar conflitos sem perda ou ambiguidade.
- Experiência de reconciliação e tratamento de duplicidades e registros incompletos, limites transacionais e recuperação de interrupções na migração.
- Tecnologia e política de proteção local, avaliação de RLS e eventual uso de biometria e MFA.
- Destino externo, gestão e recuperação de chaves, horários de backup, periodicidade dos testes de restauração e política de exclusão em backups.
- Política de privacidade, exportação, exclusão, retenção e requisitos legais aplicáveis; plataforma e ambiente para os testes de ponta a ponta.

## Traceability

O roadmap v1.0 deste workstream foi aprovado pelo usuário; cada requisito v1 está atribuído a uma única fase. Essa aprovação não significa aprovação de planos nem autorização de implementação.

| Requirement | Phase | Status |
|-------------|-------|--------|
| FUND-01 | Phase 1 | Pending |
| FUND-02 | Phase 1 | Pending |
| FUND-03 | Phase 1 | Pending |
| FUND-04 | Phase 1 | Pending |
| FUND-05 | Phase 1 | Pending |
| GAR-01 | Phase 1 | Pending |
| AUTH-01 | Phase 1 | Pending |
| AUTH-02 | Phase 1 | Pending |
| AUTH-03 | Phase 1 | Pending |
| AUTH-04 | Phase 1 | Pending |
| AUTH-05 | Phase 1 | Pending |
| AUTH-06 | Phase 1 | Pending |
| ISOL-01 | Phase 1 | Pending |
| ISOL-02 | Phase 1 | Pending |
| ISOL-03 | Phase 2 | Pending |
| SECU-01 | Phase 1 | Pending |
| SECU-02 | Phase 1 | Pending |
| SECU-03 | Phase 1 | Pending |
| SECU-04 | Phase 1 | Pending |
| SECU-05 | Phase 4 | Pending |
| PRIV-01 | Phase 4 | Pending |
| PRIV-02 | Phase 1 | Pending |
| SYNC-01 | Phase 2 | Pending |
| SYNC-02 | Phase 2 | Pending |
| SYNC-03 | Phase 2 | Pending |
| SYNC-04 | Phase 2 | Pending |
| SYNC-05 | Phase 2 | Pending |
| SYNC-06 | Phase 2 | Pending |
| SYNC-07 | Phase 2 | Pending |
| SYNC-08 | Phase 2 | Pending |
| MIGR-01 | Phase 3 | Pending |
| MIGR-02 | Phase 3 | Pending |
| MIGR-03 | Phase 3 | Pending |
| SESS-01 | Phase 3 | Pending |
| SESS-02 | Phase 3 | Pending |
| BACK-01 | Phase 4 | Pending |
| BACK-02 | Phase 4 | Pending |
| BACK-03 | Phase 4 | Pending |
| TEST-01 | Phase 4 | Pending |
| TEST-02 | Phase 4 | Pending |

**Cobertura:** 40 requisitos v1; 40 mapeados a fases; 0 aguardam mapeamento no roadmap. Phase 1: 19; Phase 2: 9; Phase 3: 5; Phase 4: 7.
