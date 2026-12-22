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
O gasto com abastecimentos SHALL somar `totalCentavos` dos abastecimentos do período (inclusive parciais e GNV) e o gasto com manutenções SHALL somar `totalCentavos` das manutenções do período; o total registrado SHALL ser a soma dos dois, em centavos inteiros, sem ponto flutuante.

#### Scenario: Soma exata
- **GIVEN** abastecimentos de R$ 100,10 e R$ 50,05 e manutenção de R$ 200,00
- **WHEN** os gastos são calculados
- **THEN** abastecimentos = R$ 150,15, manutenções = R$ 200,00 e total = R$ 350,15

### Requirement: Distribuição por categoria
A distribuição SHALL separar combustível e manutenção e detalhar por `Combustivel` e por `CategoriaManutencao`, com percentuais sobre o total do nível, cuja soma exibida é 100%.

#### Scenario: Percentuais fecham 100%
- **GIVEN** três categorias com participações 33,3%, 33,3% e 33,4%
- **WHEN** os percentuais são exibidos
- **THEN** somam exatamente 100%

#### Scenario: Sem manutenções
- **GIVEN** apenas abastecimentos no período
- **WHEN** a distribuição é exibida
- **THEN** manutenção não aparece como categoria e a participação do combustível é 100%

### Requirement: Custo por quilômetro
O custo por km SHALL ser o total registrado do período ÷ distância válida, acompanhado do custo só de combustível por km, quando houver distância confiável positiva. Com distância inferior a 100 km SHALL exibir o valor com aviso de amostra pequena. Sem distância confiável (ausente, zero ou estimada por ajuste de odômetro) SHALL ser indisponível, com o motivo.

#### Scenario: Cálculo
- **GIVEN** total registrado de R$ 700,00 e distância válida de 1.000 km
- **WHEN** o custo por km é exibido
- **THEN** mostra R$ 0,70/km

#### Scenario: Amostra pequena
- **GIVEN** distância confiável de 80 km
- **WHEN** o custo por km é exibido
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
