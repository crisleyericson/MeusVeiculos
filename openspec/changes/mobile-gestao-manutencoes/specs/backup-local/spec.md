## ADDED Requirements

### Requirement: Formato 3 com manutenções
O backup SHALL exportar manutenções e leituras vinculadas no formato 3 e a restauração SHALL aceitar os formatos 1, 2 e 3 de forma não destrutiva.

#### Scenario: Backup anterior
- **GIVEN** backup formato 2 gerado pela 1.3.1
- **WHEN** é restaurado na 1.4.0
- **THEN** todos os registros voltam e a lista de manutenções fica vazia

#### Scenario: Ida e volta
- **WHEN** um backup formato 3 com manutenções é exportado e restaurado
- **THEN** manutenções, centavos, leituras vinculadas e exclusões lógicas são idênticos

#### Scenario: Arquivo inválido
- **WHEN** uma manutenção referencia veículo inexistente, tem valor negativo, tipo/categoria desconhecidos ou a leitura aponta para manutenção inexistente
- **THEN** a restauração é recusada e o banco permanece intacto

#### Scenario: Versão futura
- **WHEN** a versão do arquivo é maior que 3
- **THEN** é recusado com a mensagem existente de versão não suportada

### Requirement: Restauração sem descarte silencioso (D-R1)
A restauração SHALL validar o arquivo inteiro antes de gravar e SHALL ser bloqueada, sem restauração parcial, quando houver qualquer registro incompatível com as regras de negócio; o banco atual e o arquivo SHALL permanecer intactos.

#### Scenario: Registro incompatível
- **GIVEN** um arquivo com registros válidos e um lançamento que contraria a ordem do odômetro
- **WHEN** a pessoa tenta restaurar
- **THEN** a prévia mostra a quantidade de válidos e de recusados, lista cada recusado com veículo, origem, data, odômetro e motivo, não oferece o botão de restaurar e nada é gravado

#### Scenario: Vínculos inconsistentes
- **WHEN** uma manutenção ou abastecimento aponta para leitura de outro veículo, sem leitura, com estado de exclusão diferente ou para registro de outra conta
- **THEN** o registro é recusado com o motivo e a restauração é bloqueada

#### Scenario: Ordem cronológica
- **WHEN** o arquivo contém uma correção de odômetro no meio do histórico
- **THEN** os lançamentos válidos posteriores à correção são aceitos, independentemente da ordem das tabelas no arquivo

#### Scenario: Conflito de placa ou de conta no nível do veículo
- **WHEN** um veículo do arquivo tem a mesma placa de outro veículo da garagem com identificador diferente, ou o identificador pertence a outra conta
- **THEN** o veículo é recusado (origem "Veículo", com o motivo, sem expor dados da outra conta), a restauração é bloqueada nos modos manter e substituir e nada é gravado; veículos com identificador diferente e mesma placa nunca são tratados como equivalentes

#### Scenario: Registros idênticos já existentes
- **WHEN** o arquivo repete veículos e lançamentos já existentes na garagem, sem conflito
- **THEN** a restauração é permitida e idempotente, sem perda de informação, em ambos os modos

#### Scenario: Leitura já vinculada a outro lançamento
- **WHEN** um lançamento do arquivo aponta para uma leitura que neste aparelho pertence a outro lançamento, ou uma leitura avulsa do arquivo tem o id de uma leitura vinculada
- **THEN** o registro é recusado e a restauração é bloqueada, em ambos os modos

#### Scenario: Substituir mostra os motivos antes de gravar
- **WHEN** a pessoa escolhe "substituir" e o arquivo é bloqueado só nesse modo
- **THEN** a tela de bloqueio lista os motivos antes de qualquer gravação
