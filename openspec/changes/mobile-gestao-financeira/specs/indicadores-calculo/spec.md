## MODIFIED Requirements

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

## ADDED Requirements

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
