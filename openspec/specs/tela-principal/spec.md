# tela-principal Specification

## Purpose

Apresentar a linha do tempo do veículo escolhido com abastecimentos, manutenções e odômetro.

## Requirements

### Requirement: Manutenções na linha do tempo
A linha do tempo e o histórico do veículo SHALL exibir manutenções com ícone, cor e rótulo próprios, filtro "Manutenções" e busca por descrição, categoria, tipo, oficina, observação e km.

#### Scenario: Filtro
- **GIVEN** abastecimentos, leituras e manutenções no veículo
- **WHEN** a pessoa escolhe o filtro "Manutenções"
- **THEN** só manutenções aparecem, em ordem decrescente de data

#### Scenario: Busca
- **WHEN** a pessoa busca "oficina do joão"
- **THEN** aparecem as manutenções cuja oficina contém o texto

#### Scenario: Sem duplicidade da leitura
- **WHEN** existe manutenção com leitura vinculada
- **THEN** o odômetro dela não aparece como evento separado

#### Scenario: Resumo mensal inalterado
- **WHEN** há manutenções no mês
- **THEN** o resumo mensal de combustível, distância e consumo permanece como antes e o indicador de gasto é rotulado como gasto com combustível (decisão M4)

### Requirement: Distância mensal com função compartilhada
O resumo mensal do Início SHALL calcular a distância pela mesma função usada nos Relatórios, sem alterar o valor quando não há ajustes de odômetro.

#### Scenario: Sem ajustes
- **GIVEN** leituras sem regressão nem correção
- **WHEN** o resumo mensal é exibido
- **THEN** a distância é a mesma de antes da mudança

#### Scenario: Atalho para Relatórios
- **WHEN** a pessoa toca o atalho de Relatórios no cabeçalho do Início
- **THEN** a tela de Relatórios é aberta e o restante do Início permanece inalterado
