# Odômetro, combustíveis e abastecimentos

**Situação: implementada na 1.2.0+3; aguardando aprovação visual e instalação no Samsung.**

## Why

A versão 1.1.0 só guarda o cadastro do veículo e o odômetro inicial. Falta o uso diário: acompanhar a quilometragem e lançar o abastecimento no posto, sem rede.

## What Changes

- **GAR-05:** odômetro atual, leituras avulsas, histórico e correção explícita (RF-10, RN-02).
- **GAR-06:** tipo (carro ou motocicleta), combustíveis compatíveis e capacidade do tanque.
- **ABA-01:** registro de abastecimentos (RF-02).
- **ABA-02:** histórico, edição e exclusão reversível (RN-06).
- **ABA-03:** cálculo do terceiro valor entre quantidade, preço e total.
- **ABA-04:** cadastro e seleção de postos.
- **Placa:** máscara automática e exibição formatada.
- **Marcas:** seletor pesquisável com logotipo, filtrado por carro ou moto, offline.

## Capabilities

### New Capabilities

- `odometro`: leituras e odômetro atual.
- `combustiveis-do-veiculo`: tipo, combustíveis e capacidade.
- `abastecimentos`: registro, cálculo e histórico.
- `postos`: cadastro e seleção.
- `marcas-e-placa`: catálogo de fabricantes e máscara de placa.

### Modified Capabilities

- `backup-local`: formato 2, que continua restaurando arquivos do formato 1.
- `atualizacao-preservando-dados`: migração do schema 3 para o 4.

## Fora de escopo

Consumo, custo por km e autonomia (CON); recarga elétrica; catálogo e sugestão de modelos; mais de um combustível no mesmo lançamento; despesas; manutenções; lembretes; sincronização; API; Production.

## Impacto

- `src/mobile`: schema 4, repositórios, telas, backup.
- Contratos públicos da API: nenhum.

## Riscos

- Migração sobre o app em uso: o build `pessoal` não permite voltar de versão. Backup antes, ensaio no emulador e instalação só com aprovação.
- Um backup no formato 2 não é aceito pela 1.1.0.
- Os logotipos são marcas registradas, usadas só para identificar o veículo; o repositório é público.
