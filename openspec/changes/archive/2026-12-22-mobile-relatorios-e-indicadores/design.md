# Design — mobile-relatorios-e-indicadores

## Contexto reaproveitado (diagnóstico)

| Necessidade | Já existe | Uso |
|---|---|---|
| Consumo tanque cheio a tanque cheio | `intervalosDeConsumo`, `IntervaloConsumo`, `ResumoConsumo` (`inicio/dominio/consumo.dart`) | Reutilizar sem copiar; GNV, "esqueci o anterior" e distância ≤ 0 já são descartados |
| Resumo mensal | `resumosMensais` (`inicio/dominio/historico.dart`) | Não duplicar; ver R6 sobre a distância |
| Registros excluídos | `excluidoEm.isNull()` e `escopoDe` em `listarAbastecimentos`, `listarLeituras`, `ManutencoesLocais.listar` | Reutilizar; nenhuma consulta nova |
| Valores monetários | centavos inteiros (RN-07); `formatarReais`, `formatarDecimal`, `formatarOdometro` | Reutilizar |
| Categorias | `CategoriaManutencao`, `Combustivel` | Distribuição |
| Cores | `Visual` (`nucleo/visual/tema.dart`), `corGasto`, `corConsumo`, `corDistancia` (`inicio/apresentacao/categorias.dart`) | Mesma identidade dos cartões do Início |
| Gráficos | **Nada** no `pubspec.yaml` | Decisão R2 |

Offline: tudo local. Escopo de conta: herdado dos repositórios. Nenhum dado novo é gravado.

## Arquitetura

```
lib/funcionalidades/relatorios/
  dominio/   periodo.dart, indicadores.dart, distancia.dart, atipicos.dart, comparativo.dart   (Dart puro)
  dados/     carregador_relatorio.dart   (compõe os 3 repositórios existentes; só leitura)
  apresentacao/ relatorios_page.dart, filtros, cartoes, graficos/, estados vazios
```

- **Domínio puro e testável**: recebe listas (`Abastecimento`, `Leitura`, `Manutencao`) e um `Periodo`; devolve um `Relatorio` imutável. Sem Flutter, sem banco.
- **Carregador**: busca as listas do veículo escolhido uma vez e entrega ao domínio; trocar período recalcula em memória (sem nova consulta). Volume pessoal (centenas de registros) dispensa paginação e índices, logo **sem migration**.
- **Apresentação**: `StatefulWidget` com o mesmo padrão de `InicioPage` (carregar, atualizar); sem gerenciador de estado novo.

## Regras de cálculo (resumo; requisitos em specs/indicadores-calculo)

- **Período**: intervalo de dias inclusivo no fuso local, `[início do dia inicial, início do dia seguinte ao final)`. Mensal e anual navegam por mês/ano; personalizado exige início ≤ fim; "todo o histórico" vai do primeiro ao último lançamento.
- **Consumo do período**: intervalos de `intervalosDeConsumo` cujo tanque cheio de fechamento cai no período (mesma regra do Início). A média é Σdistância ÷ Σlitros (`ResumoConsumo`), nunca média de médias. Evolução: um ponto por intervalo.
- **Gastos**: abastecimentos (`totalCentavos`, inclui GNV e parciais) + manutenções (`totalCentavos`) do período. **Total registrado no aplicativo = soma dos dois**; o rótulo nunca diz "custo do veículo" nem "custo total".
- **Distribuição**: primeiro nível Combustível × Manutenção; segundo nível por `Combustivel` e por `CategoriaManutencao`, em barras horizontais ordenadas, percentuais calculados sobre centavos com arredondamento que fecha 100%.
- **Distância válida** (base do custo por km e do odômetro): ver R6.
- **Custo por km**: total registrado do período ÷ distância válida; também o custo apenas de combustível por km. Indisponível se não houver distância válida (R7).
- **Comparativo**: cada indicador é comparado com o período anterior equivalente (mês anterior, ano anterior ou a mesma quantidade de dias imediatamente antes); mostra valor anterior e variação percentual; se um dos lados for indisponível, mostra "sem base para comparar". Setas e rótulos textuais; não usa vermelho/verde como único sinal.
- **Atípicos**: ver R8.

## Gráficos e acessibilidade

Linha para evolução do consumo e do odômetro, barras para gastos por mês e distribuição, mais um gráfico de barras empilhadas combustível × manutenção por mês. Toque/arrasto exibe valor, data e (no consumo) o abastecimento de origem; pontos atípicos têm marcador distinto (forma, não só cor). Cada gráfico tem resumo textual (`Semantics`) e tabela alternativa acessível por "ver valores". Poucos pontos (<2) mostram estado indisponível em vez de uma linha vazia. Tema escuro existente, fonte Manrope, alvos de toque ≥ 48 dp.

## Estados

Sem veículos; veículo sem registros; período sem registros; consumo indisponível (menos de dois tanques cheios válidos no período, com motivo: "só há N tanque(s) cheio(s)", "intervalos com GNV ou 'esqueci o anterior' são ignorados"); custo por km indisponível; odômetro com menos de duas leituras; comparativo sem base. Cada um com texto objetivo; nenhum valor é preenchido por estimativa.

## Segurança e privacidade

Sem rede, sem nova permissão, sem dados fora do aparelho, sem log de valores. Respeita o escopo da conta já aplicado pelos repositórios. Nada é gravado.

## Alternativas rejeitadas

- **Nova tabela/índices de agregação**: exige migration (proibido nesta etapa) e é desnecessário para o volume.
- **Recalcular consumo próprio**: duplicaria `intervalosDeConsumo`.
- **Média das médias mensais**: distorce o consumo; usa-se Σ km ÷ Σ L.
- **Estimar distância/consumo por interpolação**: viola "sem estimativas enganosas".
- **Rótulo "custo do veículo"**: enganoso sem despesas avulsas.

## Migração e rollback

Sem schema, sem backup, sem dados persistidos. Rollback = remover o módulo e a linha do ponto de entrada. Os filtros não são persistidos (abre com veículo principal e mês atual).

## Decisões aprovadas (22/12/2026)

| ID | Decisão |
|---|---|
| R1 | Atalho no cabeçalho do Início, isolado em commit próprio. O arquivo compartilhado (`inicio/**`) é alterado com o mínimo de linhas; conflito com o Antigravity é resolvido na integração. |
| R2 | `fl_chart` autorizado, após verificar compatibilidade com as dependências existentes. Só `dependencies` e o lock mudam; **a versão do aplicativo não muda**. Commit separado quando autorizado. |
| R3 | Um veículo por vez para consumo, distância, odômetro e custo por km. "Todos os veículos" apenas para gastos e distribuição financeira. |
| R4 | Mensal, anual, personalizado e todo o histórico; padrão = veículo principal + mês atual; filtros não persistem. |
| R5 | Comparar períodos **realmente equivalentes**, inclusive em andamento: mês em andamento × os mesmos dias do mês anterior (limitado ao último dia do mês anterior); ano em andamento × 1º/jan até o mesmo dia/mês do ano anterior (29/fev → 28/fev); personalizado × mesma quantidade de dias imediatamente antes; períodos concluídos × período anterior completo. Referência zero ou indisponível → **sem variação percentual** (mostra o valor anterior e "sem referência"). |
| R6 | Distância centralizada em função única (`calcularDistancia`), usada também por `resumosMensais` para manter consistência com o Início. Regra detalhada abaixo; não é a simples soma de variações positivas. |
| R7 | Custo por km com distância válida e confiável > 0; abaixo de 100 km exibe aviso de "amostra pequena"; sem distância confiável, indisponível. |
| R8 | Heurística 50%–200% da mediana de km/L dos intervalos válidos do próprio veículo (histórico completo), mínimo de 5 intervalos. Rótulo "possível consumo atípico" (não "erro"). Média original por padrão; ao ignorar atípicos, a média alternativa é ponderada (Σ km ÷ Σ L dos intervalos restantes) e identificada. Nada é alterado. |

Desenvolvimento e calibração usam apenas dados fictícios.

### Cálculo da distância (R6)

Entrada: leituras vigentes (não excluídas) do veículo e o período `[início, fim)`.

1. Ordenar por data/hora (empate: ordem de criação existente, km crescente).
2. Base = última leitura **estritamente antes** do início; sem ela, a base é a primeira leitura dentro do período.
3. Para cada leitura seguinte, dentro do período: se a leitura **não** é correção e `km ≥ anterior`, soma `km − anterior` (leitura repetida soma 0). Se é **correção** (`motivoCorrecao` presente, inclusive importada) ou `km < anterior` (regressão), é **ajuste**: soma 0 e o km novo vira a base, pois o deslocamento entre as duas leituras não é determinável.
4. Resultado: `DistanciaPeriodo{km, ajustes}`. `ajustes > 0` ⇒ distância **estimada** (pode estar subestimada) e exibida com aviso; menos de uma variação possível (sem base e < 2 leituras) ⇒ **indisponível**.
5. Custo por km e comparativos que dependem de distância **não** usam distância estimada; mostram o motivo.

Sem ajustes, o resultado coincide com `máximo − base` do Início (teste de paridade); com ajustes o Início passa a exibir a distância estimada pela mesma função.
