# Tasks

**Implementado na 1.3.0 (sem commit). Cada entrega foi validada por testes e `flutter analyze`.**

## 0. Preparação (feito)
- [x] 0.1 Análise REA com evidências e inferências (`analise-rea.md`).
- [x] 0.2 Propostas renderizadas de tela e de ícone (`evidencias/redesign-home/`).
- [x] 0.3 Aprovação: proposta A + filtros da B, ícone 1, regra D-1.

## 1. Logotipo por fabricante e tipo (MAR-01)
- [x] 1.1 `Marca.logoPara(tipo)`; Honda moto usa `honda-moto.png`; sem tipo, logotipo padrão.
- [x] 1.2 Todos os pontos de exibição passam o tipo; teste de catálogo/asset.
- [ ] 1.3 Substituir a asa simplificada pela arte oficial, se houver autorização.
- [ ] 1.4 Verificar outros fabricantes com logotipo distinto por tipo (candidatos: Peugeot, BMW/Motorrad, Suzuki, Yamaha): hoje usam o mesmo logotipo; sem variante, o padrão vale.

## 2. Ícones (ICO-01)
- [x] 2.1 Vetores adaptativos (fundo, primeiro plano, monocromático) do ícone 1; PNG legado para API < 26.
- [x] 2.2 Recursos por build type com selos DEV, STG, DBG (profile usa DBG); principal sem selo.
- [x] 2.3 Ícone padrão do Flutter removido; conferido no emulador (principal, DEV, STG, DBG).

## 3. Casca e navegação (HOME-01)
- [x] 3.1 `InicioShell`/`InicioPage` como tela inicial; Histórico, Garagem, botão central, Postos, Backup.
- [x] 3.2 Seletor de veículo no cabeçalho; Garagem na segunda aba e no seletor.
- [x] 3.3 Seções de funcionalidades inexistentes ocultas (sem Relatórios nem Lembretes).

## 4. Histórico unificado (HOME-01, HOME-05)
- [x] 4.1 `EventoHistorico` (abastecimento, leitura), agrupamento por mês, linha do tempo, cor e ícone por categoria.
- [x] 4.2 Valor à direita; tocar no abastecimento abre editar/excluir com desfazer.

## 5. Consumo e resumo mensal (HOME-02, CON-01)
- [x] 5.1 Domínio D-1 com testes (referência, parciais, esquecido, ordenação, média ponderada, autonomia, entre cheios).
- [x] 5.2 Schema 5 `esqueceuAnterior`, campo no formulário de abastecimento, backup opcional compatível; testes de migração 4→5 e de backup antigo.
- [x] 5.3 Cabeçalho do mês com indicadores coloridos, só com dados.

## 6. Pesquisa e filtros (HOME-03)
- [x] 6.1 Busca por texto e filtros Tudo, Abastecimentos, Odômetro. (Filtro por período: fora desta entrega.)

## 7. Inclusão rápida (HOME-01)
- [x] 7.1 Folha do botão central: abastecer e atualizar odômetro.

## 8. Correções pré-consolidação (backup e histórico)
- [x] 8.1 Restaurar com "substituir" um backup v1 sem odômetro inicial remove a leitura inicial antiga.
- [x] 8.2 Mesclagem de backup valida a ordem cronológica do odômetro; leituras e abastecimentos fora de ordem são descartados e **informados** na prévia e no resultado ("Lançamentos não restaurados…").
- [x] 8.3 Postos que só diferem por maiúsculas são unificados na restauração, sem recusar o arquivo.
- [x] 8.4 Voltar de Postos recarrega o histórico.
- [x] 8.5 "Desfazer" trata erro (aviso) e erro de recarga não vira erro de exclusão.
- [x] 8.6 Busca por km aceita separador de milhar (`12.345`).
- [x] 8.7 Busca por "parcial" e "tanque cheio".
- [x] 8.8 Testes de regressão: `regressoes_backup_test.dart`, `inicio_page_test.dart`, `consumo_historico_test.dart`.

## 9. Fechamento
- [x] 9.1 `flutter analyze` limpo e suíte completa; ensaio 1.2.0→1.3.0 no emulador, capturas em `evidencias/redesign-home/capturas-reais/` (placa borrada).
- [x] 9.2 Revisão de código e de segurança (sem achados bloqueantes); varredura de segredos e dados pessoais; placa real substituída por exemplo nos testes e specs.
- [x] 9.3 Autorizados pelo usuário: commits, push, merge na main e instalação no Samsung (com backup antes, validação offline em modo avião).
