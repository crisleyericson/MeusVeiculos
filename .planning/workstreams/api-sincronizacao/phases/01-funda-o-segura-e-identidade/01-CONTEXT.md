# Fase 01: Fundação segura e identidade — Contexto

**Workstream:** api-sincronizacao  
**Data:** 2026-12-17  
**Estado:** decisões explícitas registradas para pesquisa e planejamento; não autoriza implementação.

<domain>
## Phase Boundary

Fundação local da API multiusuário, identidade, sessões, autorização por proprietário e operações remotas de Garagem, sem prejudicar o uso local offline. O roadmap de quatro fases foi aprovado pelo usuário para planejamento. A Fase 04 do workstream `default` permanece independente. A sincronização efetiva, a associação de registros locais preexistentes e a implementação integral de backup e restauração pertencem às fases posteriores previstas no roadmap.

</domain>

<decisions>
## Decisions

### Convites e identidade

- **D-01:** Emissão de convites por operação administrativa protegida; cadastro público desabilitado. Prever criação segura do primeiro administrador.
- **D-02:** Convite vinculado ao e-mail do destinatário, com token criptograficamente seguro e de uso único, expiração de 48 horas e possibilidade de revogação. Auditar emissão e utilização.
- **D-03:** Confirmação de conta e recuperação de senha usam tokens de validade limitada e uso único; prevenir enumeração de contas e abuso dos endpoints. A duração específica ainda não foi decidida.

### Sessões e e-mail

- **D-04:** Reuso de refresh token rotacionado revoga toda a família da sessão afetada, exige nova autenticação no dispositivo afetado e preserva as demais sessões independentes. Registrar o incidente de segurança e notificar o usuário por e-mail.
- **D-05:** O titular pode encerrar todas as sessões; redefinição de senha revoga todas as sessões. Tratar concorrência na renovação dos tokens.
- **D-06:** Preservar dados e operações offline pendentes de forma protegida, inclusive quando houver necessidade de reautenticação; não expor pendências entre contas.
- **D-07:** Provedor de e-mail configurável por abstração; suporte inicial a SMTP autenticado com TLS e caixa de testes local Mailpit via Docker Compose. Impedir envio acidental de e-mails reais durante testes; credenciais exclusivamente em configuração segura.

### Segurança e dados

- **D-08:** Arquitetura multiusuário e segurança desde a fundação: autenticação, negação por padrão e autorização por proprietário dos recursos; incluir testes de isolamento entre usuários.
- **D-09:** Identificadores globalmente únicos; unicidade de placa e de veículo principal por usuário. Modelagem preparada para sincronização incremental e controle de concorrência, compatível com os registros legados Flutter.
- **D-10:** Planejar estratégias de backup e recuperação desde a fundação, ainda que a implementação integral esteja na fase 4. Não usar dados pessoais reais no servidor antes das proteções e mecanismos de recuperação necessários.
- **D-11:** Preservar o funcionamento offline e a independência entre workstreams; evitar overengineering e dependências desnecessárias. Sem deploy ou alterações na VPS.

</decisions>

<deferred>
## Deferred Ideas

Não antecipar a sincronização funcional da fase 2, a associação inicial e troca de conta da fase 3 nem a implementação integral de backup e recuperação da fase 4. Não incluir módulos futuros, compartilhamento, frotas, planos comerciais, MFA ou biometria funcionais neste milestone.

</deferred>

## Decisões ainda abertas

- Durações específicas dos tokens de acesso, refresh, confirmação e recuperação; requisitos de senha e detalhes de aceite do convite não estabelecidos acima.
- Política e critérios de reautenticação; limites e janelas de requisições; retenção de auditoria e resposta a incidentes além do já decidido.
- Mecanismo concreto e operação segura de bootstrap do primeiro administrador; proteção local e avaliação de RLS, criptografia local e biometria.
- Detalhes de UX e contratos não especificados, inclusive identificação de dispositivo e apresentação de sessões, sem presumir escolhas.
- Condições concretas que comprovam as proteções e a recuperação necessárias antes do uso de dados pessoais reais; destino e chaves de backup e demais decisões próprias da fase 4.

Estas questões não substituem decisões já aprovadas e devem ser escaladas ao usuário quando exigirem política ou comportamento funcional não especificado.

## Referências canônicas

- `.planning/PROJECT.md` — evolução aprovada e limites do projeto.
- `.planning/workstreams/api-sincronizacao/ROADMAP.md` — objetivo, requisitos e fronteiras das quatro fases aprovadas para planejamento.
- `.planning/workstreams/api-sincronizacao/REQUIREMENTS.md` — requisitos v1 e rastreabilidade reconciliada.
- `docs/arquitetura.md` — arquitetura aprovada e restrições.
- `docs/modelo-de-dominio.md` e `docs/convencoes.md` — domínio e convenções a consultar no planejamento.

## Contexto de código e pesquisa

O projeto registra Flutter em `src/mobile`, persistência Drift/SQLite e Garagem existente; a API em `src/api` é planejada, não presumida implementada. A pesquisa preparatória eventualmente disponível é insumo informal, não uma validação independente nem decisão aprovada; a pesquisa histórica em `.planning/research` refere-se à Garagem, não à API. Pesquisa específica e verificação independente do plano permanecem necessárias conforme o workflow aplicável.
