# Redesign da tela principal e identidade visual

**Situação: decisões aprovadas (proposta A com filtros da B; ícone 1; regra de consumo D-1). Implementação concluída na 1.3.0, aguardando aprovação para commit.**

## Why

Hoje a primeira tela é a garagem (lista de veículos). O uso diário pede o contrário: abrir o aplicativo e ver o veículo em uso, o odômetro, o que aconteceu e quanto custou. O aplicativo de referência (Drivvo) organiza tudo em torno do veículo selecionado; a análise com REA (`analise-rea.md`) separa o que foi confirmado do que é inferência. O ícone era o padrão do Flutter e os ambientes (Principal, Development, Staging, Debug) não se distinguiam na tela inicial do Android.

## What Changes

- **HOME-01:** tela inicial no veículo selecionado: seletor no cabeçalho (logotipo, apelido, fabricante, tipo e odômetro); histórico cronológico em linha do tempo contínua; navegação inferior (Histórico, Garagem, botão central de inclusão, Postos, Backup).
- **HOME-02:** resumo mensal com indicadores coloridos (gasto, distância, consumo médio, autonomia estimada, distância entre tanques cheios), **exibindo apenas os que têm dados suficientes**.
- **HOME-03:** pesquisa por texto e filtros por categoria (Tudo, Abastecimentos, Odômetro), inspirados na proposta B.
- **HOME-04 (revisado):** **seções de funcionalidades ainda inexistentes (lembretes, relatórios, serviços, despesas, receitas, documentos) não aparecem**, nem mensagens sobre funcionalidades futuras. Nenhum dado fictício no aplicativo.
- **HOME-05:** categorias com cor e ícone próprios; hoje abastecimento e odômetro. Novas categorias entram com seus módulos.
- **CON-01:** regra de consumo D-1 (ver `design.md`), com o campo opcional "Esqueci de registrar o abastecimento anterior" no abastecimento.
- **ICO-01:** ícone 1 (zigue-zague MV), adaptativo e monocromático, com selo DEV, STG e DBG; Principal sem selo.
- **MAR-01 (implementado):** logotipo resolvido por fabricante + tipo.

## Capabilities

### New Capabilities
- `tela-principal`: cabeçalho, resumo mensal, histórico, pesquisa, filtros, navegação.
- `icone-do-aplicativo`: ícone adaptativo e variantes por ambiente.

### Modified Capabilities
- `marcas-e-placa`: logotipo por fabricante e tipo.

## Fora de escopo

Cadastro de serviços, despesas, receitas, documentos e lembretes; relatórios; sincronização. Cópia de código, textos, imagens ou identidade do aplicativo de referência.

## Impactos e riscos

- **Schema 5:** coluna `esqueceu_anterior` (booleana, padrão falso) em `abastecimentos`; migração só adiciona a coluna, sem alterar dados. Backup continua na versão 2 de formato com campo opcional `esqueceuAnterior` (ausente = falso); backups da 1.1/1.2 restauram sem mudança.
- A asa da Honda é desenho próprio simplificado (a arte oficial não é livre); trocar se houver autorização.
- Quem passa para a 1.3.0 não volta para a 1.2.0 sem restaurar um backup (o schema 5 não é lido pela 1.2.0).
