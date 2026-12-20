# Spec Delta

## Purpose

Preservar a experiência local-first ao introduzir identidade, mantendo dados existentes e operações pendentes disponíveis, identificáveis e isolados sem antecipar a sincronização remota.

## ADDED Requirements

### Requirement: Garagem visual dinâmica
A garagem SHALL aplicar a identidade do mockup aos dados fornecidos pelo repositório da identidade atual, preservando as ações existentes e sem dados simulados no aplicativo.

#### Scenario: Lista da garagem
- **WHEN** veículos reais estão disponíveis no escopo atual
- **THEN** a interface apresenta esses veículos e suas ações sem misturar identidades

### Requirement: Identidade estável e escopo de operações
O sistema SHALL identificar a propriedade pelo par issuer e subject OIDC, nunca por email, e SHALL aplicar o escopo em consultas, alterações, exclusões, contagens, escolha de principal e eventuais importações e exportações. A migração SHALL preservar identificadores e relacionamentos e SHALL executar-se de forma transacional e idempotente.

#### Scenario: Mesma placa em contas distintas
- **WHEN** duas contas distintas cadastram a mesma placa
- **THEN** a unicidade é avaliada dentro de cada escopo e os registros permanecem isolados

#### Scenario: Confirmação de dados legados
- **WHEN** uma pessoa confirma explicitamente a vinculação de registros legados
- **THEN** a operação é transacional e idempotente, preservando registros e pendências e sem atribuição automática

### Requirement: Migração conservadora dos dados legados
O aplicativo SHALL preservar os registros locais existentes durante a primeira autenticação e SHALL tornar explícita qualquer decisão de associação desses registros à identidade, sem inventar proprietário ou apagar dados.

#### Scenario: Primeiro login com garagem existente
- **WHEN** uma pessoa autentica em um dispositivo que já possui veículos locais
- **THEN** o aplicativo solicita confirmação explícita para vinculação, mantém a opção de decidir posteriormente e registra o estado sem duplicação

#### Scenario: Migração não resolvida
- **WHEN** não é possível determinar com segurança como associar dados legados
- **THEN** o aplicativo mantém os dados intactos, bloqueia somente operações que exigiriam associação e apresenta uma ação recuperável

### Requirement: Isolamento por identidade
O armazenamento e as consultas locais SHALL impedir que uma identidade veja ou altere dados pertencentes a outra, inclusive após logout, troca de conta ou falha de renovação.

#### Scenario: Troca de conta
- **WHEN** a pessoa encerra a sessão e autentica com outra identidade
- **THEN** a garagem exibida corresponde somente ao escopo local definido para a nova identidade e nenhum dado é misturado

#### Scenario: Sessão expirada offline
- **WHEN** a sessão expira enquanto o dispositivo está offline
- **THEN** dados locais e operações pendentes permanecem preservados, sem serem enviados ou reatribuídos silenciosamente

#### Scenario: Recuperação de pendências após troca de conta
- **WHEN** a conta original retorna após logout ou troca de conta com operações offline pendentes
- **THEN** as pendências continuam vinculadas à conta original, não são exibidas nem executadas no contexto de outra conta e sua recuperação exige reautenticação apropriada

#### Scenario: Validação integrada no dispositivo
- **WHEN** os fluxos de logout, expiração remota, troca e retorno à conta original são exercitados ponta a ponta no dispositivo
- **THEN** dados e pendências permanecem protegidos e preservados sem exclusão ou reatribuição silenciosa

### Requirement: Independência da sincronização
A autenticação SHALL funcionar sem implementar sincronização, upload, download ou resolução de conflitos de veículos nesta mudança.

#### Scenario: Uso offline sem API
- **WHEN** a API está indisponível durante a abertura do aplicativo
- **THEN** o aplicativo mantém o comportamento local permitido e não perde veículos nem operações pendentes
