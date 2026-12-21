# atualizacao-preservando-dados Specification

## Purpose
Atualizar o aplicativo instalado sem perder os dados do aparelho.

## Requirements

### Requirement: Atualização sobre o app instalado (FUN-02)
O build de uso pessoal SHALL usar o `applicationId` e o certificado do app instalado, com `versionCode` maior.

#### Scenario: Instalação por cima
- **GIVEN** o app anterior instalado com veículos cadastrados
- **WHEN** o build pessoal é instalado sem desinstalar
- **THEN** a instalação é aceita e os veículos continuam na garagem

### Requirement: Migração sem perda (FUN-03)
A migração SHALL preservar todos os registros e valores das versões anteriores e SHALL ser testada a partir de cada uma.

#### Scenario: Banco do app instalado
- **GIVEN** um banco no schema 2 com veículos ativos, inativos e principal
- **WHEN** o app atual o abre
- **THEN** todos os valores são mantidos e os registros ficam sem proprietário

### Requirement: Atualização com aprovação
O app original SHALL ser atualizado somente depois de apresentado o plano de preservação e dada a aprovação.

#### Scenario: Sem aprovação
- **WHEN** não há aprovação registrada
- **THEN** o pacote original permanece como está
