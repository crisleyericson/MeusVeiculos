# receitas Specification

## Purpose

Registrar receitas operacionais e reembolsos do veículo, com edição e exclusão reversível.

## Requirements

### Requirement: Registrar receita
O aplicativo SHALL permitir registrar, offline, uma receita vinculada a um veículo com categoria, data e hora e valor obrigatórios, e descrição, forma de recebimento, origem (quem pagou) e observações opcionais. O valor SHALL ser maior que zero, em centavos inteiros, e a receita SHALL NOT ter odômetro nem gerar leitura.

#### Scenario: Receita completa
- **GIVEN** um veículo ativo
- **WHEN** a pessoa registra Entregas, "Entregas da semana", R$ 620,00, em 15/12/2026
- **THEN** a receita é salva, aparece no histórico e na linha do tempo com valor R$ 620,00

#### Scenario: Título e preenchimento automático
- **WHEN** a pessoa abre "Registrar receita" e salva sem descrição
- **THEN** o veículo ativo e a data e hora atuais vêm preenchidos e o título é a categoria

#### Scenario: Sem odômetro
- **WHEN** a pessoa registra qualquer receita
- **THEN** nenhuma leitura de odômetro é criada ou alterada

#### Scenario: Descrição obrigatória em Outras receitas
- **WHEN** a categoria é "Outras receitas" e a descrição está vazia ou só com espaços
- **THEN** o salvamento é recusado com mensagem e nada é gravado

#### Scenario: Data e hora futuras
- **WHEN** a data e hora informadas são posteriores ao momento atual (além de 1 minuto de folga)
- **THEN** o salvamento é recusado com a mensagem "A data e a hora não podem ser futuras."

#### Scenario: Valores inválidos
- **WHEN** valor ausente, zero ou negativo, categoria ausente ou arquivada (em novo lançamento) ou veículo inexistente
- **THEN** o salvamento é recusado com mensagem e nada é gravado

#### Scenario: Sem conexão
- **GIVEN** o aparelho sem rede
- **WHEN** a pessoa registra uma receita
- **THEN** ela é salva localmente e listada imediatamente

### Requirement: Editar, consultar e excluir receita
A pessoa SHALL poder editar, consultar por veículo do mais recente ao mais antigo e excluir com desfazer. Registros excluídos SHALL NOT entrar em listas, buscas nem indicadores, e o isolamento por conta e veículo SHALL ser o mesmo das despesas.

#### Scenario: Excluir e desfazer
- **WHEN** a pessoa exclui uma receita e toca em "Desfazer"
- **THEN** a receita reaparece e volta aos totais

#### Scenario: Estorno
- **WHEN** a pessoa recebe um reembolso de despesa
- **THEN** registra uma receita na categoria "Reembolso"; valores negativos continuam recusados

### Requirement: Categorias da receita
As categorias iniciais SHALL ser Prestação de serviços, Transporte de passageiros, Entregas, Aluguel, Reembolso e Outras receitas, além das personalizadas. Reembolso SHALL ser categoria própria, distinta das receitas operacionais.

#### Scenario: Lista inicial
- **WHEN** a pessoa abre o seletor de categoria de receita
- **THEN** vê as seis categorias iniciais, seguidas das personalizadas ativas

#### Scenario: Reembolso distinto
- **WHEN** a pessoa registra um reembolso
- **THEN** ele é identificado como reembolso nas listas e nos relatórios, não como receita operacional
