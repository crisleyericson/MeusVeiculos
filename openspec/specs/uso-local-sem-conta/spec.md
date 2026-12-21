# uso-local-sem-conta Specification

## Purpose
Usar a garagem sem conta nem rede, mantendo o isolamento dos dados de contas.

## Requirements

### Requirement: Acesso direto à garagem (FUN-01)
O aplicativo SHALL abrir na garagem local, sem autenticação nem rede, sempre que não houver identidade validada.

#### Scenario: Primeira abertura sem conta
- **GIVEN** um aparelho sem sessão e com veículos sem proprietário
- **WHEN** o aplicativo é aberto
- **THEN** a garagem lista esses veículos e permite cadastrar, editar, definir principal, inativar e recuperar

#### Scenario: Sessão expirada ou ilegível
- **GIVEN** uma sessão expirada ou que não pode ser lida
- **WHEN** o aplicativo é aberto
- **THEN** a garagem local é exibida e os dados da conta permanecem ocultos

### Requirement: Login opcional e secundário
O acesso à conta SHALL ser uma ação secundária na garagem, exibida somente quando o ambiente permite autenticação.

#### Scenario: Ambiente sem autenticação
- **WHEN** o aplicativo roda sem configuração de autenticação
- **THEN** nenhuma ação de login é oferecida e a garagem funciona por completo

### Requirement: Isolamento preservado e vínculo futuro
A garagem local SHALL mostrar somente veículos sem proprietário. A vinculação a uma conta SHALL continuar exigindo confirmação explícita.

#### Scenario: Saída da conta
- **GIVEN** uma conta com veículos próprios
- **WHEN** a pessoa sai
- **THEN** a garagem local volta a ser exibida sem nenhum veículo da conta
