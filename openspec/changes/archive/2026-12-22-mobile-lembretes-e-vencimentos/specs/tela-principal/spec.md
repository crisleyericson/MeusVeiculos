## ADDED Requirements

### Requirement: Próximos lembretes na tela inicial (L6)
A tela inicial SHALL exibir um bloco resumido com até 3 lembretes ativos prioritários do veículo selecionado — ordenados por vencidos primeiro, próximos depois e demais por urgência — com ação "Ver todos", mantendo lembretes concluídos no histórico próprio e sem duplicar manutenções na linha do tempo.

#### Scenario: Ordenação por prioridade e limite de três itens
- **GIVEN** um veículo com 5 lembretes ativos (2 vencidos, 2 próximos e 1 em dia)
- **WHEN** a tela inicial é exibida para esse veículo
- **THEN** o bloco mostra os 2 vencidos seguidos pelo lembrete próximo mais urgente (total de 3) e exibe a ação "Ver todos"

#### Scenario: Sem lembretes ativos
- **GIVEN** um veículo sem lembretes ativos (ou apenas com lembretes concluídos)
- **WHEN** a tela inicial é exibida
- **THEN** os lembretes concluídos não aparecem no bloco de próximos nem na linha do tempo, e a pessoa mantém acesso para criar ou ver o histórico de lembretes

#### Scenario: Troca de veículo selecionado
- **WHEN** a pessoa alterna para outro veículo no seletor da tela inicial
- **THEN** o bloco de próximos lembretes é atualizado para mostrar apenas os lembretes ativos do veículo selecionado

#### Scenario: Linha do tempo sem duplicidade
- **GIVEN** um lembrete concluído que possui manutenção vinculada
- **WHEN** a pessoa consulta a linha do tempo da tela inicial
- **THEN** apenas o lançamento de manutenção aparece na linha do tempo, sem duplicar o lembrete concluído
