# despesas Specification

## Purpose

Registrar despesas avulsas do veículo (valor, categoria, data, odômetro opcional) com edição e exclusão reversível.

## Requirements

### Requirement: Registrar despesa (RF-04, US-04)
O aplicativo SHALL permitir registrar, offline, uma despesa vinculada a um veículo com categoria, data e hora e valor obrigatórios, e descrição, odômetro, forma de pagamento, estabelecimento e observações opcionais. O valor SHALL ser maior que zero e guardado em centavos inteiros.

#### Scenario: Despesa completa
- **GIVEN** um veículo ativo
- **WHEN** a pessoa registra Seguro, "Parcela 3/12", R$ 189,90, em 10/12/2026 14:30, PIX, estabelecimento "Seguradora Exemplo"
- **THEN** a despesa é salva, aparece no histórico do veículo e na linha do tempo com valor R$ 189,90

#### Scenario: Somente obrigatórios
- **WHEN** a pessoa informa veículo, categoria, data e hora e valor
- **THEN** a despesa é salva com a categoria como título (a descrição é opcional, exceto em "Outros"), sem descrição, odômetro, forma de pagamento, estabelecimento ou observações, e nenhuma leitura de odômetro é criada

#### Scenario: Odômetro nunca é inventado
- **WHEN** a pessoa não informa o odômetro
- **THEN** nenhum valor é preenchido ou estimado e a despesa fica sem leitura

#### Scenario: Descrição obrigatória em Outros
- **WHEN** a categoria é "Outros" e a descrição está vazia
- **THEN** o salvamento é recusado com mensagem e nada é gravado

#### Scenario: Data e hora futuras
- **WHEN** a data e hora informadas são posteriores ao momento atual (além de 1 minuto de folga)
- **THEN** o salvamento é recusado com a mensagem "A data e a hora não podem ser futuras." e nada é gravado

#### Scenario: Financiamento sem parcelas
- **WHEN** a pessoa registra um pagamento de financiamento
- **THEN** ele é uma despesa comum da categoria Financiamento, sem controle de parcelas, juros ou saldo devedor, e entra integral nas despesas

#### Scenario: Sem alerta de duplicidade
- **WHEN** a pessoa registra uma despesa idêntica a outra existente
- **THEN** o registro é salvo normalmente, sem alerta

#### Scenario: Preenchimento automático
- **WHEN** a pessoa abre "Registrar despesa" com um veículo ativo selecionado
- **THEN** o veículo e a data e hora atuais já vêm preenchidos e podem ser alterados

#### Scenario: Sem conexão nem conta
- **GIVEN** o aparelho sem rede e sem conta
- **WHEN** a pessoa registra uma despesa
- **THEN** ela é salva localmente e listada imediatamente

#### Scenario: Valores inválidos
- **WHEN** valor ausente, zero ou negativo, categoria ausente ou arquivada (em novo lançamento) ou veículo inexistente
- **THEN** o salvamento é recusado com mensagem e nada é gravado

#### Scenario: Máscara e capitalização
- **WHEN** a pessoa digita `18990` no valor e "parcela do seguro" na descrição
- **THEN** o valor exibe `189,90` e o texto livre começa com maiúscula, usando os mesmos componentes dos demais formulários

### Requirement: Categorias e formas de pagamento da despesa
As categorias iniciais de despesa SHALL ser IPVA, Licenciamento, Seguro, Multas, Pedágios, Estacionamento, Lavagem e estética, Financiamento, Documentação, Acessórios e Outros, além das personalizadas. As formas de pagamento SHALL ser dinheiro, PIX, cartão de débito, cartão de crédito, boleto, transferência e outro.

#### Scenario: Lista inicial
- **WHEN** a pessoa abre o seletor de categoria de despesa
- **THEN** vê as onze categorias iniciais na ordem acima, seguidas das personalizadas ativas

#### Scenario: Forma de pagamento opcional
- **WHEN** a pessoa salva sem forma de pagamento
- **THEN** a despesa é salva sem ela

### Requirement: Odômetro opcional vinculado atômico (RF-10, RN-02)
Quando a pessoa informa o odômetro da despesa, salvar, editar, excluir e desfazer SHALL gravar, alterar, remover ou restaurar a leitura vinculada na mesma transação, com as regras existentes de sequência, retroatividade, conflito e correção explícita. A despesa SHALL NOT guardar km próprio.

#### Scenario: Regressão recusada
- **GIVEN** leitura de 27.664 km em 20/12/2026
- **WHEN** a pessoa registra despesa com 27.500 km em 21/12/2026 sem correção
- **THEN** é recusada com o mesmo diálogo de conflito de abastecimento e manutenção e nada é gravado

#### Scenario: Correção explícita
- **WHEN** a pessoa registra como correção e informa o motivo
- **THEN** despesa e leitura são gravadas juntas com o motivo

#### Scenario: Falha na leitura
- **WHEN** a gravação da leitura falha
- **THEN** a despesa também não é gravada

#### Scenario: Adicionar e remover odômetro na edição
- **GIVEN** uma despesa sem odômetro
- **WHEN** a pessoa edita informando 28.000 km e depois limpa o campo
- **THEN** a leitura é criada e, depois, marcada como excluída na mesma transação, sem alterar outros registros

#### Scenario: Exclusão reversível
- **WHEN** a despesa com odômetro é excluída e depois desfeita
- **THEN** a leitura vinculada sai e volta junto; se a leitura restaurada conflitar, a despesa permanece excluída e a tela mostra o motivo

#### Scenario: Desfazer sem odômetro
- **WHEN** uma despesa sem odômetro é excluída e desfeita
- **THEN** ela volta sem criar leitura

### Requirement: Editar, consultar e excluir despesa
A pessoa SHALL poder editar todos os campos, consultar as despesas por veículo do mais recente ao mais antigo e excluir com opção de desfazer enquanto a confirmação estiver visível. Registros excluídos SHALL NOT entrar em listas, buscas nem indicadores.

#### Scenario: Excluir e desfazer
- **WHEN** a pessoa exclui uma despesa e toca em "Desfazer"
- **THEN** a despesa reaparece com os mesmos dados e volta aos totais

#### Scenario: Isolamento por conta e veículo
- **GIVEN** despesas de dois veículos e de outra conta
- **WHEN** a pessoa consulta um veículo
- **THEN** só aparecem as despesas daquele veículo e da conta atual

### Requirement: Despesa não duplica manutenção nem combustível
O conjunto de categorias de despesa SHALL NOT incluir manutenção nem combustível, e o formulário SHALL orientar a usar "Registrar manutenção" para serviços mecânicos. Um lançamento SHALL pertencer a exatamente uma fonte (abastecimento, manutenção ou despesa).

#### Scenario: Orientação no formulário
- **WHEN** a pessoa abre "Registrar despesa"
- **THEN** há a dica "Serviços mecânicos e revisões: use Registrar manutenção"

#### Scenario: Sem categoria de manutenção
- **WHEN** a pessoa abre o seletor de categorias
- **THEN** não há "Manutenção", "Combustível" nem equivalentes
