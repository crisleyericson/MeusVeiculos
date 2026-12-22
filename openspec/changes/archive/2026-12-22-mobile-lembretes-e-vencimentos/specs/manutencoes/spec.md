## ADDED Requirements

### Requirement: Atalho opcional para próximo lembrete ao registrar manutenção (L4)
Ao concluir o salvamento de uma manutenção, o aplicativo SHALL oferecer uma ação opcional "Criar lembrete para a próxima manutenção", pré-preenchendo apenas veículo, categoria e descrição conhecidos, sem criar lembrete automaticamente e sem sugerir datas ou intervalos de manutenção.

#### Scenario: Ação opcional após salvar manutenção
- **WHEN** a pessoa salva uma manutenção da categoria "Óleo e lubrificantes"
- **THEN** o aplicativo oferece a opção de criar um lembrete para a próxima manutenção; se a pessoa aceitar, abre o cadastro de lembrete pré-preenchido com veículo, categoria e descrição, com data e odômetro-alvo em branco para preenchimento pela pessoa

#### Scenario: Ignorar atalho não cria lembrete
- **WHEN** a pessoa salva uma manutenção e não aciona o atalho de lembrete
- **THEN** nenhum lembrete é criado automaticamente e nenhum lembrete existente é concluído automaticamente

## MODIFIED Requirements

### Requirement: Fora de escopo preservado
Esta capacidade SHALL NOT enviar dados a servidor, concluir lembretes automaticamente, criar lembretes sem ação explícita da pessoa nem registrar despesa financeira.

#### Scenario: Sem efeitos externos
- **WHEN** uma manutenção é salva
- **THEN** nenhuma requisição de rede, despesa financeira, conclusão automática ou criação automática de lembrete ocorre
