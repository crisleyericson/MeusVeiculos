## ADDED Requirements

### Requirement: Tela inicial centrada no veículo (HOME-01)
O aplicativo SHALL abrir na tela principal do veículo selecionado, com seletor no cabeçalho mostrando logotipo, modelo e odômetro atual, e histórico cronológico unificado em linha do tempo.

#### Scenario: Abrir com um veículo
- **GIVEN** um veículo com abastecimentos e leituras
- **WHEN** a pessoa abre o aplicativo
- **THEN** vê o cabeçalho do veículo e os lançamentos do mais recente ao mais antigo, agrupados por mês e ano

#### Scenario: Trocar de veículo
- **GIVEN** mais de um veículo ativo
- **WHEN** a pessoa escolhe outro no seletor
- **THEN** o histórico e o resumo passam a ser do veículo escolhido, sem alterar qual é o principal

### Requirement: Resumo mensal sem indicadores inventados (HOME-02)
O aplicativo SHALL calcular gasto, distância, consumo médio e autonomia só a partir de lançamentos existentes e SHALL informar o que falta quando não houver dados suficientes.

#### Scenario: Um único abastecimento
- **GIVEN** apenas um abastecimento de tanque cheio
- **WHEN** o resumo do mês é exibido
- **THEN** mostra o gasto e omite consumo, autonomia e distância entre cheios

### Requirement: Pesquisa e filtros (HOME-03)
O aplicativo SHALL permitir pesquisar e filtrar o histórico por texto e categoria, sem rede. Os filtros de categoria são Tudo, Abastecimentos e Odômetro.

#### Scenario: Filtrar por categoria
- **GIVEN** abastecimentos e leituras no histórico
- **WHEN** a pessoa filtra por abastecimento
- **THEN** as leituras somem da lista e o resumo do mês não muda

### Requirement: Sem funcionalidades inexistentes nem dados fictícios (HOME-04)
A tela principal SHALL ocultar seções de funcionalidades ainda não implementadas e SHALL NOT exibir mensagens sobre funcionalidades futuras nem dados fictícios.

#### Scenario: Versão sem lembretes
- **GIVEN** a versão sem módulo de lembretes
- **WHEN** a tela principal abre
- **THEN** não há faixa de lembretes nem texto sobre eles

### Requirement: Regra de consumo tanque cheio a tanque cheio (CON-01)
O aplicativo SHALL calcular o consumo médio como distância total válida ÷ litros totais válidos entre abastecimentos de tanque cheio, acumulando parciais; o primeiro tanque cheio SHALL só estabelecer a referência; um abastecimento marcado como "esqueci o anterior" SHALL invalidar o intervalo. A autonomia estimada SHALL ser o consumo médio × capacidade do tanque, e a distância entre tanques cheios SHALL ser apresentada separadamente.

#### Scenario: Parcial entre dois cheios
- **GIVEN** cheio a 10.000 km, parcial de 10 L e cheio de 30 L a 10.400 km
- **WHEN** o resumo é calculado
- **THEN** o consumo é 400 km ÷ 40 L = 10,0 km/L e a distância entre cheios é 400 km

#### Scenario: Abastecimento esquecido
- **GIVEN** um tanque cheio marcado "esqueci o anterior"
- **WHEN** o resumo é calculado
- **THEN** o intervalo que termina nele não entra no consumo

### Requirement: Categorias distintas (HOME-05)
Cada categoria SHALL ter ícone e cor próprios, e a cor SHALL vir acompanhada de rótulo ou ícone.

#### Scenario: Abastecimento e leitura
- **GIVEN** um abastecimento e uma leitura de odômetro
- **WHEN** aparecem na linha do tempo
- **THEN** têm ícones e cores diferentes e rótulos acessíveis
