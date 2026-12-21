## ADDED Requirements

### Requirement: Odômetro atual e histórico (GAR-05)
O aplicativo SHALL manter um histórico de leituras por veículo e exibir como atual a leitura válida mais recente.

#### Scenario: Leitura avulsa
- **GIVEN** um veículo com 10.000 km
- **WHEN** a pessoa registra 10.250 km
- **THEN** o atual passa a 10.250 km e as duas leituras aparecem no histórico

### Requirement: Sem retroceder (RF-10, RN-02)
O aplicativo SHALL recusar leitura menor que a anterior, salvo correção explícita com motivo.

#### Scenario: Valor menor
- **GIVEN** um veículo com 10.250 km
- **WHEN** a pessoa informa 10.100 km sem marcar correção
- **THEN** nada é gravado e o motivo é pedido
