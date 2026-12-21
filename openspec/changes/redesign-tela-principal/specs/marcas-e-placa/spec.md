## ADDED Requirements

### Requirement: Logotipo por fabricante e tipo (MAR-01)
O aplicativo SHALL resolver o logotipo pela combinação fabricante + tipo do veículo, e SHALL usar o logotipo padrão quando o tipo for desconhecido ou a variante não existir, sem alterar cadastros.

#### Scenario: Honda moto e Honda carro
- **GIVEN** um veículo Honda do tipo motocicleta e outro do tipo carro
- **WHEN** os logotipos são exibidos
- **THEN** a moto mostra a asa e o carro mostra o H

#### Scenario: Cadastro antigo sem tipo
- **GIVEN** um veículo Honda sem tipo gravado
- **WHEN** o logotipo é exibido
- **THEN** mostra o logotipo padrão e o cadastro permanece intacto
