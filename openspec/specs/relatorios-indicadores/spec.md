# relatorios-indicadores Specification

## Purpose

Oferecer uma tela somente leitura de relatórios por veículo e período, com indicadores, comparativos e gráficos acessíveis, sem alterar registros.

## Requirements

### Requirement: Tela de relatórios
O aplicativo SHALL oferecer uma tela dedicada de Relatórios, acessível por um ponto de entrada único, que funciona offline e somente lê os registros existentes.

#### Scenario: Abertura padrão
- **GIVEN** pelo menos um veículo ativo
- **WHEN** a pessoa abre Relatórios
- **THEN** a tela mostra o veículo principal e o mês atual

#### Scenario: Sem veículos
- **GIVEN** nenhum veículo ativo
- **WHEN** a pessoa abre Relatórios
- **THEN** a tela explica que é preciso cadastrar um veículo e não mostra indicadores

#### Scenario: Somente leitura
- **WHEN** qualquer indicador é calculado ou exibido
- **THEN** nenhum registro, schema ou arquivo de backup é criado ou alterado

### Requirement: Filtro de veículo
O filtro SHALL permitir escolher um veículo ativo; a opção "Todos os veículos" SHALL existir apenas para gastos e distribuição, e os demais indicadores SHALL ser exibidos como indisponíveis com o motivo "selecione um veículo".

#### Scenario: Troca de veículo
- **WHEN** a pessoa escolhe outro veículo
- **THEN** todos os indicadores e gráficos passam a refletir somente o veículo escolhido

#### Scenario: Todos os veículos
- **WHEN** "Todos os veículos" é escolhido
- **THEN** gastos e distribuição somam os veículos ativos e consumo, odômetro e custo por km ficam indisponíveis

### Requirement: Filtro de período
O filtro SHALL oferecer Mensal, Anual, Personalizado e Todo o histórico; os limites SHALL ser dias inclusivos no fuso local.

#### Scenario: Navegar por mês e ano
- **WHEN** a pessoa avança ou recua o mês ou o ano
- **THEN** os indicadores são recalculados para o período escolhido

#### Scenario: Período personalizado inválido
- **WHEN** a data final é anterior à inicial
- **THEN** a seleção é recusada com mensagem e o período anterior é mantido

#### Scenario: Registro no último dia
- **GIVEN** um abastecimento às 23:50 do último dia do período
- **WHEN** o período é exibido
- **THEN** o abastecimento entra nesse período e não no seguinte

### Requirement: Rótulo do total registrado
O total SHALL ser exibido como "Despesas totais registradas", somando combustível, manutenções e despesas avulsas do período, acompanhado do aviso de que não inclui depreciação, valor do veículo nem lançamentos não registrados. A interface SHALL NOT usar "custo total" nem "custo do veículo" e SHALL NOT afirmar que despesas avulsas não são incluídas.

#### Scenario: Rótulo e aviso
- **WHEN** o total do período é exibido
- **THEN** o texto é "Despesas totais registradas" e há a nota "Não inclui depreciação nem lançamentos não registrados"

### Requirement: Comparativo por período equivalente
Cada indicador comparável SHALL ser comparado com um período realmente equivalente, inclusive quando o período atual está em andamento, e SHALL exibir o valor anterior e a variação percentual com texto e seta, sem depender apenas de cor. A variação percentual SHALL NOT ser calculada quando a referência for zero ou indisponível.

#### Scenario: Mês em andamento
- **GIVEN** hoje é dia 22 e o mês atual está em andamento
- **WHEN** o comparativo é exibido
- **THEN** o período de referência é do dia 1 ao dia 22 do mês anterior (limitado ao último dia desse mês)

#### Scenario: Ano em andamento
- **GIVEN** hoje é 22/12
- **WHEN** o comparativo anual é exibido
- **THEN** a referência é 01/01 a 22/12 do ano anterior

#### Scenario: Comparação disponível
- **GIVEN** gastos de R$ 500,00 na referência e R$ 600,00 no período
- **WHEN** o comparativo é exibido
- **THEN** mostra "+20%" com o valor anterior

#### Scenario: Referência zero
- **GIVEN** gastos de R$ 0,00 na referência
- **WHEN** o comparativo é exibido
- **THEN** mostra "sem referência" e nenhuma variação percentual

#### Scenario: Todo o histórico
- **WHEN** o período é "Todo o histórico"
- **THEN** não há comparativo

### Requirement: Gráficos interativos e legíveis
Os gráficos SHALL exibir valor e data ao toque, ter resumo textual e acesso aos valores em lista, usar marcadores distintos além da cor e manter alvos de toque de pelo menos 48 dp.

#### Scenario: Toque em um ponto
- **WHEN** a pessoa toca um ponto da evolução do consumo
- **THEN** são exibidos km/L, data e o abastecimento de origem

#### Scenario: Dados insuficientes para o gráfico
- **GIVEN** menos de dois pontos
- **WHEN** o gráfico seria desenhado
- **THEN** é exibido o estado indisponível com o motivo, sem linha ou eixo vazios

### Requirement: Estados vazios e indicadores indisponíveis
Quando faltarem dados, a tela SHALL mostrar o estado vazio ou "indisponível" com o motivo específico e SHALL NOT preencher valores por estimativa, interpolação ou zero.

#### Scenario: Período sem registros
- **WHEN** o período não tem abastecimentos, manutenções, despesas nem receitas
- **THEN** a tela mostra "Sem registros neste período" e oferece mudar o período

#### Scenario: Valor zero não é "indisponível"
- **GIVEN** um período com abastecimentos e nenhuma manutenção nem despesa avulsa
- **WHEN** os gastos com manutenções e despesas avulsas são exibidos
- **THEN** mostram R$ 0,00, distinguindo de indicador indisponível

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
