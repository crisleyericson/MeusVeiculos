# Changelog

Formato baseado em [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/). Versões do aplicativo móvel (`src/mobile`): `nome+código` (versionName+versionCode).

## [1.7.0+9] - 2026-12-23

Gestão financeira (mudança `mobile-gestao-financeira`). Schema Drift 8 e backup formato 5: a atualização da 1.6.0 migra sem perda de dados.

### Adicionado
- Despesas avulsas (com categorias iniciais e personalizadas, odômetro opcional) e receitas (operacionais e reembolsos), com exclusão reversível, busca e filtros no histórico financeiro.
- Relatórios: despesas totais, saldo, custo bruto por km e resultado líquido por km (receitas − despesas), comparativos, distribuição por tipo e categoria.
- Gráfico "Gastos por mês" com combustível, manutenção e despesas avulsas empilhados, além do gráfico despesas × receitas.
- Backup formato 5 com despesas, receitas e categorias; formatos 1 a 4 continuam aceitos na restauração.

### Alterado
- O cartão "Custo por km" foi unificado ao painel financeiro (custo bruto por km inclui despesas avulsas).

## [1.6.0+8] - 2026-12-22

Lembretes e vencimentos (mudança `mobile-lembretes-e-vencimentos`). Schema Drift 7 e backup formato 4: a atualização da 1.5.0 migra sem perda de dados.

### Adicionado
- Lembretes por data, quilometragem ou ambos, com antecedência configurável, recorrência opcional, conclusão, exclusão reversível e histórico.
- Notificações locais Android (sem permissão `INTERNET`), com horário editável e reagendamento após reinício.
- Bloco de lembretes prioritários no Início, nos detalhes do veículo e ação opcional após registrar manutenção.
- Backup formato 4 com lembretes; formatos 1 a 3 continuam aceitos na restauração.

### Corrigido
- Restauração de backup preserva a revisão de critérios de lembretes existentes (F1).

## [1.5.0+7] - 2026-12-22

Relatórios e Indicadores. Schema Drift 6 e backup formato 3, inalterados: atualizar da 1.4.0 preserva os dados sem migração.

### Adicionado
- Tela de **Relatórios**, aberta pelo ícone no cabeçalho do Início, somente leitura:
  - filtros de veículo (ou todos, só para gastos e distribuição) e período mensal, anual, personalizado (a partir de 1990) ou tudo;
  - total registrado (abastecimentos + manutenções, sem despesas avulsas), consumo médio, distância, custo por km e comparativo com o período equivalente anterior;
  - gráficos de gastos por mês (rolagem horizontal acima de 12 meses), evolução do consumo e do odômetro, e distribuição por tipo e categoria, todos com alternativa acessível "Ver valores" e rótulos de acessibilidade;
  - sinalização de possíveis consumos atípicos (fora de 50%–200% da mediana, com 5 ou mais intervalos) sem alterar registros, com média alternativa opcional que vale para cada período separadamente;
  - suporte a fonte ampliada e rotação de tela.
- Cálculo de distância centralizado (`calcularDistancia`), com ajustes de odômetro e qualificação de estimada.
- Dependência `fl_chart`.

### Alterado
- O resumo mensal do Início usa o mesmo cálculo de distância dos Relatórios e mostra "Percorrido (estimado)" nos meses com ajuste de odômetro, o que pode mudar o valor exibido nesses meses.
- Cálculo mensal do Início mais rápido em históricos longos (busca binária e agrupamento por mês).
- Seletores de data de lançamentos e odômetro compartilham o limite mínimo de 1990 com os Relatórios.

### Mantido
- Funcionamento 100% offline; o build pessoal continua sem permissão `INTERNET`.
- Backup formato 3 (formatos 1 e 2 continuam aceitos na restauração).

## [1.4.0+6] - 2026-12-22

Gestão de manutenções (mudança `mobile-gestao-manutencoes`), schema 6 e backup formato 3.
