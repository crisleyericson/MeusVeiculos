# historico-financeiro Specification

## Purpose

Listar, filtrar e buscar despesas e receitas por veículo, período, tipo e categoria, com totais e saldo.

## Requirements

### Requirement: Histórico financeiro por veículo
O aplicativo SHALL oferecer, por veículo, um histórico financeiro cronológico (mais recente primeiro) com combustível, manutenções, despesas e receitas, cabeçalho com despesas, receitas e saldo do filtro atual, filtros por tipo, período e categoria e busca por texto, funcionando offline. Lançamentos SHALL distinguir despesa de receita por sinal, ícone e rótulo, e não apenas por cor.

#### Scenario: Extrato completo
- **GIVEN** abastecimentos, manutenções, despesas e receitas do veículo
- **WHEN** a pessoa abre o histórico financeiro
- **THEN** todos aparecem em ordem decrescente de data com sinal "−" nas saídas e "+" nas entradas

#### Scenario: Filtros e totais
- **WHEN** a pessoa filtra por "Despesas" e pelo mês de dezembro
- **THEN** a lista e o cabeçalho mostram somente despesas avulsas do mês e o total correspondente

#### Scenario: Busca
- **WHEN** a pessoa busca "seguradora"
- **THEN** aparecem lançamentos cujo estabelecimento, descrição, categoria, observação ou forma de pagamento contenham o texto

#### Scenario: Edição a partir do extrato
- **WHEN** a pessoa toca em uma despesa, receita, manutenção ou abastecimento
- **THEN** abre o formulário do respectivo tipo, com exclusão e desfazer

#### Scenario: Estado vazio
- **GIVEN** um veículo sem lançamentos
- **WHEN** a pessoa abre o histórico financeiro
- **THEN** a tela explica como registrar despesa ou receita e oferece as ações

### Requirement: Acessibilidade e temas da gestão financeira
As telas de despesas, receitas, categorias, histórico financeiro e os novos cartões de relatório SHALL funcionar no tema escuro atual (o tema claro global está fora do escopo) com contraste mínimo de 4,5:1 para texto, alvos de toque de pelo menos 48 dp, rótulos semânticos com valor e tipo por extenso e escala de fonte de até 200% sem corte de conteúdo.

#### Scenario: Leitor de tela
- **WHEN** o leitor de tela foca um lançamento de despesa
- **THEN** anuncia tipo, categoria, descrição, valor em reais e data

#### Scenario: Fonte ampliada
- **WHEN** a escala de fonte do sistema é 200%
- **THEN** formulários e extrato permanecem utilizáveis sem texto cortado
