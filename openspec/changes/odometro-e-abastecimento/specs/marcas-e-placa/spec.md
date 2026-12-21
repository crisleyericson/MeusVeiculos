## ADDED Requirements

### Requirement: Máscara de placa
A placa SHALL ser opcional, mascarada durante a digitação, armazenada sem formatação e exibida formatada em todas as telas.

#### Scenario: Colagem
- **GIVEN** o campo de placa vazio
- **WHEN** a pessoa cola "qwe4r56"
- **THEN** o campo mostra QWE-4R56 e o banco guarda QWE4R56

#### Scenario: Caractere fora da posição
- **GIVEN** o campo com "ABC-"
- **WHEN** a pessoa digita uma letra
- **THEN** o caractere não entra

### Requirement: Seletor de marcas
O aplicativo SHALL oferecer, sem rede, um seletor pesquisável de fabricantes com logotipo, filtrado pelo tipo do veículo e com "Outra marca".

#### Scenario: Filtro por tipo
- **GIVEN** um veículo do tipo motocicleta
- **WHEN** a pessoa abre o seletor
- **THEN** aparecem somente fabricantes de motocicleta e "Outra marca"

#### Scenario: Marca desconhecida
- **GIVEN** uma marca fora do catálogo
- **WHEN** a pessoa usa "Outra marca"
- **THEN** o nome digitado é salvo e exibido com a inicial

### Requirement: Identidade do fabricante
O logotipo SHALL aparecer no seletor, no cadastro, nos cards, nos detalhes e na seleção de veículo, preservando o texto já gravado.

#### Scenario: Veículo existente
- **GIVEN** um veículo com marca "honda" digitada na 1.1.0
- **WHEN** a garagem é exibida
- **THEN** o logotipo da Honda aparece e o texto gravado não muda
