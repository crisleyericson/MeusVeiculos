## ADDED Requirements

### Requirement: Registrar despesa e receita pelo botão central
O botão central da tela inicial SHALL oferecer, além das ações existentes, "Registrar despesa" e "Registrar receita", abrindo os formulários para o veículo selecionado e levando à garagem quando não houver veículo.

#### Scenario: Ações disponíveis
- **GIVEN** um veículo selecionado
- **WHEN** a pessoa toca no botão central
- **THEN** vê Abastecer, Registrar manutenção, Registrar despesa, Registrar receita e Atualizar odômetro

#### Scenario: Sem veículo
- **GIVEN** nenhum veículo cadastrado
- **WHEN** a pessoa toca no botão central
- **THEN** é levada à garagem como hoje

### Requirement: Despesas e receitas na linha do tempo
A linha do tempo e o histórico do veículo SHALL exibir despesas e receitas com ícone, sinal, cor e rótulo próprios, filtros "Despesas" e "Receitas" e busca por descrição, categoria, estabelecimento, observação, forma de pagamento e km quando houver. Lançamentos sem km SHALL ser ordenados por data e hora.

#### Scenario: Filtro
- **GIVEN** abastecimentos, manutenções, despesas e receitas
- **WHEN** a pessoa escolhe o filtro "Receitas"
- **THEN** só receitas aparecem, em ordem decrescente de data

#### Scenario: Sem duplicidade da leitura
- **WHEN** existe despesa com leitura vinculada
- **THEN** o odômetro dela não aparece como evento separado

#### Scenario: Resumo mensal inalterado
- **WHEN** há despesas e receitas no mês
- **THEN** o resumo mensal de combustível, distância e consumo permanece como antes e o indicador de gasto continua rotulado como gasto com combustível

### Requirement: Entrada para o histórico financeiro
Detalhes do veículo SHALL oferecer acesso ao histórico financeiro e ao registro de despesa e receita, e Relatórios SHALL levar ao extrato correspondente ao período.

#### Scenario: Acesso
- **WHEN** a pessoa abre os detalhes do veículo
- **THEN** há um acesso ao histórico financeiro do veículo
