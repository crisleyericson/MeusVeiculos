# manutencoes Specification

## Purpose

Registrar, editar, excluir e desfazer manutenções do veículo, com custos e leitura de odômetro vinculada.

## Requirements

### Requirement: Registrar manutenção (RF-05, MAN-01, MAN-03)
O aplicativo SHALL permitir registrar, offline, uma manutenção com tipo (preventiva ou corretiva), categoria, descrição, data e hora, odômetro, custo de peças, custo de mão de obra, total, oficina e observações, com total obrigatório (aceita 0,00), peças e mão de obra opcionais, odômetro obrigatório e categorias: óleo e lubrificantes, filtros, pneus, freios, bateria, transmissão/relação, suspensão, revisão, elétrica, arrefecimento, funilaria, escapamento e outros.

#### Scenario: Manutenção preventiva completa
- **GIVEN** um veículo com última leitura de 27.664 km
- **WHEN** a pessoa registra uma troca de óleo preventiva com 28.000 km, peças R$ 120,00, mão de obra R$ 80,00 e total R$ 200,00
- **THEN** a manutenção é salva, aparece no histórico e a leitura de 28.000 km passa a ser a última

#### Scenario: Sem conexão
- **GIVEN** o aparelho sem rede e sem conta
- **WHEN** a pessoa registra uma manutenção
- **THEN** ela é salva localmente e listada imediatamente

#### Scenario: Valores obrigatórios
- **WHEN** o total, o odômetro, a categoria ou o tipo estão ausentes ou o valor é negativo
- **THEN** o salvamento é recusado com mensagem e nada é gravado

### Requirement: Valores monetários exatos (RN-07)
Os valores SHALL ser guardados em centavos inteiros, sem ponto flutuante, e exibidos em pt-BR (`R$ 1.234,56`).

#### Scenario: Soma
- **WHEN** peças `R$ 120,10` e mão de obra `R$ 79,90` são informadas
- **THEN** o total sugerido é `R$ 200,00` sem erro de arredondamento binário

### Requirement: Odômetro vinculado atômico (RF-10, RN-02)
Salvar, editar, excluir e desfazer exclusão de uma manutenção SHALL gravar ou alterar a leitura de odômetro vinculada na mesma transação, usando as regras existentes de sequência, retroatividade, conflito e correção explícita.

#### Scenario: Regressão recusada
- **GIVEN** leitura de 27.664 km em 20/12/2026
- **WHEN** a pessoa registra manutenção com 27.500 km em 21/12/2026 sem correção
- **THEN** é recusada com o mesmo diálogo de conflito do abastecimento e nada é gravado

#### Scenario: Correção explícita
- **WHEN** a pessoa escolhe registrar como correção e informa o motivo
- **THEN** a manutenção e a leitura são gravadas com o motivo

#### Scenario: Lançamento retroativo coerente
- **GIVEN** leituras de 27.000 km (10/12) e 27.600 km (20/12)
- **WHEN** a manutenção de 27.300 km em 15/12 é registrada
- **THEN** é aceita sem correção

#### Scenario: Falha na gravação
- **WHEN** a gravação da leitura falha
- **THEN** a manutenção também não é gravada

#### Scenario: Exclusão reversível
- **WHEN** a manutenção é excluída e depois desfeita
- **THEN** a leitura vinculada sai e volta junto, sem outros registros alterados

### Requirement: Editar e consultar
A pessoa SHALL poder editar todos os campos, consultar o histórico de manutenções por veículo, do mais recente ao mais antigo, e excluir com desfazer.

#### Scenario: Edição preserva o restante
- **WHEN** apenas a observação é editada
- **THEN** a leitura de odômetro não é reavaliada nem alterada

#### Scenario: Isolamento por conta e veículo
- **WHEN** outra conta ou outro veículo é aberto
- **THEN** manutenções alheias não aparecem nem podem ser alteradas

### Requirement: Migração e dados preservados
A migração do schema 5 para 6 SHALL apenas acrescentar estruturas e preservar todos os registros existentes.

#### Scenario: Atualização da 1.3.1
- **GIVEN** banco 1.3.1 com veículos, leituras, abastecimentos e postos
- **WHEN** o aplicativo 1.4.0 abre o banco
- **THEN** todos os registros permanecem idênticos e a lista de manutenções está vazia

### Requirement: Fora de escopo preservado
Esta capacidade SHALL NOT enviar dados a servidor, concluir lembretes automaticamente, criar lembretes sem ação explícita da pessoa nem registrar despesa financeira.

#### Scenario: Sem efeitos externos
- **WHEN** uma manutenção é salva
- **THEN** nenhuma requisição de rede, despesa financeira, conclusão automática ou criação automática de lembrete ocorre

### Requirement: Aviso de divergência de valores
O aplicativo SHALL avisar, sem bloquear, quando peças + mão de obra divergirem do total em mais de R$ 0,05.

#### Scenario: Divergência
- **WHEN** peças R$ 100,00, mão de obra R$ 50,00 e total R$ 160,00
- **THEN** exibe aviso e permite salvar

#### Scenario: Sem custo
- **WHEN** o total é 0,00
- **THEN** salva como serviço sem custo

### Requirement: Desfazer exclusão reavalia o odômetro
Desfazer a exclusão de uma manutenção ou de um abastecimento SHALL reavaliar a leitura vinculada na sequência atual, na mesma transação.

#### Scenario: Sem conflito
- **WHEN** a leitura continua coerente com o histórico atual
- **THEN** o registro e a leitura voltam juntos

#### Scenario: Com conflito
- **GIVEN** outro lançamento ocupou a sequência enquanto o registro estava excluído
- **WHEN** a pessoa desfaz a exclusão
- **THEN** o registro continua excluído, nada é alterado, a leitura não vira correção e a mensagem informa o motivo

### Requirement: Atalho opcional para próximo lembrete ao registrar manutenção (L4)
Ao concluir o salvamento de uma manutenção, o aplicativo SHALL oferecer uma ação opcional "Criar lembrete para a próxima manutenção", pré-preenchendo apenas veículo, categoria e descrição conhecidos, sem criar lembrete automaticamente e sem sugerir datas ou intervalos de manutenção.

#### Scenario: Ação opcional após salvar manutenção
- **WHEN** a pessoa salva uma manutenção da categoria "Óleo e lubrificantes"
- **THEN** o aplicativo oferece a opção de criar um lembrete para a próxima manutenção; se a pessoa aceitar, abre o cadastro de lembrete pré-preenchido com veículo, categoria e descrição, com data e odômetro-alvo em branco para preenchimento pela pessoa

#### Scenario: Ignorar atalho não cria lembrete
- **WHEN** a pessoa salva uma manutenção e não aciona o atalho de lembrete
- **THEN** nenhum lembrete é criado automaticamente e nenhum lembrete existente é concluído automaticamente
