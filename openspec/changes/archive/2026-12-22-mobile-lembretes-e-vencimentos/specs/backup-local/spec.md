## ADDED Requirements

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
