# backup-local Specification

## Purpose
Guardar e recuperar os veículos em um arquivo escolhido pela pessoa, sem rede.

## Requirements

### Requirement: Exportar a garagem (BKP-01)
O aplicativo SHALL gravar, em um arquivo escolhido pela pessoa, todos os veículos ativos e inativos da garagem aberta, sem rede.

#### Scenario: Exportação concluída
- **WHEN** a pessoa exporta e escolhe o destino
- **THEN** o arquivo é gravado e a quantidade de veículos é informada

#### Scenario: Exportação cancelada
- **WHEN** a pessoa fecha o seletor sem escolher
- **THEN** nada é alterado e nenhum sucesso é informado

#### Scenario: Isolamento
- **WHEN** a garagem aberta é exportada
- **THEN** o arquivo não contém veículos de outro escopo nem identificadores de conta

### Requirement: Restaurar com segurança
A restauração SHALL validar o arquivo inteiro, mostrar um resumo, pedir confirmação, gravar de forma transacional e nunca apagar veículos.

#### Scenario: Ida e volta
- **GIVEN** um backup de uma garagem
- **WHEN** ele é restaurado em uma instalação vazia
- **THEN** os veículos voltam com os mesmos valores

#### Scenario: Arquivo inválido ou de versão futura
- **WHEN** o arquivo não é um backup válido ou tem versão maior que a suportada
- **THEN** nada é gravado e a pessoa é informada

#### Scenario: Veículo já existente
- **WHEN** o arquivo contém um veículo que já existe na garagem
- **THEN** ele é mantido como está, salvo se a pessoa escolher substituir

#### Scenario: Conflito
- **WHEN** um registro teria placa repetida ou pertence a outro escopo
- **THEN** ele é ignorado e contado no resumo, e nenhum registro existente é alterado por isso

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

### Requirement: Formato 4 com lembretes
O backup SHALL exportar os lembretes (ativos, concluídos e excluídos logicamente) da garagem aberta no formato 4, e a restauração SHALL aceitar os formatos 1, 2, 3 e 4 de forma não destrutiva e sem perda de dados.

#### Scenario: Backup anterior (formatos 1, 2 e 3)
- **GIVEN** um arquivo de backup no formato 1, 2 ou 3 sem a chave `lembretes`
- **WHEN** é restaurado no aplicativo com schema 7
- **THEN** todos os registros do arquivo são restaurados normalmente e a lista de lembretes importados fica vazia

#### Scenario: Ida e volta do formato 4
- **WHEN** um backup formato 4 com lembretes (ativos, concluídos, recorrentes, com antecedência customizada e vínculos de manutenção) é exportado e restaurado
- **THEN** todos os campos de lembretes e vínculos voltam idênticos e as notificações locais válidas são reagendadas

#### Scenario: Versão futura recusada
- **WHEN** a versão do arquivo de backup é maior que 4
- **THEN** a restauração é recusada com mensagem de versão não suportada e o banco permanece intacto

#### Scenario: Integridade e D-R1 para lembretes na restauração
- **WHEN** um lembrete identificável do arquivo referencia veículo indisponível, não possui data-alvo nem odômetro-alvo, tem valores inválidos (odômetro/antecedência/recorrência negativos ou horário inválido), entra em conflito de identificador com outra conta ou outro veículo no banco local, ou aponta para manutenção/lembrete de origem incompatível no estado final efetivo (considerando registros locais mantidos, substituídos e importados)
- **THEN** o registro é apresentado na prévia D-R1 como recusado com veículo, origem "Lembrete" e motivo, a restauração inteira é bloqueada atomicamente (sem restauração parcial) e o banco atual permanece intacto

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
