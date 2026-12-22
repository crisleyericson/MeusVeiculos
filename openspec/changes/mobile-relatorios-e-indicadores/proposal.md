# Relatórios e indicadores do veículo (mobile)

## Why

O aplicativo já registra odômetro, abastecimentos e manutenções, mas só mostra indicadores mensais resumidos na linha do tempo da tela inicial (`resumosMensais`). Não há visão por período, evolução histórica, comparação entre períodos, distribuição de gastos nem custo por quilômetro. O módulo de relatórios transforma os registros existentes em indicadores legíveis, sem criar dados novos.

Estado confirmado no diagnóstico (22/12/2026): worktree `D:\Projetos\MeusVeiculos-claude`, branch `feat/mobile-relatorios-e-indicadores`, base `bfc9849` (1.4.0+6, schema 6, backup formato 3), árvore limpa. O `pubspec.yaml` não possui biblioteca de gráficos. Nenhum código de relatórios existe.

## What Changes

- Nova tela dedicada de **Relatórios** com filtros de **veículo** e **período** (mensal, anual, personalizado e todo o histórico).
- Indicadores: consumo médio, evolução do consumo, gastos com abastecimentos, gastos com manutenções, **total registrado no aplicativo**, distribuição por categoria, custo por quilômetro, evolução do odômetro e **comparativo com o período anterior equivalente**.
- Gráficos interativos (toque exibe o valor) e legíveis, com alternativa textual/tabela.
- Estados vazios e indicadores **indisponíveis** com o motivo, sem estimativas enganosas.
- Sinalização de intervalos de consumo **atípicos**, sem alterar nem excluir nenhum registro.
- Somente leitura: reutiliza `listarAbastecimentos`, `listarLeituras` e `ManutencoesLocais.listar` (que já excluem registros apagados e respeitam o escopo da conta) e `intervalosDeConsumo`/`ResumoConsumo` (regra de tanque cheio a tanque cheio).

## Capabilities

### New Capabilities
- `relatorios-indicadores`: tela, filtros, estados, gráficos, comparativos e rótulos.
- `indicadores-calculo`: regras de cálculo (consumo, distância, custo por km, categorias, atípicos).

### Modified Capabilities
- `tela-principal`: a distância mensal passa a usar a função compartilhada de distância (R6), tratando correções de odômetro. Sem ajustes o valor não muda.

## Fora de escopo

Despesas avulsas (seguro, IPVA, estacionamento, multas etc.) e qualquer "custo total do veículo"; lembretes e notificações (módulo do Antigravity); exportação/compartilhamento de relatórios (PDF/CSV); metas e orçamentos; API e sincronização; alteração de schema, migrations ou formato de backup; instalação no Samsung, commit, push e merge.

## Restrições de coordenação (docs/coordenacao.md)

- Código novo em `lib/funcionalidades/relatorios/`; leitura de `registros`/`manutencoes` sem alterá-las.
- Sem migration, sem alteração em `banco_local.dart`, `tabelas/*` ou `backup/**`. Versão do aplicativo só na integração (não muda aqui). `fl_chart` autorizado (R2): altera apenas dependências e lock, verificando compatibilidade.
- Ponto de entrada de UI: uma linha em `inicio/**` em commit separado (R1).
- Testes de interface somente no emulador `Pixel8` (`emulator-5554`), com `adb -s emulator-5554` e dados fictícios. Nada no Samsung.

## Decisões pendentes

Nenhuma. R1–R8 aprovadas em 22/12/2026 (ver `design.md` §Decisões aprovadas). Implementação autorizada; commit, merge, push, arquivamento e Samsung continuam dependendo de autorização.
