## ADDED Requirements

### Requirement: Formato 2 compatível
O backup SHALL incluir os novos dados e a restauração SHALL aceitar arquivos do formato 1 sem apagar o que eles não conhecem.

#### Scenario: Arquivo da 1.1.0
- **GIVEN** um backup no formato 1
- **WHEN** ele é restaurado com substituição
- **THEN** combustíveis, leituras e abastecimentos existentes permanecem
