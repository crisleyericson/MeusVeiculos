# MeusVeiculos

## What This Is

MeusVeiculos é um aplicativo Flutter de gestão pessoal de veículos para o mercado brasileiro, com interface em português brasileiro e valores em reais. O produto completo centralizará garagem, abastecimentos, despesas, receitas, manutenção, lembretes, indicadores e relatórios; a primeira entrega autorizada concentra-se na fundação local e no módulo Garagem.

A primeira entrega será totalmente funcional offline na plataforma confirmada, com Android como proposta inicial ainda pendente de confirmação, sem login obrigatório, backend, PostgreSQL ou sincronização em nuvem. O armazenamento local deverá ficar atrás de abstrações que permitam adicionar contas, API e sincronização posteriormente, após decisões específicas sobre autenticação, conflitos e persistência remota.

## Evolução aprovada — API e sincronização

A primeira entrega local continua no workstream `default`, com a Fase 04 pendente. Em paralelo, `api-sincronizacao` planeja a evolução oficial: uso inicialmente pessoal, arquitetura multiusuário desde a fundação e possibilidade futura de disponibilização a terceiros. Segurança é prioridade máxima. Esta evolução está aprovada para planejamento; API, contas, sincronização e backup ainda não estão implementados ou validados por esta decisão.

- Backend planejado em `src/api`: .NET 10 Web API, EF Core, PostgreSQL, ASP.NET Core Identity e monólito modular em API, Application, Domain e Infrastructure; Flutter e Drift/SQLite permanecem offline-first.
- Autenticação por e-mail e senha, convite, confirmação de e-mail, recuperação de senha, JWT de curta duração e refresh tokens rotativos, revogáveis e protegidos, com detecção de reutilização; preparar MFA e revogação de sessões por dispositivo.
- Negação por padrão; servidor determina identidade e valida propriedade em cada operação e sincronização; testes negativos entre contas, segurança mobile, isolamento local por conta e preservação protegida das pendências. Avaliar RLS, criptografia local e biometria.
- Escrita local imediata, fila persistente, retentativas controladas, operações idempotentes, sincronização incremental com cursor emitido pelo servidor e identificadores globalmente únicos, preferencialmente UUID v7. Não usar `atualizadoEm` isoladamente como cursor.
- Concorrência otimista com versionamento: resolução automática apenas sem perda ou ambiguidade, conflitos relevantes resolvidos manualmente; preservar odômetro, identidade, placas únicas por proprietário e principal único por usuário.
- Migrar dados locais para a primeira conta somente com confirmação explícita, mapeamento seguro de IDs e relacionamentos, detecção de duplicidade e reconciliação quando já houver dados remotos; operação idempotente, transacional e recuperável, sem sobrescrita automática nem descarte de registros legados incompletos.
- Antes do logout, oferecer sincronização e informar pendências; permitir logout offline preservando-as de forma protegida, com isolamento entre contas e reautenticação apropriada.
- Backups automáticos criptografados fora da VPS, retenção inicial de 7 diários, 4 semanais e 6 mensais e testes periódicos de restauração; separar backup, sincronização e recuperação de conta e considerar privacidade e exclusão.
- HTTPS em ambientes publicados, PostgreSQL sem exposição pública, menor privilégio, secrets fora do código, logs sanitizados, auditoria de segurança e threat modeling; usar OWASP ASVS, API Security Top 10 e MASVS como referências. Security Review é obrigatório em autenticação, autorização, sincronização e dados pessoais; vulnerabilidades altas ou críticas conhecidas devem ser tratadas antes da publicação.
- Não implementar neste momento assinaturas financeiras, planos comerciais, microserviços, compartilhamento de veículos ou gestão de frotas empresariais. Nenhum deploy ou alteração da VPS está autorizado nesta etapa.

As exclusões e restrições abaixo referem-se ao recorte histórico da primeira entrega local, não revogam esta evolução aprovada.

## Core Value

O proprietário consegue cadastrar e controlar seus veículos localmente, sem depender de internet ou conta, com dados persistidos de forma confiável e prontos para sustentar os módulos futuros.

## Requirements

### Validated

- [x] Cadastro e consulta local de veículos, com validação, placas, garagem ativa, detalhes e persistência offline — Fase 02 concluída em 2026-12-15.

### Active

- [ ] O usuário consegue abrir o aplicativo e utilizar a garagem sem autenticação ou conexão com a internet.
- [ ] O usuário consegue cadastrar um veículo com nome/apelido, marca, modelo, ano e odômetro inicial obrigatórios, e placa opcional.
- [ ] O usuário consegue listar e visualizar veículos ativos com resumo rápido.
- [ ] O usuário consegue editar os dados de um veículo.
- [ ] O usuário consegue definir um veículo principal.
- [ ] O usuário consegue inativar um veículo e recuperá-lo posteriormente.
- [ ] O aplicativo persiste os dados localmente e mantém as operações disponíveis offline.
- [ ] A arquitetura separa o armazenamento local por abstração para permitir API e sincronização futuras sem acoplamento da UI.
- [ ] O fluxo inicial sem veículos apresenta estado vazio orientado para o primeiro cadastro.
- [ ] A primeira entrega é validada na plataforma confirmada; Android permanece como proposta inicial pendente de confirmação.

### Out of Scope

- Autenticação, contas e login — a primeira entrega valida o uso pessoal local sem exigir identidade remota.
- Backend, API REST e PostgreSQL — permanecem planejados para evolução, mas não podem bloquear a garagem inicial.
- Sincronização automática ou manual — depende de decisões futuras sobre autenticação, armazenamento remoto e conflitos.
- Abastecimentos, despesas, receitas, manutenção, lembretes, dashboard e relatórios — pertencem às fases posteriores do roadmap oficial.
- Importação e exportação de dados — não são necessárias para validar o primeiro fluxo.
- Compartilhamento familiar, equipes ou frotas — o escopo inicial é individual.
- Dados de exemplo no primeiro acesso — o usuário deve iniciar com uma garagem vazia orientada.

## Context

- `docs/catalogo-funcionalidades-e-requisitos.md` é a fonte oficial do escopo funcional e do roadmap completo do produto; este planejamento não deve criar um roadmap contraditório.
- `docs/arquitetura.md`, `docs/modelo-de-dominio.md` e `docs/convencoes.md` definem a direção arquitetural, o modelo de domínio e as convenções do projeto.
- O produto completo será entregue de forma modular e incremental. A primeira entrega corresponde à validação local da fundação e da Garagem, não ao MVP funcional completo descrito no catálogo.
- O comportamento de inativação com recuperação mantém os dados locais e remove o veículo da lista ativa.
- No primeiro acesso sem veículos, o aplicativo mostra uma tela vazia orientada com ação clara para cadastrar o primeiro veículo.
- Android é o primeiro alvo de validação proposto; a plataforma ainda aguarda confirmação.

## Constraints

- **Plataforma**: Flutter; Android é a plataforma inicial proposta para validação, ainda pendente de confirmação.
- **Localização**: PT-BR e BRL — alinhamento ao mercado brasileiro definido no catálogo oficial.
- **Offline**: cadastro, consulta, edição e inativação devem funcionar sem conectividade — a garagem não pode depender de servidor.
- **Persistência**: local, atrás de uma abstração de repositório — preserva a evolução para API e sincronização futuras.
- **Escopo**: somente fundação local e Garagem nesta entrega — evitar antecipar decisões de autenticação, conflito e nuvem.
- **Idioma de identificadores**: português sem acentuação — conforme `docs/convencoes.md`.
- **Segurança**: não introduzir credenciais ou tokens na primeira entrega — não há autenticação ainda; futuras integrações deverão tratar segurança como gate próprio.

## Key Decisions

| Decision | Rationale | Outcome |
|----------|-----------|---------|
| Primeira entrega local, sem login | Validar o valor da garagem sem complexidade prematura de conta e rede | — Pending |
| Android como plataforma inicial proposta | Concentrar a validação no cenário móvel prioritário, sujeito à confirmação da plataforma | — Pending |
| Identificação essencial com placa opcional | Reduz atrito sem perder os dados necessários para reconhecer o veículo | — Pending |
| Inativação com recuperação | Preserva histórico e evita perda irreversível de dados | — Pending |
| Catálogo funcional como fonte oficial do produto completo | Evita roadmap paralelo ou contraditório | — Pending |

## Evolution

Este documento evolui nas transições de fase e nos limites de milestone.

**Após cada transição de fase**:
1. Requisitos invalidados? → Mover para Fora do escopo com motivo.
2. Requisitos validados? → Mover para Validados com referência à fase.
3. Novos requisitos surgiram? → Adicionar aos Ativos.
4. Decisões a registrar? → Adicionar às Decisões principais.
5. “O que é” ainda está correto? → Atualizar se houver desvio.

**Após cada milestone**:
1. Revisar todas as seções.
2. Verificar se o Core Value continua sendo a prioridade correta.
3. Auditar as exclusões e seus motivos.
4. Atualizar o Contexto com o estado atual.

---
*Last updated: 2026-12-14 after initialization questioning*
