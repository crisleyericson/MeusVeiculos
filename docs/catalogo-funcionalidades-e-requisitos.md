# Catálogo de funcionalidades, requisitos e roadmap

> Decisão de produto, não engenharia reversa. As classificações e regras de negócio abaixo são **propostas para o novo aplicativo** ("MeusVeiculos"), avaliadas por valor, simplicidade e viabilidade (YAGNI), a partir do que foi confirmado em `docs/analise-app-referencia.md` e de conhecimento geral de domínio (não proprietário). Onde uma regra de cálculo do Drivvo não pôde ser confirmada (ver análise, seção de limitações), a regra aqui proposta usa conhecimento público do domínio (ex.: fórmula de consumo médio), não código extraído.

## 1. Catálogo de funcionalidades

Classificação: **Essencial** (resolve o problema central — controlar custo e manutenção do veículo), **Complementar** (agrega valor, não bloqueia o MVP) ou **Descartada** (não entra, com justificativa).

### 1.1 Essenciais (MVP)

| Funcionalidade | Problema que resolve |
|---|---|
| Cadastro de veículo (múltiplos veículos por usuário) | Sem veículo identificado, nenhum lançamento tem contexto. |
| Registro de abastecimento (litros, valor, odômetro, posto, combustível) | Dado bruto para custo e consumo. |
| Cálculo de consumo médio (km/l) e custo por km, por veículo e por período | É o principal valor percebido do controle de combustível — resolve "quanto meu carro está gastando". |
| Registro de despesas por categoria (seguro, IPVA, estacionamento, multa, etc.) | Visão completa de custo do veículo, além de combustível. |
| Registro de serviços de manutenção (com custo e odômetro) | Histórico de manutenção e previsão de próxima revisão. |
| Lembretes por data e/ou odômetro, com notificação | Evita atraso em manutenção/documentos (principal gatilho de retenção do usuário). |
| Dashboard/relatório básico (custo total, consumo médio, histórico por período) | Sem visualização, os dados lançados não geram decisão. |
| Conta de usuário e autenticação | Necessário para persistir e sincronizar dados do usuário. |
| Operação offline com fila de sincronização | Abastecimento é lançado no posto, frequentemente sem sinal de rede. |

### 1.2 Complementares (pós-MVP, avaliar por demanda real)

| Funcionalidade | Observação |
|---|---|
| Compartilhamento de veículo com outro usuário (colaborador) | **Confirmado fora do MVP** (decisão D1 — utilização pessoal, seção 7.1): sem convites, papéis ou permissões entre proprietários nesta fase. Reavaliar só se o perfil de uso do produto mudar. |
| Transferência de titularidade de veículo entre contas | Caso de uso de venda do veículo; raro, mas evita perda de histórico. |
| Checklist/formulário customizável | Flexibilidade válida, mas sem demanda comprovada no MVP — risco de abstração prematura. |
| Registro de percurso/rota com rastreamento GPS | Útil para uso comercial (motorista de app/frete); não essencial ao controle de custos pessoal. |
| Comparador de combustível flex (ponto de equilíbrio etanol/gasolina) | Cálculo de conhecimento público (ver RN-08); fácil de implementar quando houver 2+ tipos de combustível cadastrados. |
| Backup manual e importação de dados (CSV) | Reduz atrito de migração de outro app; não bloqueia uso do produto novo. |
| Widget de tela inicial | Conveniência, não funcionalidade core. |
| Leitura de odômetro/recibo por OCR | Reduz atrito de digitação; depende de biblioteca de OCR, custo técnico não trivial para o ganho no MVP. |
| Integração com Android Auto (localizar postos) | Nicho; avaliar após validar o core com usuários reais. |
| Registro de receita (uso comercial/autônomo) | Só relevante se o produto mirar motoristas profissionais — **pergunta de produto em aberto (seção 5)**. |

### 1.3 Descartadas (não entram, com justificativa)

| Funcionalidade observada no app de referência | Por que não entra |
|---|---|
| Gamificação (conquistas) | Não resolve o problema central; mecanismo de engajamento, não de gestão de veículo. YAGNI. |
| Preços de postos crowdsourced (rede de contribuição/sugestão) | Exige massa crítica de usuários e moderação de conteúdo; infraestrutura e risco de abuso desproporcionais ao valor no lançamento. |
| Tradução comunitária do app com votação | O produto é mono-idioma (PT-BR, conforme requisito global); não há problema a resolver. |
| "Gravação/replay de viagem" em vídeo | Funcionalidade **não confirmada** na análise (achado NÃO DETERMINADO quanto a envolver câmera real); não há base para replicar algo que não foi comprovado, e mesmo se existisse, não é central ao domínio de custos/manutenção. |
| Planos de assinatura para frota / anúncios | Decisão de modelo de negócio, não funcionalidade de domínio — tratar separadamente se e quando houver modelo de monetização definido (pergunta em aberto). |

## 2. Requisitos funcionais (RF)

| ID | Requisito |
|---|---|
| RF-01 | O sistema deve permitir cadastrar, editar e excluir (soft delete) um ou mais veículos por usuário. |
| RF-02 | O sistema deve permitir registrar abastecimentos com data, odômetro, litros, valor total (ou valor por litro), tipo de combustível e, opcionalmente, posto. |
| RF-03 | O sistema deve calcular consumo médio (km/l ou km/kWh) e custo por km entre dois registros consecutivos de odômetro do mesmo veículo. |
| RF-04 | O sistema deve permitir registrar despesas com categoria, valor, data e observação opcional. |
| RF-05 | O sistema deve permitir registrar serviços de manutenção com tipo, custo, data, odômetro e observação. |
| RF-06 | O sistema deve permitir criar lembretes vinculados a data e/ou odômetro futuro, com notificação ao usuário quando o gatilho for atingido ou estimado. |
| RF-07 | O sistema deve exibir um painel com totais de custo, consumo médio e histórico filtrável por veículo e por período. |
| RF-08 | O sistema deve permitir autenticação do usuário e manter sua sessão de forma seguro. |
| RF-09 | O sistema deve permitir uso offline para **todas** as operações essenciais do MVP (cadastro de veículo, abastecimento, despesa, serviço e lembrete — decisão D3, seção 7.1), enfileirando alterações e sincronizando quando houver conectividade. |
| RF-10 | O sistema não deve permitir que o odômetro de um novo lançamento seja menor que o último odômetro confirmado do veículo, salvo fluxo explícito de correção. |

Requisitos complementares (RF-11+) serão detalhados quando a funcionalidade correspondente for priorizada (ver seção 1.2), evitando especificação prematura de algo que pode não ser construído (YAGNI).

## 3. Requisitos não funcionais (RNF)

| ID | Requisito |
|---|---|
| RNF-01 | Interface, mensagens, notificações e documentação em português brasileiro (ver `docs/convencoes.md`). |
| RNF-02 | Identificadores de código e banco em português sem acentuação (ver `docs/convencoes.md`). |
| RNF-03 | O aplicativo deve funcionar com persistência local completa e sincronizar de forma eventual (offline-first). |
| RNF-04 | Valores monetários devem usar tipo decimal exato (nunca ponto flutuante binário). |
| RNF-05 | Dados sensíveis (credenciais, tokens) nunca aparecem em log. |
| RNF-06 | Toda operação de sincronização deve ser idempotente (reenvio seguro em caso de falha de rede). |
| RNF-07 | O tempo de resposta da API para operações de leitura paginadas deve ser aceitável em conexão móvel 3G/4G (meta a definir em teste de carga). |
| RNF-08 | O sistema deve ter cobertura de testes automatizados para regras de cálculo (consumo, custo, previsão de lembrete). |
| RNF-09 | O backend deve ser auditável (quem alterou o quê e quando) para dados financeiros do usuário. |
| RNF-10 | O aplicativo usa **BRL** como moeda e **pt-BR** como único idioma/localidade no MVP (decisão D2, seção 7.1); formatação de data, número e moeda seguem o padrão brasileiro. Suporte a múltiplos países/moedas/idiomas não é implementado nesta fase. |

## 4. Histórias de usuário (funcionalidades essenciais)

- **US-01** — Como usuário, quero cadastrar meu veículo com placa, marca, modelo e odômetro inicial, para começar a registrar seus custos.
- **US-02** — Como usuário, quero registrar um abastecimento com litros, valor e odômetro, para acompanhar quanto gasto com combustível.
- **US-03** — Como usuário, quero ver o consumo médio do meu veículo entre dois abastecimentos, para saber se ele está rendendo o esperado.
- **US-04** — Como usuário, quero registrar despesas avulsas (seguro, IPVA, multa), para ter o custo total real do veículo, não só combustível.
- **US-05** — Como usuário, quero registrar um serviço de manutenção feito, para ter histórico caso precise mostrar ao mecânico ou para revenda.
- **US-06** — Como usuário, quero criar um lembrete por data ou por quilometragem, para não esquecer a próxima troca de óleo ou vencimento de documento.
- **US-07** — Como usuário, quero receber uma notificação quando um lembrete estiver próximo do vencimento, para agir a tempo.
- **US-08** — Como usuário, quero ver um painel com o total gasto e o consumo médio do período, para entender o custo de manter meu veículo.
- **US-09** — Como usuário, quero continuar lançando abastecimentos sem internet (ex.: dentro de um posto sem sinal), para não perder o registro.

## 5. Regras de negócio (propostas para o novo produto)

- **RN-01** — Um lançamento (abastecimento, despesa, serviço, lembrete) pertence a exatamente um veículo e ao usuário proprietário desse veículo. No MVP, cada veículo tem exatamente um proprietário; não há papéis ou acesso compartilhado entre usuários (decisão D1, seção 7.1).
- **RN-02** — O odômetro de um novo lançamento não pode ser menor que o último odômetro confirmado do mesmo veículo, exceto em um fluxo explícito de correção que registre o motivo.
- **RN-03** — Consumo médio (km/l) = distância percorrida entre dois registros de odômetro cheio ÷ litros abastecidos no intervalo. **Conhecimento público do domínio**, não extraído do app de referência (cuja fórmula exata não foi recuperável — ver limitações da análise).
- **RN-04** — Custo por km = soma de despesas + abastecimentos no período ÷ distância percorrida no período.
- **RN-05** — Um lembrete por data dispara notificação quando a data-alvo for atingida; um lembrete por odômetro dispara quando o odômetro informado pelo usuário atingir ou ultrapassar o alvo; quando ambos os critérios existem no mesmo lembrete, o que for atingido primeiro dispara a notificação.
- **RN-06** — Exclusão de lançamentos usa soft delete (marcação), nunca remoção física, para preservar histórico e permitir sincronização consistente entre dispositivos.
- **RN-07** — Valores monetários são armazenados com moeda e escala explícitas; comparações e somas nunca usam ponto flutuante binário. No MVP, a moeda é sempre BRL (decisão D2, seção 7.1); o campo moeda existe para não travar extensão futura, mas não há seleção de moeda pelo usuário nem conversão de câmbio.
- **RN-08** — (Complementar) Comparador de flex-fuel: o combustível alternativo compensa quando `preço_alternativo / preço_referência < fator_de_equivalência`; o fator padrão de mercado para etanol/gasolina é popularmente ~0,7, mas deve ser configurável, pois depende da eficiência real do veículo — **não deve ser codificado como constante fixa de negócio sem permitir ajuste**.

- **RN-09** — (decisão D3, seção 7.1) Toda operação essencial do MVP criada offline é persistida localmente antes de qualquer tentativa de envio, e aparece confirmada ao usuário na tela do dispositivo imediatamente; a sincronização com o servidor é assíncrona e não bloqueia o uso do app. Detalhamento técnico da fila e da idempotência em `docs/arquitetura.md`, seção 6. **A política exata de resolução de conflito (ex.: qual versão prevalece quando o mesmo lançamento é alterado em dois dispositivos) ainda não foi decidida e não deve ser presumida** — permanece pendente (seção 7.2).

Regras adicionais serão registradas à medida que cada funcionalidade complementar for priorizada — não antecipar regras de algo ainda não decidido (YAGNI).

## 6. Critérios de aceite (funcionalidades essenciais)

- **RF-01 (cadastro de veículo):** dado um usuário autenticado, quando ele cadastra um veículo com placa/identificador e odômetro inicial válidos, então o veículo aparece na lista de veículos do usuário e pode receber lançamentos.
- **RF-02/RF-03 (abastecimento e consumo):** dados dois abastecimentos consecutivos do mesmo veículo com odômetro e litros informados, quando o segundo é registrado, então o sistema exibe o consumo médio do intervalo com 1 casa decimal, sem exigir ação adicional do usuário.
- **RF-06/RF-07 (lembrete e notificação):** dado um lembrete com data-alvo no futuro, quando a data é atingida, então uma notificação é exibida ao usuário em até o intervalo de verificação configurado do agendador.
- **RF-09 (offline):** dado o dispositivo sem conectividade, quando o usuário registra qualquer lançamento essencial do MVP (veículo, abastecimento, despesa, serviço ou lembrete), então o lançamento é salvo localmente e aparece imediatamente na UI com indicador de "pendente de sincronização"; ao reconectar, o lançamento é enviado sem duplicação (decisão D3).
- **RF-10 (odômetro):** dado um veículo com último odômetro confirmado = X, quando o usuário tenta registrar um lançamento com odômetro < X, então o sistema bloqueia o salvamento e solicita confirmação explícita de correção.

## Evolução aprovada — API e segurança

O uso é inicialmente pessoal, com arquitetura multiusuário desde a fundação e isolamento de dados por proprietário; cadastro por convite não significa compartilhamento de veículos. A evolução aprovada inclui API .NET 10 em `src/api`, PostgreSQL, Identity e sincronização offline-first, com segurança prioritária, conforme `.planning/PROJECT.md` e `docs/arquitetura.md`. Esses componentes ainda são planejados, não implementados.

Conflitos usam versionamento e concorrência otimista; resolução automática só sem perda ou ambiguidade e conflitos relevantes exigem resolução manual. A primeira associação de dados locais requer confirmação, reconciliação e preservação de identidade e relacionamentos; logout offline preserva pendências protegidas. Backups são criptografados e externos à VPS, com retenção inicial de 7 diários, 4 semanais e 6 mensais. As perguntas históricas abaixo mantêm rastreabilidade e não reabrem essas decisões. A Fase 04 local segue pendente independentemente da nova frente.

## 7. Decisões e perguntas de produto

### 7.1 Decisões confirmadas pelo usuário

Das 11 perguntas originalmente registradas (lista completa, renumerada, na seção 7.2), as perguntas **1**, **6** e **9** foram respondidas e passam a ser decisões fixas do projeto:

- **D1 — Utilização: pessoal.** Resolve a pergunta original 1 ("uso pessoal ou compartilhamento familiar/equipe desde o MVP?"). Consequência real: o MVP **não** inclui compartilhamento de veículo, convites de compartilhamento, papéis ou permissões entre proprietários; convites para cadastro de conta foram posteriormente aprovados (seção 1.2 acima; `docs/modelo-de-dominio.md`, seções 2.5 e 6, onde a entidade de acesso compartilhado foi removida). Cada veículo tem exatamente um proprietário (RN-01).
- **D2 — Mercado inicial: Brasil.** Resolve a pergunta original 6 ("suporte a múltiplos países/moedas/unidades ou PT-BR/Brasil no MVP?"). Consequência real: BRL como moeda e pt-BR como único idioma/localidade no MVP (RNF-10, RN-07); nenhum suporte multi-país/multi-moeda/multi-idioma é implementado agora.
- **D3 — Funcionamento offline: essencial.** Resolve a pergunta original 9 (quais lançamentos funcionam offline). Consequência real: **todas** as operações essenciais do MVP (cadastro de veículo, abastecimento, despesa, serviço, lembrete) devem funcionar offline — não um subconjunto (RF-09, RN-09; detalhamento em `docs/arquitetura.md`, seção 6). A política de conflitos foi posteriormente definida na seção “Evolução aprovada”; detalhes de apresentação e classificação ainda dependem de planejamento.

### 7.2 Perguntas que continuam pendentes

Numeração original preservada para rastreabilidade. Os números 1, 6 e 9 não aparecem aqui porque foram respondidos (seção 7.1); os demais seguem em aberto, sem resposta presumida:

2. Registro de receita (uso comercial/autônomo) entra no escopo inicial, ou o público-alvo é só motorista pessoal?
3. Haverá modelo de monetização (assinatura, anúncios, gratuito) definido já para o MVP, ou isso fica para depois do core funcional?
4. **Atualizada:** PostgreSQL foi aprovado para persistência remota; SQLite permanece local. Não foi decidida exclusividade para alternativas futuras.
5. Login social (Google/Apple) entra no MVP ou só e-mail/senha?
7. Anexos de recibos/documentos (fotos) entram no MVP ou ficam para uma fase posterior?
8. Existe meta de prazo ou de plataforma (Android/iOS/ambos) para o MVP que deva orientar o corte de escopo?
10. Notificações de lembrete serão push (servidor) ou locais (agendadas no próprio dispositivo) no MVP?
11. Relatórios em PDF/CSV exportável entram no MVP ou ficam para uma fase posterior?

**Decisão posterior sobre conflitos:** concorrência otimista com versões, resolução automática somente sem perda ou ambiguidade e resolução manual para conflitos relevantes; última gravação não vence simplesmente. Detalhes específicos por entidade e apresentação permanecem a planejar. Ver `docs/arquitetura.md`, seção 6.

## 8. Roadmap inicial (fonte única e detalhada)

Este catálogo é a fonte única do roadmap detalhado. Os demais documentos apenas o referenciam. Cada módulo segue Plan → Execute → gates de qualidade; nenhum módulo além do autorizado começa sem autorização explícita.

### 0 Fundação técnica
- **Dependências:** nenhuma.
- **Bloqueios:** responder as pendências da seção 7.2; confirmar monorepo, CI/CD, contrato OpenAPI, plataforma/prazo e política de conflitos offline. PostgreSQL remoto foi aprovado; o dispositivo mantém SQLite (D4).
- **Conclusão:** estrutura e pipeline funcionando, ambientes e observabilidade mínima disponíveis, contrato inicial validado e decisões bloqueadoras registradas.

### 1 Garagem
- **Dependências:** 0 Fundação técnica.
- **Bloqueios:** nenhum adicional; preserva D1 (uso pessoal), D2 (Brasil/BRL/pt-BR) e D3 (offline essencial).
- **Conclusão:** autenticação e CRUD de veículos com soft delete, persistência local, sincronização idempotente e validação dos fluxos online/offline.

### 2 Abastecimentos
- **Dependências:** 1 Garagem.
- **Bloqueios:** nenhum adicional.
- **Conclusão:** registrar, editar e listar abastecimentos; validar odômetro; calcular km/l e custo/km conforme RN-03/RN-04; operar offline e sincronizar sem duplicação; cobrir cálculos com testes.

### 3 Gestão financeira
- **Dependências:** 1 Garagem; 2 é recomendada para a consolidação completa, mas não é obrigatória para iniciar.
- **Bloqueios:** nenhum adicional.
- **Conclusão:** registrar despesas e serviços por categoria, valor, data e odômetro; consultar por período; consolidar custos; operar offline e sincronizar.

### 4 Manutenção
- **Dependências:** 1 Garagem.
- **Bloqueios:** nenhum adicional.
- **Conclusão:** registrar histórico de serviços de manutenção, custos, odômetro e observações; consultar histórico por veículo; validar odômetro e sincronização offline.

### 5 Lembretes
- **Dependências:** 1 Garagem e 4 Manutenção.
- **Bloqueios:** decisão 10 — notificações push ou locais; política de conflitos offline derivada de D3.
- **Conclusão:** criar lembretes por data e/ou odômetro, listar pendências, concluir e notificar no gatilho definido; funcionar offline; testar previsão e agendamento.

### 6 Dashboard
- **Dependências:** 2 Abastecimentos, 3 Gestão financeira, 4 Manutenção e 5 Lembretes.
- **Bloqueios:** nenhum adicional.
- **Conclusão:** exibir totais de custo, consumo médio, histórico e próximos lembretes com filtros por veículo/período; manter consistência com dados locais e sincronizados; validar layout responsivo.

### 7 Relatórios
- **Dependências:** 2 Abastecimentos, 3 Gestão financeira e 6 Dashboard.
- **Bloqueios:** decisão 11 — PDF/CSV exportável entra no MVP ou fica para depois.
- **Conclusão:** gerar consultas de consumo e custos por período/categoria/veículo e, se priorizado, exportar arquivo legível e consistente; registrar adiamento explicitamente se não priorizado.

### 8 Recursos complementares
- **Dependências:** módulos 1–7.
- **Bloqueios:** decisões sobre anexos (7), login social (5), monetização (3), receita comercial (2) e demais pendências aplicáveis da seção 7.2. Compartilhamento permanece fora do escopo enquanto D1 vigorar.
- **Conclusão:** implementar somente complementos priorizados (por exemplo anexos, importação/exportação, flex-fuel ou melhorias de UX), cada um com decisão registrada, testes, segurança e critério de aceite próprio.

### 9 Consolidação
- **Dependências:** módulos 0–8 concluídos conforme decisões registradas.
- **Bloqueios:** nenhuma pendência de produto aberta que afete o lançamento; exclusividade PostgreSQL continua pendente até decisão explícita.
- **Conclusão:** suíte unitária, integração e E2E passa; cenários offline/online e sincronização são validados; metas de desempenho e segurança atendidas; documentação de deploy/runbooks concluída; release candidate validado em staging/HML.

**Referências:** requisitos, decisões D1–D4, perguntas pendentes e critérios transversais permanecem nas seções anteriores deste catálogo.
