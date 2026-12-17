# Spec Delta

## Purpose

Garante que identidade autenticada, propriedade e isolamento sejam aplicados no servidor em cada operação, impedindo acesso cruzado entre contas mesmo quando o cliente manipula identificadores.

## ADDED Requirements

### Requirement: A autorização deve derivar a identidade autenticada
O servidor SHALL derivar o usuário da autenticação, negar acesso por padrão e verificar a propriedade do recurso em toda consulta, mutação e operação remota prevista, sem confiar apenas em IDs fornecidos pelo cliente.

#### Scenario: Consulta de recurso de outra conta
- **WHEN** uma pessoa autenticada solicita um veículo pertencente a outra conta
- **THEN** a API nega o acesso sem revelar dados do recurso

#### Scenario: Manipulação de identificador
- **WHEN** uma solicitação substitui um identificador próprio por identificador de outra conta
- **THEN** a API rejeita a operação e não altera nenhum recurso

### Requirement: O dispositivo deve preservar o isolamento local entre contas
O fluxo de identidade SHALL manter credenciais e operações offline pendentes vinculadas à conta original, exigindo reautenticação apropriada para recuperar acesso e impedindo exposição a outra conta no mesmo dispositivo.

#### Scenario: Troca de conta com pendências protegidas
- **WHEN** alguém troca de conta enquanto existem operações pendentes da conta anterior
- **THEN** as pendências permanecem protegidas e não são exibidas nem executadas no contexto da nova conta

### Requirement: O isolamento deve ser comprovado por testes negativos
A entrega SHALL incluir testes que demonstrem negação por padrão e isolamento entre pelo menos duas contas para consultas e alterações de recursos.

#### Scenario: Teste negativo entre duas contas
- **WHEN** a conta B tenta ler, editar, inativar ou recuperar veículo da conta A
- **THEN** todas as operações são negadas e os dados da conta A permanecem inalterados
