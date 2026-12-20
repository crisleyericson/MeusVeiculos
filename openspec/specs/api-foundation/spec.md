# api-foundation Specification

## Purpose

Estabelece uma base local executável e testável para a API multiusuário, com contrato HTTP explícito e operações de Garagem isoladas por proprietário, sem substituir o uso offline existente do aplicativo.

## Requirements

### Requirement: A API deve possuir fundação local reproduzível
A solução SHALL permitir executar e testar a API em `src/api` como monólito modular com camadas separadas e persistência PostgreSQL local, sem depender de deploy.

#### Scenario: Inicialização local da API e do banco
- **WHEN** o desenvolvedor inicia a composição local aprovada
- **THEN** a API e o PostgreSQL ficam disponíveis e uma verificação automatizada comprova a comunicação entre eles

### Requirement: O contrato HTTP deve ser independente da persistência
A API SHALL publicar um contrato OpenAPI versionado para os casos de uso da fase, usando modelos de entrada e saída que não exponham entidades de persistência diretamente.

#### Scenario: Geração de cliente a partir do contrato
- **WHEN** um consumidor gera modelos usando o documento OpenAPI
- **THEN** os modelos representam o contrato público sem depender de tipos internos do ORM

### Requirement: A API deve preservar os identificadores sincronizáveis
Registros destinados à evolução offline-first SHALL usar identificadores globalmente únicos. IDs gerados pela API SHALL usar UUID v7 nativo do .NET 10 por meio de `Guid.CreateVersion7()`, sem usar UUID como cursor; identificadores offline já suportados SHALL ser preservados no contrato. O mapeamento de identificadores legados não suportados permanece obrigação da futura sincronização, sem ser declarado implementado nesta fase.

#### Scenario: Criação de registro com identificador global
- **WHEN** um veículo sincronizável é criado
- **THEN** seu identificador não depende da sequência local de outra conta ou dispositivo e pode ser correlacionado sem ambiguidade

### Requirement: O proprietário deve gerenciar seus veículos
A API SHALL permitir ao proprietário autenticado cadastrar, consultar, editar, definir como principal, inativar e recuperar veículos, preservando unicidade de placa e de veículo principal por proprietário.

#### Scenario: Operações válidas de Garagem
- **WHEN** o proprietário autenticado executa uma operação permitida sobre seu veículo
- **THEN** a alteração é validada, persistida e refletida no contrato sem afetar veículos de outra conta

#### Scenario: Entrada inválida não muta dados
- **WHEN** uma solicitação de veículo contém dados inválidos ou viola uma regra de domínio
- **THEN** a API rejeita a solicitação e nenhum dado é criado ou alterado
