# Tasks — mobile-relatorios-e-indicadores

> Artefatos e decisões R1–R8 aprovados em 22/12/2026. Sem commit, push, merge ou operação no Samsung sem autorização. UI e UAT apenas no `Pixel8` (`emulator-5554`, `adb -s`).

## 0. Pré-requisitos
- [x] 0.1 Aprovação dos artefatos e das decisões R1–R8.
- [x] 0.2 `flutter analyze` e `flutter test` base verdes na branch; registrar a contagem de testes.
- [x] 0.3 `fl_chart` (R2): verificar compatibilidade, alterar só dependências e lock; versão do app inalterada.

## 1. Domínio (Dart puro, `relatorios/dominio/`)
- [x] 1.1 `Periodo` (mensal, anual, personalizado, todo o histórico; limites inclusivos; período anterior equivalente). Testes: virada de mês/ano, ano bissexto, 23:59, personalizado inválido, equivalência de períodos em andamento (29/fev, mês curto).
- [x] 1.2 `calcularDistancia` compartilhada (R6): ajustes por regressão/correção, base anterior, estimada/indisponível. Testes: regressão, correção para cima/baixo importada, leitura repetida, limites do período, leitura única. `resumosMensais` passa a usá-la; testes existentes verdes e teste de paridade.
- [x] 1.3 Agregações: gastos, total registrado, distribuição (percentuais que fecham 100%), custo por km (aviso < 100 km; indisponível sem distância confiável), evolução do odômetro. Testes em centavos, sem ponto flutuante.
- [x] 1.4 Consumo do período reutilizando `intervalosDeConsumo`/`ResumoConsumo`; teste de paridade com `resumosMensais`; média ponderada.
- [x] 1.5 Atípicos (R8): mediana, limiares, mínimo de intervalos, média alternativa. Testes: poucos dados, limites exatos, registros intactos.
- [x] 1.6 Comparativo: períodos equivalentes (inclusive em andamento), referência zero sem percentual, todo o histórico.

## 2. Dados (`relatorios/dados/`)
- [x] 2.1 Carregador somente leitura que compõe `listarAbastecimentos`, `listarLeituras` e `ManutencoesLocais.listar` (um ou todos os veículos). Testes de integração com banco em memória: excluídos fora, desfazer exclusão, escopo de conta, correção de odômetro, veículo sem registros.
- [x] 2.2 Teste que garante schema 6 e nenhuma escrita (contagem de linhas e `atualizadoEm` inalterados).

## 3. Apresentação (`relatorios/apresentacao/`)
- [x] 3.1 `RelatoriosPage`: filtros de veículo e período, estados (carregando, sem veículo, sem registros).
- [x] 3.2 Cartões de indicadores com comparativo e rótulo "Total registrado no app" + aviso.
- [x] 3.3 Gráficos: evolução do consumo (com atípicos), gastos por mês (empilhado), distribuição, evolução do odômetro; toque, resumo `Semantics`, lista de valores.
- [x] 3.4 Estados indisponíveis com motivos. Testes de widget para cada estado e para o toque nos gráficos.

## 4. Ponto de entrada (R1)
- [x] 4.1 Uma linha em `inicio/**` em commit separado, descrevendo o motivo; teste de navegação.

## 5. UAT no emulador Pixel8 (`emulator-5554`)
- [x] 5.1 Confirmar o serial; instalar build debug no emulador; dados fictícios (sem backups reais).
- [x] 5.2 Roteiro executado: mensal/tudo, troca de veículo e "Todos", período vazio, correção de odômetro, atípico (marcador, tooltip e média alternativa), tooltips. Evidências em `uat/` (dados fictícios). **Rodada complementar (emulador):** exclusão e desfazer no Início com o relatório refletindo ao reabrir (R$ 506,63 após excluir; valor original após desfazer); Início mostra "Percorrido (estimado)" em meses com ajuste de odômetro; fonte 2x (cartões empilhados, eixos sem quebra, barras empilhadas), paisagem e rótulos de acessibilidade dos gráficos (`uiautomator dump`); "Ver valores" preservado. TalkBack interativo não executado (rótulos verificados pela árvore de acessibilidade). Configurações do emulador restauradas.

## 6. Qualidade e conclusão
- [x] 6.1 `flutter analyze` sem avisos; suíte completa; build.
- [x] 6.2 Revisão de código e de segurança por revisor independente (Codex): três rodadas; achados funcionais resolvidos (período personalizado, seletor a partir de Tudo, atípicos e comparativo, série completa, limite de 1990, desempenho mensal, motivo da correção) e nenhuma vulnerabilidade nova no diff incremental. Ressalva final do benchmark resolvida: a suíte tem só testes determinísticos de equivalência; o desempenho é medido em `benchmark/resumos_mensais_benchmark.dart`, não bloqueante e fora do `flutter test`. Medição indicativa contra o commit 990eaa8 (que já ordenava uma vez), mesma máquina e dados, mediana de 15 execuções: 5 anos ≈ 2,1x, 25 anos ≈ 6,3x, 60 anos ≈ 20,8x. Os números dependem do ambiente e não são resultado definitivo.
- [x] 6.5 Integração autorizada pelo responsável após a aprovação da revisão (merge na `main`, arquivamento e push). Versão do app mantida em 1.4.0+6 até a decisão de publicar a próxima.
