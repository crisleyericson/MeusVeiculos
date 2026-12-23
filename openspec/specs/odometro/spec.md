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

### Requirement: Leitura originada em despesa
Uma despesa com odômetro informado SHALL gerar uma leitura de odômetro vinculada (`origem = despesa`), regida pelas mesmas regras de sequência, retroatividade, conflito e correção explícita das leituras de abastecimento e manutenção, e exibida apenas pelo lançamento de origem. Despesa sem odômetro e receita SHALL NOT gerar leitura.

#### Scenario: Leitura vinculada
- **GIVEN** última leitura de 27.664 km
- **WHEN** a pessoa registra despesa com 27.900 km
- **THEN** a leitura de 27.900 km passa a ser a última e não aparece como evento próprio

#### Scenario: Retroativo coerente
- **GIVEN** leituras de 27.000 km (10/12) e 27.600 km (20/12)
- **WHEN** a despesa com 27.300 km em 15/12 é registrada
- **THEN** é aceita sem correção

#### Scenario: Receita
- **WHEN** uma receita é registrada, editada ou excluída
- **THEN** nenhuma leitura é criada, alterada ou removida
