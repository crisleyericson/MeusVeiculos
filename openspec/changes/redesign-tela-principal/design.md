# Design

Aprovado: **proposta A (Linha do tempo) com filtros por categoria da B**, indicadores mensais coloridos, tipografia secundária um pouco maior, valores à direita; **ícone 1**. Propostas renderizadas: `evidencias/redesign-home/telas.png` e `icones.png`.

## Identidade

Tokens existentes em `Visual` (`tema.dart`): fundo `#080D15`, superfície `#161C27`, azul `#075BFF`, azul claro `#60A5FA`, Manrope. Cores de categoria novas (próprias, sem copiar a referência): abastecimento `#FBBF24`, serviço `#A78BFA`, despesa `#FB7185`, receita `#34D399`, documentos `#22D3EE`, odômetro `#94A3B8`. Cada categoria tem ícone e cor; cor nunca é o único sinal (rótulo e ícone sempre presentes).

## Arquitetura

- `funcionalidades/inicio/`: `InicioShell` (abas Histórico e Garagem, botão central, Postos e Backup), `InicioPage` (cabeçalho, filtros, busca, linha do tempo), `linha_do_tempo.dart` (cabeçalho do mês e lançamento), `categorias.dart` (cor e ícone).
- Domínio puro em `inicio/dominio/`: `consumo.dart` (`intervalosDeConsumo`, `ResumoConsumo`) e `historico.dart` (`EventoHistorico`, filtros, `resumosMensais`). Sem dependência de Flutter.
- Veículo selecionado: começa no principal; trocar no seletor vale só para a sessão.
- Schema 5 e campo opcional de backup (ver abaixo).

## Regras de cálculo (D-1, aprovada)

- Abastecimentos de **tanque cheio a tanque cheio**. O primeiro tanque cheio só estabelece a referência.
- Abastecimentos parciais entre dois cheios **acumulam** os litros do intervalo.
- Abastecimento anterior esquecido (`esqueceuAnterior`) **invalida** o intervalo que termina nele; o próximo tanque cheio vira nova referência. Intervalo com distância não positiva é descartado.
- **Consumo médio** = distância total válida ÷ litros totais válidos (média ponderada, não média das médias).
- **Autonomia estimada** = consumo médio × capacidade do tanque; só aparece com consumo e capacidade cadastrada.
- **Distância entre tanques cheios** = distância real média entre abastecimentos completos, apresentada separadamente da autonomia.
- **Distância do mês** = maior odômetro do mês − leitura anterior ao mês (ou a primeira do mês), só se positiva. **Gasto** = soma dos totais, em centavos inteiros.
- Não há regra de troca de combustível (não aprovada).

## Estados vazios e seções ocultas

Sem veículo: convite ao primeiro cadastro. Veículo com lançamentos: só os indicadores com dados suficientes. Funcionalidades inexistentes (lembretes, relatórios, categorias futuras) **não são exibidas** e não há texto sobre elas. Nenhum valor fictício.

## Segurança e offline

Tudo local; nenhuma permissão nova; pesquisa só em memória sobre dados do veículo selecionado. O ícone não carrega dados do usuário.

## Ícones por ambiente

`buildTypes` já separam os ambientes (`debug`, `development`, `staging`, `pessoal`, `release`). Conjunto de recursos por build type em `src/<tipo>/res/`: `mipmap-anydpi-v26/ic_launcher.xml` (adaptativo + monocromático Android 13), `drawable/ic_launcher_foreground.xml` (vetor) e selo DEV/STG/DBG no primeiro plano. `pessoal` e `release` usam o principal. Troca do rótulo do app por ambiente é opcional (não proposta aqui).

## Rollback

Reverter o commit restaura a garagem como tela inicial. Há migração de schema 4→5 (coluna nova com padrão falso); o rollback do app exige restaurar backup.
