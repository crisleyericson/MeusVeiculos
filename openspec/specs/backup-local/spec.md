# backup-local Specification

## Purpose
Guardar e recuperar os veículos em um arquivo escolhido pela pessoa, sem rede.

## Requirements

### Requirement: Exportar a garagem (BKP-01)
O aplicativo SHALL gravar, em um arquivo escolhido pela pessoa, todos os veículos ativos e inativos da garagem aberta, sem rede.

#### Scenario: Exportação concluída
- **WHEN** a pessoa exporta e escolhe o destino
- **THEN** o arquivo é gravado e a quantidade de veículos é informada

#### Scenario: Exportação cancelada
- **WHEN** a pessoa fecha o seletor sem escolher
- **THEN** nada é alterado e nenhum sucesso é informado

#### Scenario: Isolamento
- **WHEN** a garagem aberta é exportada
- **THEN** o arquivo não contém veículos de outro escopo nem identificadores de conta

### Requirement: Restaurar com segurança
A restauração SHALL validar o arquivo inteiro, mostrar um resumo, pedir confirmação, gravar de forma transacional e nunca apagar veículos.

#### Scenario: Ida e volta
- **GIVEN** um backup de uma garagem
- **WHEN** ele é restaurado em uma instalação vazia
- **THEN** os veículos voltam com os mesmos valores

#### Scenario: Arquivo inválido ou de versão futura
- **WHEN** o arquivo não é um backup válido ou tem versão maior que a suportada
- **THEN** nada é gravado e a pessoa é informada

#### Scenario: Veículo já existente
- **WHEN** o arquivo contém um veículo que já existe na garagem
- **THEN** ele é mantido como está, salvo se a pessoa escolher substituir

#### Scenario: Conflito
- **WHEN** um registro teria placa repetida ou pertence a outro escopo
- **THEN** ele é ignorado e contado no resumo, e nenhum registro existente é alterado por isso
