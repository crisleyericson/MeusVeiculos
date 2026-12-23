# categorias-financeiras Specification

## Purpose

Oferecer categorias iniciais e personalizadas, pesquisáveis, para classificar despesas avulsas e receitas.

## Requirements

### Requirement: Categorias personalizadas
A pessoa SHALL poder criar categorias personalizadas de despesa e de receita, no próprio formulário ou em "Gerenciar categorias", com nome de 2 a 30 caracteres, capitalizado e único por conta e tipo, comparado sem diferença de acento ou caixa e também contra as categorias iniciais. As categorias SHALL ser isoladas por conta, funcionar offline e valer para todos os veículos da conta.

#### Scenario: Criar no formulário
- **WHEN** a pessoa aciona o botão "Nova categoria" em despesa e informa "Rastreador"
- **THEN** a categoria é criada, selecionada e passa a aparecer nos seletores de despesa

#### Scenario: Seletor pesquisável
- **WHEN** a pessoa digita parte do nome no campo Categoria (sem diferença de caixa ou acento, ex.: "pedagio")
- **THEN** a lista mostra só as categorias correspondentes; o botão "Nova categoria" fica fora da lista, sempre visível abaixo do campo

#### Scenario: Cancelar nova categoria
- **WHEN** a pessoa aciona "Nova categoria" e cancela
- **THEN** a categoria anteriormente escolhida é mantida

#### Scenario: Teclado nunca aciona Nova categoria
- **WHEN** a pessoa navega o seletor com setas, Enter, Escape ou Tab, com ou sem texto de busca
- **THEN** só categorias existentes são realçadas e escolhidas, a criação de categoria só abre pelo botão próprio, e o campo mostra sempre a categoria realmente escolhida (texto sem correspondência é descartado ao sair do campo)

#### Scenario: Nome duplicado
- **WHEN** a pessoa informa "seguro" ou "Rastreador " já existente
- **THEN** a criação é recusada com a mensagem de nome já usado

#### Scenario: Tipos separados
- **GIVEN** a categoria personalizada "Rastreador" de despesa
- **WHEN** a pessoa abre o seletor de receitas
- **THEN** "Rastreador" não aparece

### Requirement: Renomear e arquivar sem perder histórico
A pessoa SHALL poder renomear e arquivar categorias personalizadas; o aplicativo SHALL NOT permitir excluí-las definitivamente. Renomear SHALL refletir em todo o histórico, e arquivar SHALL ocultar a categoria dos seletores de novos lançamentos mantendo os lançamentos, filtros e relatórios. Arquivadas SHALL poder ser reativadas. As categorias iniciais SHALL NOT ser alteradas.

#### Scenario: Renomear
- **GIVEN** 5 despesas na categoria "Rastreador"
- **WHEN** a pessoa a renomeia para "Rastreamento"
- **THEN** as 5 despesas e os relatórios passam a mostrar "Rastreamento"

#### Scenario: Arquivar em uso
- **WHEN** a pessoa arquiva uma categoria usada por lançamentos
- **THEN** os lançamentos continuam visíveis e somados, a categoria some dos seletores de novos lançamentos e pode ser reativada

#### Scenario: Editar lançamento de categoria arquivada
- **WHEN** a pessoa edita uma despesa cuja categoria foi arquivada
- **THEN** a categoria é mantida e continua válida; trocar para outra categoria é permitido, e voltar à arquivada não é

#### Scenario: Categorias iniciais protegidas
- **WHEN** a pessoa abre "Gerenciar categorias"
- **THEN** as iniciais aparecem sem ações de renomear ou arquivar
