# odometro Specification

## Purpose

Manter a leitura de odômetro de cada veículo coerente e em ordem cronológica, com correções explícitas.

## Requirements

### Requirement: Leitura originada em manutenção
O histórico de odômetro SHALL aceitar leituras de origem `manutencao`, vinculadas a uma manutenção, submetidas às mesmas regras de sequência e correção das demais origens, sem duplicar a regra.

#### Scenario: Origem identificada
- **WHEN** uma manutenção gera leitura
- **THEN** a leitura tem origem `manutencao`, não aparece como lançamento separado na linha do tempo e entra na sequência de validação de abastecimentos e leituras avulsas

#### Scenario: Abastecimento depois de manutenção
- **GIVEN** manutenção de 28.000 km
- **WHEN** um abastecimento de 27.900 km posterior em data é registrado sem correção
- **THEN** é recusado pelo mesmo conflito de odômetro

#### Scenario: Regressão sem efeito
- **WHEN** abastecimentos e leituras avulsas são registrados após a mudança
- **THEN** o comportamento é idêntico ao da 1.3.1
