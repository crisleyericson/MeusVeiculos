## ADDED Requirements

### Requirement: Data da leitura inicial
A leitura inicial SHALL ter data própria, independente do cadastro do veículo, padrão hoje e editável no cadastro, na edição e no histórico.

#### Scenario: Retroativo coerente
- **GIVEN** inicial de 27.570 km datada de 21/12/2026
- **WHEN** a pessoa registra 27.664 km em 20/12/2026
- **THEN** o aplicativo oferece ajustar a data da inicial para 20/12/2026 sem exigir correção e sem perder o formulário

#### Scenario: Regressão real
- **GIVEN** leitura de 27.664 km em 20/12/2026
- **WHEN** a pessoa registra 27.500 km em 21/12/2026 sem correção
- **THEN** é recusado e a correção exige motivo

#### Scenario: Conflito informativo
- **WHEN** uma leitura é recusada
- **THEN** o diálogo mostra data, hora, km e origem das leituras conflitantes e nenhum registro é alterado sem confirmação

### Requirement: Mesmo km
Abastecimentos distintos na mesma quilometragem SHALL ser permitidos; coincidência de veículo, dia, km, combustível e total SHALL pedir confirmação explícita.

#### Scenario: Mesmo km, valores diferentes
- **GIVEN** um abastecimento de 27.664 km
- **WHEN** outro é registrado no mesmo km com total ou combustível diferente
- **THEN** é salvo sem alerta

#### Scenario: Possível duplicidade
- **WHEN** o novo abastecimento coincide em veículo, dia, km, combustível e total com outro
- **THEN** o aplicativo pede confirmação e só salva com "Salvar mesmo assim"

### Requirement: Campos numéricos PT-BR
Os campos numéricos SHALL aceitar ponto ou vírgula decimal e normalizar ao perder o foco: 27.664 km, 11,995 L, R$ 9,990/L, R$ 119,83.

#### Scenario: Normalização
- **WHEN** a pessoa digita `119.83` no total e sai do campo
- **THEN** o campo mostra `119,83`
