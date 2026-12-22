## ADDED Requirements

### Requirement: Distância mensal com função compartilhada
O resumo mensal do Início SHALL calcular a distância pela mesma função usada nos Relatórios, sem alterar o valor quando não há ajustes de odômetro.

#### Scenario: Sem ajustes
- **GIVEN** leituras sem regressão nem correção
- **WHEN** o resumo mensal é exibido
- **THEN** a distância é a mesma de antes da mudança

#### Scenario: Atalho para Relatórios
- **WHEN** a pessoa toca o atalho de Relatórios no cabeçalho do Início
- **THEN** a tela de Relatórios é aberta e o restante do Início permanece inalterado
