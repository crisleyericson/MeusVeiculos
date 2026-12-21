# Análise do aplicativo de referência (REA)

Artefato: `Drivvo.apks` → `base.apk` (SHA-256 `9fbc67c313d26657a967c0436da3f748f4a59a6b96650468449f9b3aa9b1bff6`), pacote `br.com.ctncardoso.ctncar` 14.3. Ferramentas: REA 7.0.0 com JADX 0.8.0 (funcionando) e `aapt2` do SDK. O **apktool não está instalado** (`REA_APKTOOL_COMMAND` ausente): strings e layouts vieram do `aapt2 dump resources`, em inglês (idioma padrão do APK base). Análise estática; nada foi executado. O print de 21/12/2026 (18:00) é a única evidência visual.

> **Correção:** `Downloads\drivvo.apk` é o Aptoide (`cm.aptoide.pt`), não o Drivvo. O JADX não estava ausente nesta sessão.

## Fatos confirmados

| # | Fato | Evidência |
|---|---|---|
| F1 | Tela principal = `InicioActivity`; layout `inicio_activity`. | manifesto/JADX |
| F2 | O histórico é composto por layouts próprios: `historico_hero_v2` (cabeçalho), `historico_lembretes_v2` e `historico_lembrete_card_v2` (lembretes), `historico_mes_v2` (agrupador de mês), `historico_item_v2` (lançamento), `historico_devolutiva_v2` (retorno após abastecer), `historico_inicio_v2` ("Start of the road"), `historico_fantasma_v2`. | `aapt2 dump resources` |
| F3 | A linha do tempo vertical é uma view própria, `TrilhoPontilhado` (trilho pontilhado). Botão central é `SpeedDialFab`. | JADX (classes) |
| F4 | Cada categoria tem cor e círculo próprios: abastecimento, serviço, despesa, receita, leitura e lembrete (`color/ab_*`, `drawable/bola_*`). | recursos |
| F5 | Abastecimento aceita até **três combustíveis** por lançamento, cada um com preço, volume, total, "sem custo" e **tanque cheio** próprios; há desconto e "esqueceu o abastecimento anterior". | `AbastecimentoDTO.f()` (colunas `TanqueCheio`, `TanqueCheioDois/Tres`, `EsqueceuAnterior`, `Desconto`, `SemCusto*`) |
| F6 | O total do abastecimento = soma dos três totais − desconto; a parcela de desconto por combustível é proporcional ao seu valor. | `AbastecimentoDTO.A()` e `t()` |
| F7 | Textos do app: "Marque tanque cheio ao abastecer para ver seu consumo aqui"; "Há um abastecimento esquecido no meio, então este número pode estar errado"; comparação com "seus últimos 5"; "Autonomia real do tanque", "%1$s por tanque cheio"; "Distância por dia"; "Intervalo entre abastecimentos"; "Maior gasto do mês"; "Custo por km". | `strings` |
| F8 | Primeiro abastecimento não gera consumo ("o consumo aparece a partir do próximo"). | strings `devolutiva_primeiro*` |
| F9 | Odômetro só cresce: erros por data/faixa ("o odômetro deve estar entre X e Y"), aviso de valor muito acima do último. | strings `erro_odometro_*`, `aviso_odometro_suspeito*` |
| F10 | Lembretes por distância e/ou data ("o que vier primeiro"), repetição, e sugestões prontas (seguro, licenciamento, impostos, óleo, revisão, rodízio). | strings `lembrete_sugerido_*` |
| F11 | Há 12 unidades de consumo (km/L, L/100 km, mpg, etc.) e pesquisa no histórico ("serviço, despesa, tipo, posto"). | strings `consumo_01..12`, `buscar_no_historico` |
| F12 | No print: seletor integrado ao cabeçalho ("Honda Moto · 27664 km", logotipo da asa), lembretes horizontais com prazo em km e dias, cartão do mês (R$, km, km/L, autonomia), linha do tempo com ícones coloridos, valores à direita, navegação com 5 posições e botão central. | print |

## Inferências (não confirmadas por código)

| # | Inferência | Base |
|---|---|---|
| I1 | Consumo é calculado entre abastecimentos de **tanque cheio** consecutivos, somando o volume dos parciais no meio. | F5, F7, F8 (a fórmula exata não foi localizada: o código está ofuscado em `defpackage.*`) |
| I2 | "Autonomia real do tanque" (139 km no print) = distância média entre tanques cheios, não capacidade × consumo. | texto "per full tank"; o print mostra km por tanque cheio |
| I3 | Abastecimento com "esqueceu anterior" não entra na média e exibe o aviso. | F5, F7 |
| I4 | Distância do mês = diferença entre o maior e o menor odômetro registrados no mês (94 km no print com odômetro 27.570 → 27.664). | print, coerência numérica |
| I5 | A média "últimos 5" compara o consumo atual com os 5 anteriores. | F7 |
| I6 | O resumo do mês soma todas as categorias de despesa (R$ 894,35 > soma dos abastecimentos visíveis). | print |

## Não determinado

Fórmula exata de consumo e de parciais, arredondamentos, regra de agrupamento por mês no fuso local, e o conteúdo real de `qm3`/`t34` (agregadores por combustível). Localizar exigiria seguir `defpackage.c` (DAO de abastecimentos) até as telas de relatório.

## O que isso muda no MeusVeiculos

Usa-se o Drivvo só como inspiração funcional. As regras de cálculo acima (I1–I6) **não** são adotadas por herança: viram a decisão D-1 em `design.md`, para aprovação.
