# Validação visual A2.6 — evidências

Ambiente: emulador **Pixel8** (`emulator-5554`, Android 35), build debug de `src/mobile/tool/demo_financeiro.dart` (pacote `…meus_veiculos.debug`). Somente **repositório em memória e dados fictícios**; sem banco, backup, telas oficiais ou Samsung. Tamanho/densidade/fonte do emulador restaurados ao final (1080×2400, 420 dpi, fonte 1,0). O app oficial instalado no emulador não foi tocado.

Atualização (acabamento visual, aprovado): 09/10 refeitas — a duplicação "Pneus de invernPneus de invero" era **erro do roteiro ADB** (texto digitado duas vezes; o limite de 30 caracteres truncou), não do componente; teste `nome digitado uma vez…` confirma. Novos ajustes: Data/Hora empilhadas e cartões Combustível/Manutenção empilhados com fonte ampliada ou largura estreita; rótulos sem "(opcional)" truncado (nota única "Campos sem * são opcionais") e "Última leitura" completa fora do campo. `tool/demo_financeiro.dart` preservado com `tool/README.md` e guarda `test/estrutura/demo_isolado_test.dart` (não referenciado por lib/, Gradle ou pubspec). Evidências 31–36 e 20 refeitas.

Linha de base: **377 testes** (1.5.0+7). Branch financeira antes da validação: **506**. Após esta etapa: **519** (+13 de regressão).

## Defeitos encontrados e corrigidos
| # | Achado | Correção | Regressão |
|---|--------|----------|-----------|
| 1 | "＋ Nova categoria" ficava na lista filtrada: após uma escolha anterior, seta para baixo + Enter abria a criação indevidamente | Virou botão `Nova categoria` fora da lista, sempre visível | `categoria_teclado_test.dart` (nova busca após escolha; setas sem filtro; seta para cima; sem correspondência) |
| 2 | Texto digitado sem correspondência permanecia no campo enquanto a escolha antiga era mantida (mostrava "xyz", salvaria "Seguro") | `FocusNode` restaura o texto da categoria escolhida ao sair do campo | idem (Escape/Tab; descarte sem escolha) |
| 3 | Enter sem opção realçada chamava `onSelected(null)` e limpava a escolha | `null` é ignorado | idem |
| 4 | Distribuição (barras) com fonte 200% em 360 dp quebrava números ("R$ 1.42/0,00") e palavras ("Reembolso") | Layout empilhado (rótulo, barra, valor) quando a fonte é > 130% | `cartoes_financeiros_test.dart` |
| 5 | Legenda do gráfico estourava (overflow) em 360 dp com fonte 200% | `Flexible` no texto da legenda | idem (`takeException`) |
| 6 | Rótulo redundante "Reembolso (reembolso)" | Sufixo só quando o rótulo não diz "reembolso" | `cartoes_financeiros_test.dart` |
| 7 | Contraste: ação em azul primário (3,66:1 no fundo; 2,69:1 em diálogo) e erro vermelho em diálogo (3,66:1) | Ações financeiras em `azulClaro` (7,66:1 / 5,63:1); erro `#FCA5A5` (7,54:1) | `contraste_test.dart` |

## Teclado no emulador (adb `input keyevent`, Enter = 66)
Busca "pedag" → lista só com Pedágios (`03`); seta para baixo realça (`04`); **Enter real** confirma Pedágios sem abrir Nova (`05`); "seg" + Escape deixa o texto divergente (`06`) e Tab o restaura (`07`); Nova categoria só abre pelo botão (`08`–`10`). No teclado de software o Enter chega como "concluir" (IME), coberto nos testes por `TextInputAction.done`.

## Contraste (WCAG 2.x, valores reais do tema)
Texto/fundo 18,6; secundário/superfície 8,7; azulClaro/fundo 7,66; texto/botão azul 5,08; barras (âmbar 10,2, verde 7,5, rosa 5,9, roxo 5,7) ≥ 3. Sinal de variação (▲/▼, "+"/"−", "Saldo positivo", "(reembolso)") nunca depende só de cor.

## Pendências/observações (fora do escopo desta etapa — arquivos compartilhados)
- **Bordas de campos** do tema (`#344155`) têm 1,88:1 sobre o fundo e 1,65:1 sobre cartões (WCAG 1.4.11 pede 3:1). Vale ao app inteiro: decidir em change própria (`nucleo/visual/tema.dart`).
- **Ações de texto e erro em diálogos de outras telas** continuam usando o azul primário/vermelho do tema (mesmo problema do item 7).
- O campo "Nome" do diálogo de nova categoria não recebe foco automático (`CampoTexto` compartilhado não expõe `autofocus`).
- Histórico financeiro com fonte 200% em 360 dp: cabeçalho de filtros ocupa mais de uma tela antes da lista (rola junto). **Registrado na tarefa C.2** (filtros compactos/recolhíveis).
- Adaptações de fonte ampliada ficaram só nos componentes financeiros; `CampoNumero` (ajuda truncada) e `CampoDataHora` compartilhados não foram alterados — o formulário financeiro usa equivalentes locais. Alinhar com o compartilhado na integração/change de acessibilidade.
- Enter de **teclado físico** só foi verificado no emulador (os testes de widget cobrem a rota IME).

## Capturas (`uat/`)
01 menu · 02 despesa · 03–07 teclado/categoria · 08–10 nova categoria (diálogo, erro, criada) · 11 receita · 12 categorias · 13–14 histórico · 15–18 relatório (normal) · 20–21 tela pequena 360 dp · 31–38 fonte 200% (despesa, busca, categorias, histórico, relatório, distribuição, legenda).

## Etapa D — UAT parcial no emulador (2026-12-23, aceita)
Pixel8 (`emulator-5554`), pacote `.debug`, `adb install -r` sobre dados existentes (1.4.0 → 1.7.0), sem desinstalar nem limpar dados. Verificado manualmente: migração sem perda nem crash, registro de despesa avulsa, relatório (distribuição e gráfico "Gastos por mês" com três tipos). Capturas 40–42.

**Limitações aceitas:** não repetidos manualmente no emulador — receita, exclusão/desfazer, odômetro com conflito, backup v5 e restauração em instalação limpa, arquivo inválido, fonte 200%, leitor de tela e teclado. A cobertura destes itens é automatizada (`integracao_ui_test`, `formulario_financeiro_test`, `backup_financeiro_test`, `migracao_schema8_test`, `layout_ampliado_test`, `categoria_teclado_test`, `custo_evolucao_test`). Observação visual: em 360 dp o valor "R$ 250,00 · 33%" da distribuição quebra em duas linhas (aprovado nas etapas anteriores).
