# indicadores-calculo Specification

## Purpose

Definir as regras de cálculo compartilhadas pelo Início e pelos Relatórios: distância percorrida com ajustes de odômetro, consumo entre tanques cheios, custo por km e consumos atípicos.

## Requirements

### Requirement: Consumo reutiliza a regra existente
O consumo SHALL ser calculado exclusivamente por `intervalosDeConsumo` e `ResumoConsumo` (tanque cheio a tanque cheio), considerando no período os intervalos cujo tanque cheio de fechamento cai nele, sem reimplementar a fórmula. A média SHALL ser Σ distância ÷ Σ litros.

#### Scenario: Mesmo valor do Início
- **GIVEN** os mesmos intervalos no mês
- **WHEN** o consumo médio do mês é exibido em Relatórios
- **THEN** o valor é idêntico ao do resumo mensal do Início

#### Scenario: Parciais e GNV
- **GIVEN** parciais entre dois tanques cheios e um abastecimento GNV em outro intervalo
- **WHEN** o consumo é calculado
- **THEN** as parciais acumulam litros e o intervalo com GNV não entra

#### Scenario: Média ponderada
- **GIVEN** intervalos de 100 km com 10 L e de 300 km com 20 L
- **WHEN** a média é calculada
- **THEN** o resultado é 400 km ÷ 30 L, e não a média de 10 e 15 km/L

#### Scenario: Consumo indisponível
- **GIVEN** menos de um intervalo válido no período
- **WHEN** o consumo é exibido
- **THEN** mostra "indisponível" com o motivo

### Requirement: Registros excluídos
Registros excluídos logicamente SHALL NOT entrar em nenhum indicador; ao desfazer a exclusão, os indicadores SHALL voltar a incluí-los na próxima carga.

#### Scenario: Abastecimento excluído
- **GIVEN** um abastecimento excluído
- **WHEN** gastos e consumo são calculados
- **THEN** ele não é considerado

### Requirement: Distância centralizada com correções de odômetro
A distância do período SHALL ser calculada por uma única função, usada também pelo resumo mensal do Início. Uma regressão de km ou uma leitura com motivo de correção (inclusive importada) SHALL ser tratada como ajuste: não conta como deslocamento, e o novo valor passa a ser a base seguinte. Havendo ajuste, a distância SHALL ser sinalizada como estimada; sem variação determinável, indisponível.

#### Scenario: Base do período
- **GIVEN** leituras antes e dentro do período
- **WHEN** a distância é calculada
- **THEN** a base é a última leitura estritamente anterior ao início e, sem ela, a primeira do período, e leituras repetidas somam zero

#### Scenario: Correção para baixo
- **GIVEN** leituras 1.000, 1.200, correção explícita para 1.100 e depois 1.150
- **WHEN** a distância é calculada
- **THEN** são 250 km, com 1 ajuste e distância sinalizada como estimada

#### Scenario: Correção para cima
- **GIVEN** leituras 1.000 e, por correção importada, 6.000, depois 6.100
- **WHEN** a distância é calculada
- **THEN** são 100 km (o salto de 5.000 não é deslocamento) e a distância é estimada

#### Scenario: Leitura repetida
- **GIVEN** duas leituras iguais de 2.000 km
- **WHEN** a distância é calculada
- **THEN** a variação entre elas é zero

#### Scenario: Limites do período
- **GIVEN** leitura de 5.000 km antes do mês, 5.300 no primeiro dia do mês e 5.600 no último
- **WHEN** a distância do mês é calculada
- **THEN** são 600 km; a leitura do primeiro instante do mês seguinte não entra

#### Scenario: Leitura única
- **GIVEN** apenas uma leitura no período e nenhuma antes
- **WHEN** a distância é calculada
- **THEN** é indisponível

#### Scenario: Paridade com o Início
- **GIVEN** leituras sem correção nem regressão
- **WHEN** o resumo mensal e o relatório calculam a distância do mês
- **THEN** os valores são idênticos

### Requirement: Gastos e total registrado
O gasto com combustível SHALL somar `totalCentavos` dos abastecimentos do período (inclusive parciais e GNV), o gasto com manutenções SHALL somar `totalCentavos` das manutenções e as despesas avulsas SHALL somar `valorCentavos` das despesas do período; as **despesas totais registradas** SHALL ser a soma dos três, em centavos inteiros, sem ponto flutuante. Cada lançamento SHALL pertencer a uma única fonte e SHALL ser somado uma única vez.

#### Scenario: Soma exata
- **GIVEN** abastecimentos de R$ 100,10 e R$ 50,05, manutenção de R$ 200,00 e despesa de R$ 189,90
- **WHEN** os gastos são calculados
- **THEN** combustível = R$ 150,15, manutenções = R$ 200,00, despesas avulsas = R$ 189,90 e despesas totais = R$ 540,05

#### Scenario: Sem dupla contagem
- **GIVEN** uma troca de óleo registrada como manutenção de R$ 200,00
- **WHEN** os gastos são calculados
- **THEN** R$ 200,00 aparece só em manutenções e nunca em despesas avulsas, e mover o lançamento entre fontes nunca altera as despesas totais

#### Scenario: Registros excluídos e outros períodos
- **WHEN** há despesas excluídas ou fora do período
- **THEN** não entram em nenhuma soma

### Requirement: Distribuição por categoria
A distribuição das despesas totais SHALL separar combustível, manutenção e despesas avulsas e detalhar por `Combustivel`, por `CategoriaManutencao` e por categoria de despesa (inicial ou personalizada, inclusive arquivada), com percentuais sobre o total do nível cuja soma exibida é 100%. As receitas SHALL ter distribuição própria por categoria, com percentuais sobre o total de receitas, distinguindo reembolsos de receitas operacionais.

#### Scenario: Percentuais fecham 100%
- **GIVEN** três categorias com participações 33,3%, 33,3% e 33,4%
- **WHEN** os percentuais são exibidos
- **THEN** somam exatamente 100%

#### Scenario: Sem manutenções
- **GIVEN** apenas abastecimentos e despesas no período
- **WHEN** a distribuição é exibida
- **THEN** manutenção não aparece como grupo e as participações somam 100%

#### Scenario: Categoria personalizada arquivada
- **GIVEN** despesas em uma categoria personalizada depois arquivada
- **WHEN** a distribuição é exibida
- **THEN** a categoria continua listada com seu nome atual

#### Scenario: Reembolso distinto
- **GIVEN** receitas operacionais de R$ 800,00 e reembolso de R$ 200,00
- **WHEN** a distribuição de receitas é exibida
- **THEN** os reembolsos aparecem sinalizados e separados das receitas operacionais

#### Scenario: Receitas
- **GIVEN** receitas de R$ 1.480,00 (Transporte de passageiros), R$ 620,00 (Entregas) e R$ 150,00 (Reembolso)
- **WHEN** a distribuição de receitas é exibida
- **THEN** os percentuais são 66%, 27% e 7%, somando exatamente 100% pelo método dos maiores restos

### Requirement: Custo por quilômetro
O **custo bruto por km** SHALL ser as despesas totais do período ÷ distância válida, acompanhado do custo só de combustível por km, quando houver distância confiável positiva. Com distância inferior a 100 km SHALL exibir o valor com aviso de amostra pequena. Sem distância confiável (ausente, zero ou estimada por ajuste de odômetro) SHALL ser indisponível, com o motivo. O custo bruto SHALL NOT subtrair receitas.

#### Scenario: Cálculo
- **GIVEN** despesas totais de R$ 700,00 e distância válida de 1.000 km
- **WHEN** o custo bruto por km é exibido
- **THEN** mostra R$ 0,70/km

#### Scenario: Inclui despesas avulsas
- **GIVEN** combustível R$ 520,00, manutenção R$ 310,00, avulsas R$ 380,00 e 1.350 km
- **WHEN** o custo bruto por km é exibido
- **THEN** mostra R$ 0,896/km e o custo só de combustível R$ 0,385/km

#### Scenario: Amostra pequena
- **GIVEN** distância confiável de 80 km
- **WHEN** o custo bruto por km é exibido
- **THEN** mostra o valor com o aviso "amostra pequena (menos de 100 km)"

#### Scenario: Distância não confiável
- **GIVEN** distância ausente, zero ou estimada
- **WHEN** o custo por km é exibido
- **THEN** mostra "indisponível" com o motivo e nenhum valor numérico

### Requirement: Evolução do odômetro
A evolução SHALL listar as leituras vigentes do período (excluídas fora) em ordem cronológica, marcando as correções, e SHALL ser indisponível com menos de duas leituras.

#### Scenario: Correção marcada
- **GIVEN** uma leitura com motivo de correção
- **WHEN** a evolução é exibida
- **THEN** o ponto tem marcador distinto e o motivo aparece ao toque

### Requirement: Sinalização de possíveis consumos atípicos
Intervalos com km/L abaixo de 50% ou acima de 200% da mediana dos intervalos válidos do próprio veículo (histórico completo), com pelo menos cinco intervalos válidos, SHALL ser sinalizados como "possível consumo atípico", sem serem classificados como erro e sem alterar, excluir ou ocultar registros, inclusive importados.

#### Scenario: Intervalo atípico
- **GIVEN** mediana de 12 km/L e um intervalo de 40 km/L, com cinco ou mais intervalos válidos
- **WHEN** a evolução do consumo é exibida
- **THEN** o ponto é marcado como possível consumo atípico com explicação ao toque e o registro permanece intacto

#### Scenario: Limites exatos
- **GIVEN** mediana de 12 km/L
- **WHEN** há intervalos de exatamente 6 e 24 km/L
- **THEN** não são sinalizados; só valores estritamente fora da faixa

#### Scenario: Poucos dados
- **GIVEN** menos de cinco intervalos válidos
- **WHEN** a evolução é exibida
- **THEN** nenhum ponto é sinalizado

#### Scenario: Média padrão preservada
- **WHEN** a evolução do consumo é exibida
- **THEN** a média exibida é a mesma do Início

#### Scenario: Média alternativa
- **WHEN** a pessoa ativa "Ignorar atípicos"
- **THEN** a média é recalculada ponderada (Σ km ÷ Σ L dos intervalos restantes), rotulada como alternativa, e nada é gravado

### Requirement: Sem alteração de contratos de dados
O cálculo SHALL ler apenas dados existentes e SHALL NOT exigir migration, coluna, índice, alteração de backup ou nova tabela.

#### Scenario: Schema e backup
- **WHEN** a mudança é concluída
- **THEN** o schema permanece 6 e o formato de backup permanece 3

### Requirement: Receitas, saldo financeiro e resultado líquido por km
As receitas do período SHALL somar `valorCentavos`; o **saldo financeiro** SHALL ser receitas − despesas totais e PODE ser negativo; o **resultado líquido por km** SHALL ser saldo ÷ distância válida, com sinal e arredondamento simétrico, herdando os estados do custo por km. Indicador indisponível SHALL NOT ser exibido como zero.

#### Scenario: Saldo e líquido
- **GIVEN** receitas de R$ 2.250,00, despesas totais de R$ 1.210,00 e 1.350 km válidos
- **WHEN** os indicadores são calculados
- **THEN** saldo = R$ 1.040,00, custo bruto = R$ 0,896/km e resultado líquido = R$ 0,770/km

#### Scenario: Saldo negativo
- **GIVEN** receitas de R$ 100,00, despesas totais de R$ 600,00 e 1.000 km
- **WHEN** os indicadores são calculados
- **THEN** saldo = −R$ 500,00 e resultado líquido = −R$ 0,500/km, exibidos com sinal e texto "negativo"

#### Scenario: Líquido com distância estimada
- **GIVEN** distância estimada por correção de odômetro
- **WHEN** o resultado líquido por km é exibido
- **THEN** mostra "indisponível" com o mesmo motivo do custo bruto, enquanto receitas e saldo continuam exibidos

#### Scenario: Rótulos distintos
- **WHEN** custo bruto e resultado líquido são exibidos
- **THEN** são rotulados como "Custo bruto por km (só despesas)" e "Resultado líquido por km (receitas − despesas)" e nunca com o mesmo nome

### Requirement: Evolução mensal de despesas e receitas
A série mensal SHALL oferecer, por mês, combustível, manutenção, despesas avulsas e receitas, mantendo as janelas atuais (6 meses até o mês escolhido, 12 meses do ano, e do primeiro ao último mês com registro em personalizado e tudo) e o recorte exato por intervalo, de modo que a soma de cada série seja o total do período.

#### Scenario: Soma da série
- **GIVEN** um período personalizado com lançamentos em quatro meses
- **WHEN** a série mensal é calculada
- **THEN** a soma de despesas e a de receitas da série igualam os totais do período

#### Scenario: Mês sem lançamentos
- **WHEN** um mês da janela não tem lançamentos
- **THEN** aparece com R$ 0,00 em todas as séries, distinto de dado indisponível

### Requirement: Consumo e distância preservados
As regras atuais de consumo, distância estimada e tratamento de correções de odômetro SHALL permanecer inalteradas. Leituras vinculadas a despesas SHALL ser tratadas como as vinculadas a manutenções, e receitas SHALL NOT influenciar consumo nem distância.

#### Scenario: Despesa com odômetro
- **GIVEN** leituras de 1.000 km e 1.500 km e uma despesa com 1.200 km no meio
- **WHEN** a distância do período é calculada
- **THEN** o resultado é 500 km, igual ao cálculo sem a despesa

#### Scenario: Despesa com correção
- **GIVEN** uma despesa registrada como correção de odômetro
- **WHEN** o custo por km é calculado
- **THEN** a distância é estimada e o custo por km é indisponível, como para qualquer correção
