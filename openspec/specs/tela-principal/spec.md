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

### Requirement: Próximos lembretes na tela inicial (L6)
A tela inicial SHALL exibir um bloco resumido com até 3 lembretes ativos prioritários do veículo selecionado — ordenados por vencidos primeiro, próximos depois e demais por urgência — com ação "Ver todos", mantendo lembretes concluídos no histórico próprio e sem duplicar manutenções na linha do tempo.

#### Scenario: Ordenação por prioridade e limite de três itens
- **GIVEN** um veículo com 5 lembretes ativos (2 vencidos, 2 próximos e 1 em dia)
- **WHEN** a tela inicial é exibida para esse veículo
- **THEN** o bloco mostra os 2 vencidos seguidos pelo lembrete próximo mais urgente (total de 3) e exibe a ação "Ver todos"

#### Scenario: Sem lembretes ativos
- **GIVEN** um veículo sem lembretes ativos (ou apenas com lembretes concluídos)
- **WHEN** a tela inicial é exibida
- **THEN** os lembretes concluídos não aparecem no bloco de próximos nem na linha do tempo, e a pessoa mantém acesso para criar ou ver o histórico de lembretes

#### Scenario: Troca de veículo selecionado
- **WHEN** a pessoa alterna para outro veículo no seletor da tela inicial
- **THEN** o bloco de próximos lembretes é atualizado para mostrar apenas os lembretes ativos do veículo selecionado

#### Scenario: Linha do tempo sem duplicidade
- **GIVEN** um lembrete concluído que possui manutenção vinculada
- **WHEN** a pessoa consulta a linha do tempo da tela inicial
- **THEN** apenas o lançamento de manutenção aparece na linha do tempo, sem duplicar o lembrete concluído
