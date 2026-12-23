## ADDED Requirements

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
