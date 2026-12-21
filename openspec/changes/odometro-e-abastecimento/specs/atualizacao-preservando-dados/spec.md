## ADDED Requirements

### Requirement: Migração para o schema 4
A migração SHALL preservar os dados dos schemas 2 e 3 e criar a leitura inicial a partir do odômetro inicial.

#### Scenario: Atualização da 1.1.0
- **GIVEN** veículos ativos e inativos no schema 3
- **WHEN** o app atualizado abre o banco
- **THEN** todos os valores são mantidos e cada odômetro inicial vira uma leitura
