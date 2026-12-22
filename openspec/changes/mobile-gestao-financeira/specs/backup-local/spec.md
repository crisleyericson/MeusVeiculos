## ADDED Requirements

### Requirement: Formato 5 com categorias financeiras, despesas e receitas
O backup SHALL ser exportado no formato 5 incluindo categorias financeiras personalizadas, despesas e receitas, e a restauração SHALL aceitar os formatos 1 a 5, tratando os arrays ausentes como vazios. Um arquivo de formato superior ao suportado SHALL ser recusado com a mensagem existente de versão não suportada.

#### Scenario: Ida e volta
- **GIVEN** despesas (com e sem odômetro), receitas e categorias personalizadas
- **WHEN** a pessoa exporta e restaura o arquivo em uma instalação limpa
- **THEN** todos os registros e as leituras vinculadas voltam idênticos, sem duplicidade

#### Scenario: Formatos antigos
- **WHEN** a pessoa restaura um backup dos formatos 1 a 4
- **THEN** a restauração funciona sem despesas, receitas ou categorias financeiras

#### Scenario: Versão futura
- **WHEN** um aplicativo anterior recebe um arquivo de formato 5
- **THEN** recusa com a mensagem de versão não suportada sem alterar o banco

### Requirement: D-R1 para lançamentos financeiros
A restauração SHALL validar o arquivo inteiro antes de gravar e bloquear, sem restauração parcial nem descarte silencioso, quando houver lançamento financeiro, categoria ou leitura vinculada incompatível com as regras de negócio. Cada recusa SHALL ser listada com origem ("Despesa", "Receita" ou "Categoria"), veículo, data, valor e motivo, e o botão de restaurar SHALL ficar indisponível.

#### Scenario: Categorias inválidas
- **WHEN** o arquivo tem lançamento com categoria inexistente, de tipo diferente, com zero ou duas categorias, ou categorias de mesmo tipo com nome duplicado
- **THEN** cada caso é recusado com o motivo e a restauração é bloqueada

#### Scenario: Valor ou veículo inválido
- **WHEN** o arquivo tem valor não positivo ou não inteiro, ou veículo inexistente ou de outra conta
- **THEN** o lançamento é recusado com o motivo e a restauração é bloqueada

#### Scenario: Vínculo de leitura inválido
- **WHEN** uma leitura `origem = despesa` não tem `despesaId` existente, é de outro veículo, tem estado de exclusão diferente, está duplicada para a mesma despesa, ou há `despesaId` em leitura de outra origem
- **THEN** o registro é recusado e a restauração é bloqueada

#### Scenario: Categoria de outra conta
- **GIVEN** um arquivo com despesa apontando para categoria que pertence a outra conta
- **WHEN** a pessoa tenta restaurar
- **THEN** a prévia lista a despesa como recusada, não oferece restaurar e nada é gravado

#### Scenario: Leitura sem despesa
- **GIVEN** uma leitura com origem despesa sem despesa correspondente
- **WHEN** a pessoa tenta restaurar
- **THEN** a leitura é recusada e a restauração é bloqueada

#### Scenario: Registros idênticos
- **WHEN** o arquivo repete despesas, receitas e categorias já existentes sem conflito
- **THEN** a restauração é permitida e idempotente nos modos manter e substituir

#### Scenario: Substituir
- **WHEN** a pessoa escolhe "substituir" e o arquivo é bloqueado só nesse modo
- **THEN** os motivos são listados antes de qualquer gravação
