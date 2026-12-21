## ADDED Requirements

### Requirement: Tipo, combustíveis e capacidade (GAR-06)
O veículo SHALL ter tipo (carro ou motocicleta), um ou mais combustíveis compatíveis e capacidade opcional, sem presumir valores em veículos já cadastrados.

#### Scenario: Veículo anterior
- **GIVEN** um veículo cadastrado na 1.1.0
- **WHEN** a pessoa lança o primeiro abastecimento
- **THEN** o tipo e os combustíveis são pedidos antes
