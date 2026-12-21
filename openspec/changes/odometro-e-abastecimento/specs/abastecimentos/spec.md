## ADDED Requirements

### Requirement: Registrar abastecimento (ABA-01)
O aplicativo SHALL registrar, sem rede, um abastecimento com um combustível compatível, odômetro, quantidade, preço, total e indicação de tanque cheio.

#### Scenario: Lançamento no posto
- **GIVEN** um veículo flex e o aparelho sem rede
- **WHEN** a pessoa salva um abastecimento
- **THEN** ele aparece no histórico e o odômetro atual é atualizado

### Requirement: Cálculo dos valores (ABA-03)
Informados dois entre quantidade, preço e total, o aplicativo SHALL calcular o terceiro sem ponto flutuante.

#### Scenario: Total calculado
- **GIVEN** quantidade 40,000 L e preço R$ 5,899
- **WHEN** os dois são informados
- **THEN** o total é R$ 235,96

### Requirement: Histórico reversível (ABA-02, RN-06)
O aplicativo SHALL listar os abastecimentos por data, permitir editar e excluir de forma reversível.

#### Scenario: Exclusão desfeita
- **GIVEN** um abastecimento excluído
- **WHEN** a pessoa desfaz
- **THEN** o lançamento e a leitura voltam
