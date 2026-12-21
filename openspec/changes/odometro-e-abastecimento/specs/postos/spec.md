## ADDED Requirements

### Requirement: Cadastrar e selecionar postos (ABA-04)
O aplicativo SHALL permitir cadastrar postos com nome único e selecioná-los, opcionalmente, no abastecimento.

#### Scenario: Nome repetido
- **GIVEN** um posto "Posto Central"
- **WHEN** a pessoa cadastra "posto central"
- **THEN** o cadastro é recusado e o existente é oferecido
