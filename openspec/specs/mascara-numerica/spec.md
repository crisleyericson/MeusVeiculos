# mascara-numerica Specification

## Purpose

Entrada de valores e quantidades por máscara decimal, com casas fixas e sem perda de dígitos.

## Requirements

### Requirement: Máscara decimal em tempo real
Os campos de litros/m³, preço por litro, total e demais campos monetários SHALL formatar a digitação em pt-BR (vírgula decimal, ponto de milhar) com deslocamento decimal da direita para a esquerda, na escala do campo (decisão P1).

#### Scenario: Campo monetário de 2 casas
- **WHEN** a pessoa digita `1`, depois `0`, `0`, `0`, `0` em um campo de 2 casas
- **THEN** o texto passa por `0,01`, `0,10`, `1,00`, `10,00`, `100,00`; e digitar `200` mostra `2,00`; `10000` mostra `100,00`; `123456789` mostra `1.234.567,89`

#### Scenario: Campo de 3 casas (se P1 = escala por campo)
- **WHEN** digita `11995` em litros
- **THEN** mostra `11,995`

#### Scenario: Apagar
- **GIVEN** `100,00`
- **WHEN** a pessoa apaga um dígito
- **THEN** mostra `10,00`; apagar até zerar deixa o campo vazio

#### Scenario: Selecionar e substituir
- **WHEN** todo o texto é selecionado e `5` é digitado
- **THEN** mostra `0,05`

#### Scenario: Colar
- **WHEN** `119,83` ou `119.83` é colado
- **THEN** mostra `119,83`; colar `abc` não altera o campo; colar `1,5` em campo de 3 casas mostra `1,500`

#### Scenario: Editar valor existente
- **GIVEN** um registro com `11,995 L` e `R$ 9,990`
- **WHEN** a tela de edição abre
- **THEN** os campos mostram exatamente esses valores e nada é arredondado ou regravado só por exibir

### Requirement: Cálculos automáticos preservados
O cálculo do terceiro valor entre litros, preço e total SHALL permanecer o atual, sem laço de atualização entre campos.

#### Scenario: Litros e preço
- **WHEN** a pessoa digita litros e preço
- **THEN** o total é calculado uma única vez e marcado "calculado"

#### Scenario: Total e preço
- **WHEN** digita total e preço
- **THEN** os litros são calculados sem reescrever o preço digitado

#### Scenario: Sem reentrância
- **WHEN** um campo calculado é atualizado por código
- **THEN** o formatador não dispara novo cálculo

### Requirement: Odômetro e dados persistidos fora da máscara
O odômetro SHALL continuar com o campo inteiro atual e a formatação visual SHALL NOT alterar registros persistidos.

#### Scenario: Odômetro
- **WHEN** a pessoa digita `27664` no odômetro
- **THEN** o comportamento é o da 1.3.1 (`27.664` ao sair do foco)

### Requirement: Componente reutilizável
A máscara SHALL ser um formatador único em `nucleo`, usado por abastecimento e manutenção.

#### Scenario: Reuso
- **WHEN** um formulário usa o componente com `casas`
- **THEN** não replica lógica de formatação
