## MODIFIED Requirements

### Requirement: Rótulo do total registrado
O total SHALL ser exibido como "Despesas totais registradas", somando combustível, manutenções e despesas avulsas do período, acompanhado do aviso de que não inclui depreciação, valor do veículo nem lançamentos não registrados. A interface SHALL NOT usar "custo total" nem "custo do veículo" e SHALL NOT afirmar que despesas avulsas não são incluídas.

#### Scenario: Rótulo e aviso
- **WHEN** o total do período é exibido
- **THEN** o texto é "Despesas totais registradas" e há a nota "Não inclui depreciação nem lançamentos não registrados"

### Requirement: Estados vazios e indicadores indisponíveis
Quando faltarem dados, a tela SHALL mostrar o estado vazio ou "indisponível" com o motivo específico e SHALL NOT preencher valores por estimativa, interpolação ou zero.

#### Scenario: Período sem registros
- **WHEN** o período não tem abastecimentos, manutenções, despesas nem receitas
- **THEN** a tela mostra "Sem registros neste período" e oferece mudar o período

#### Scenario: Valor zero não é "indisponível"
- **GIVEN** um período com abastecimentos e nenhuma manutenção nem despesa avulsa
- **WHEN** os gastos com manutenções e despesas avulsas são exibidos
- **THEN** mostram R$ 0,00, distinguindo de indicador indisponível

## ADDED Requirements

### Requirement: Cartões financeiros
A tela de Relatórios SHALL exibir, para o veículo e período escolhidos (ou todos os veículos), cartões de gasto com combustível, manutenção, despesas avulsas, despesas totais registradas, receitas e saldo financeiro, além de custo bruto por km e resultado líquido por km, offline e somente lendo os registros. Receitas, saldo e resultado líquido SHALL aparecer só quando houver receita no período selecionado.

#### Scenario: Usuário com receitas
- **GIVEN** receitas no veículo
- **WHEN** a pessoa abre Relatórios
- **THEN** vê despesas totais, receitas, saldo, custo bruto e resultado líquido por km

#### Scenario: Período sem receitas
- **GIVEN** nenhuma receita no período selecionado
- **WHEN** a pessoa abre Relatórios
- **THEN** vê os cartões de despesas e uma explicação de como registrar receitas, sem cartões de saldo

#### Scenario: Todos os veículos
- **WHEN** o filtro é "todos os veículos"
- **THEN** os totais somam despesas e receitas de todos os veículos ativos da conta

### Requirement: Comparativos dos indicadores financeiros
Despesas totais, despesas avulsas, receitas, saldo, custo bruto e resultado líquido SHALL ser comparados com o período equivalente pela regra existente. A variação percentual SHALL NOT ser calculada quando a referência for zero, indisponível ou, para saldo e resultado líquido, não positiva; nesses casos SHALL exibir o valor anterior e "sem referência".

#### Scenario: Receitas
- **GIVEN** receitas de R$ 1.900,00 na referência e R$ 2.250,00 no período
- **WHEN** o comparativo é exibido
- **THEN** mostra "+18%" com o valor anterior

#### Scenario: Saldo anterior negativo
- **GIVEN** saldo de −R$ 200,00 na referência
- **WHEN** o comparativo do saldo é exibido
- **THEN** mostra o valor anterior e "sem referência", sem percentual

### Requirement: Gráficos de despesas e receitas
Os gráficos SHALL mostrar a evolução mensal de despesas por tipo (combustível, manutenção, avulsas) e de despesas × receitas, com legenda, valores acessíveis por toque, resumo textual e alternativa tabular, sem depender apenas de cor, no tema escuro atual.

#### Scenario: Despesas × receitas
- **WHEN** a pessoa abre a evolução mensal
- **THEN** cada mês mostra as barras de despesas e de receitas com rótulo de valor e o saldo do mês no detalhe

#### Scenario: Acessibilidade
- **WHEN** o leitor de tela foca o gráfico
- **THEN** lê o resumo ("despesas de R$ 1.210,00 e receitas de R$ 2.250,00 em dezembro") e há tabela equivalente
