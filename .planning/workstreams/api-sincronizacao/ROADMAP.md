# Roadmap: MeusVeiculos

## v1.0 — API e sincronização

**Estado: roadmap v1.0 aprovado pelo usuário em 2026-12-17.** Este roadmap organiza o planejamento do workstream `api-sincronizacao`; sua aprovação não aprova planos nem autoriza implementação, deploy, publicação ou alterações na VPS. A Fase 04 do workstream `default` permanece independente e sujeita aos próprios gates. A pesquisa histórica em `.planning/research` refere-se à Garagem e não constitui pesquisa da API. Discuss, pesquisa específica quando aplicável, plano e Plan-Check independente precedem a implementação de cada fase.

O aplicativo local existente e a Garagem são capacidades existentes; a API, identidade remota, sincronização, migração e backup aqui descritos são planejados, não declarados implementados. Segurança e isolamento multiusuário são requisitos desde a fundação, inclusive para qualquer capacidade de fases posteriores. O objetivo v1.0 não inclui módulos futuros, compartilhamento, frotas, planos comerciais, MFA ou biometria funcionais.

## Phases

- [ ] **Phase 1: Fundação segura e identidade** - Execução local da API, uso offline e acesso autenticado com isolamento desde a fundação.
- [ ] **Phase 2: Sincronização e conflitos** - Troca incremental, idempotente e isolada, com concorrência e preservação das regras de Garagem.
- [ ] **Phase 3: Associação inicial e troca de conta** - Migração confirmada e recuperável e preservação de pendências no logout e na troca de conta.
- [ ] **Phase 4: Recuperação, privacidade e verificação integrada** - Backup e restauração, política de privacidade aprovada e validação integrada do percurso v1.0.

## Phase Details

### Phase 1: Fundação segura e identidade
**Goal**: A pessoa mantém o uso local offline e pode acessar uma fundação de API multiusuário segura, com identidade, sessões e proteção por proprietário desde o início.
**Depends on**: Nothing
**Requirements**: FUND-01, FUND-02, FUND-03, FUND-04, FUND-05, GAR-01, AUTH-01, AUTH-02, AUTH-03, AUTH-04, AUTH-05, AUTH-06, ISOL-01, ISOL-02, SECU-01, SECU-02, SECU-03, SECU-04, PRIV-02
**Success Criteria** (what must be TRUE):
  1. Desenvolvedor executa e testa localmente a API em `src/api` com a arquitetura e tecnologias aprovadas, inicia API e PostgreSQL com Docker Compose e verifica a comunicação; o contrato OpenAPI permite gerar modelos Flutter sem expor entidades EF. A Garagem continua permitindo criar, consultar e alterar dados localmente sem rede ou autenticação inicial, com escrita imediata e IDs globalmente únicos preserváveis ou mapeáveis.
  2. Pessoa convidada cria conta e confirma e-mail, recupera senha e usa sessão com tokens protegidos, rotação e revogação; reuso de refresh token é detectado, revoga as credenciais afetadas e não recupera acesso, e sessões identificadas por dispositivo podem ser revogadas. A preparação para MFA não é apresentada como MFA funcional.
  3. Proprietário autenticado cadastra, consulta, edita, define como principal, inativa e recupera veículos pela API, preservando regras de Garagem; consultas e alterações negam por padrão e verificam propriedade usando identidade autenticada. Dados locais e credenciais de uma conta não são acessíveis a outra, e a recuperação exige reautenticação apropriada. O mesmo contrato de isolamento cobre operações de sincronização quando introduzidas.
  4. Entradas inválidas são rejeitadas sem mutação; limites aprovados de requisições são verificáveis, eventos de segurança são auditáveis sem exposição indevida, e configuração mantém secrets fora do código e menor privilégio, com requisitos de HTTPS e banco não exposto para ambientes publicados sem efetuar deploy.
  5. A avaliação de RLS, criptografia local e biometria está registrada sem afirmar que biometria operacional foi entregue.
**Plans**: TBD
**UI hint**: yes

### Phase 2: Sincronização e conflitos
**Goal**: A pessoa sincroniza alterações da Garagem entre dispositivo e servidor sem perda silenciosa, acesso entre contas ou resolução destrutiva de conflitos.
**Depends on**: Phase 1
**Requirements**: SYNC-01, SYNC-02, SYNC-03, SYNC-04, SYNC-05, SYNC-06, SYNC-07, SYNC-08, ISOL-03
**Limite da fase**: Validação e uso da sincronização restritos a dados de teste ou contas já associadas sem dados locais preexistentes. Nenhuma associação ou sincronização de dados locais preexistentes ocorre antes da confirmação explícita e reconciliação previstas na Phase 3.
**Success Criteria** (what must be TRUE):
  1. Alterações offline permanecem em fila persistente após reinício e são retomadas na reconexão com retentativas controladas; repetir operação, inclusive após resposta perdida, produz um único efeito.
  2. Alterações remotas são obtidas incrementalmente por cursor controlado pelo servidor, retomando sem perda ou acesso a dados de outra conta; testes negativos com duas contas cobrem leitura, alteração, sincronização e manipulação de IDs.
  3. Versões detectam concorrência otimista sem simplesmente aceitar a última gravação; somente alterações sem perda ou ambiguidade são mescladas automaticamente, e conflitos relevantes ficam disponíveis para resolução manual sem descarte silencioso.
  4. Testes de sincronização e resolução demonstram preservação de identidade, odômetro, placa única por proprietário e veículo principal único por usuário.
  5. Ao autenticar-se em outro dispositivo, o proprietário recupera seus dados sincronizados para uso local sem acessar outra conta; o aplicativo indica visualmente os estados pendente, concluída e erro conforme os resultados efetivos.
**Plans**: TBD
**UI hint**: yes

### Phase 3: Associação inicial e troca de conta
**Goal**: A pessoa associa seus dados locais à primeira conta com controle e recuperação, e pode sair ou trocar de conta sem perda ou exposição de pendências.
**Depends on**: Phase 2
**Requirements**: MIGR-01, MIGR-02, MIGR-03, SESS-01, SESS-02
**Success Criteria** (what must be TRUE):
  1. Antes da associação inicial, a pessoa recebe informações suficientes e confirma explicitamente; cancelar mantém os dados locais intactos.
  2. A associação mapeia IDs e relacionamentos, detecta possíveis duplicidades e apresenta reconciliação quando existem dados remotos, sem sobrescrita automática; repetição ou interrupção é recuperável, idempotente e transacional, preservando também registros legados incompletos.
  3. Antes do logout, a pessoa é informada das operações pendentes e pode optar por sincronizar; mesmo offline, consegue sair sem descarte silencioso.
  4. Após troca de conta, pendências protegidas da conta original não ficam acessíveis à outra conta e podem ser recuperadas mediante reautenticação apropriada.
**Plans**: TBD
**UI hint**: yes

### Phase 4: Recuperação, privacidade e verificação integrada
**Goal**: A pessoa dispõe de recuperação testada e tratamento de dados conforme política aprovada, e o percurso completo é verificável localmente antes de qualquer publicação futura.
**Depends on**: Phase 3
**Requirements**: SECU-05, PRIV-01, BACK-01, BACK-02, BACK-03, TEST-01, TEST-02
**Success Criteria** (what must be TRUE):
  1. Backups automáticos criptografados são armazenados fora da VPS, com retenção verificável de 7 diários, 4 semanais e 6 mensais; procedimento de restauração executável e testes periódicos identificam falhas sem expor secrets, distinguindo backup e restauração de sincronização e recuperação de conta.
  2. A política de privacidade aprovada orienta minimização, exportação e exclusão de dados e seu tratamento em backups; testes verificam a política, sem pressupor suas regras ainda não decididas.
  3. Testes reproduzíveis em ambiente local percorrem uso offline, autenticação, associação confirmada, reconexão, conflito e resolução manual, logout offline e recuperação segura de pendências; cobrem também isolamento, idempotência, cursor, falha de migração e restauração.
  4. Threat modeling e Security Review cobrem autenticação, autorização, sincronização e dados pessoais; achados altos ou críticos conhecidos são tratados antes de eventual publicação. Reviews aplicáveis são executados nas respectivas fases, não adiados como substituição de seus gates.
**Plans**: TBD

## Pendências e limites

As decisões abaixo devem ser tratadas no Discuss/Research/Plan da fase afetada; não são defaults nem motivo para reabrir decisões aprovadas sem evidência técnica relevante.

- **Phase 1:** detalhes ainda não definidos de senha, confirmação e recuperação, inclusive validade dos respectivos tokens; duração dos tokens de sessão e política de reautenticação; limites e janelas de requisições, retenção de auditoria e resposta a incidentes; tecnologia de proteção local e avaliação de RLS, criptografia local e biometria. As decisões registradas em AUTH-01 a AUTH-05 sobre convites, sessões e e-mail não devem ser reabertas sem evidência técnica relevante.
- **Phase 2:** contrato de sincronização e retentativas, expiração e recuperação de cursor e critérios objetivos para classificar e apresentar conflitos sem perda ou ambiguidade.
- **Phase 3:** experiência de reconciliação, tratamento de duplicidades e registros incompletos, limites transacionais e recuperação de interrupções.
- **Phase 4:** destino externo e chaves de backup, horários, periodicidade de testes de restauração, exclusão em backups e política de privacidade, exportação, exclusão, retenção e obrigações legais; plataforma e ambiente dos testes integrados. A retenção 7/4/6 já está aprovada.

**Bloqueios para implementação:** decisões não resolvidas bloqueiam somente os comportamentos que dependem delas; este roadmap não afirma que já foram decididas. O roadmap foi aprovado, mas os gates de planejamento aplicáveis e a aprovação do planejamento pelo usuário são necessários antes da implementação. A Fase 04 do `default` não bloqueia planejamento independente da API; eventual dependência real para testes integrados deve ser comprovada e tratada no plano da fase afetada.

## Cobertura

40 de 40 requisitos v1 mapeados exatamente uma vez nos campos Requirements e reconciliados com `REQUIREMENTS.md`: Phase 1 (19), Phase 2 (9), Phase 3 (5), Phase 4 (7).

## Progress

| Phase | Plans Complete | Status | Completed |
|-------|----------------|--------|-----------|
| 1. Fundação segura e identidade | 0/TBD | Planejamento pendente | - |
| 2. Sincronização e conflitos | 0/TBD | Planejamento pendente | - |
| 3. Associação inicial e troca de conta | 0/TBD | Planejamento pendente | - |
| 4. Recuperação, privacidade e verificação integrada | 0/TBD | Planejamento pendente | - |
