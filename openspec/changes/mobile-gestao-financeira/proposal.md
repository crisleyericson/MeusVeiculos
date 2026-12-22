# Gestão financeira: despesas e receitas por veículo (1.7.0+9)

> **Status: planejamento aguardando aprovação.** Nenhum código, schema, backup ou `pubspec.yaml` foi alterado. Branch `feat/mobile-gestao-financeira` (base: `main` em `ef14424`, 1.5.0+7), worktree `D:\Projetos\MeusVeiculos-claude`.

## Why

O aplicativo registra abastecimentos, manutenções e odômetro, mas não o restante do que o veículo custa (IPVA, seguro, multas, pedágios etc.) nem o que ele rende (uso profissional, aluguel, reembolsos). Hoje o relatório precisa avisar "Não inclui despesas avulsas" (RF-04, US-04, RN-04 do catálogo). Esta mudança fecha essa lacuna e permite saldo e custo por km mais completos.

Estado confirmado no diagnóstico (22/12/2026):
- `main` em 1.5.0+7, **schema 6, backup formato 3** (D-R1 integral). Relatórios e indicadores já integrados (módulo `lib/funcionalidades/relatorios/`).
- Não existe nenhum código ou spec de despesa/receita. `docs/modelo-de-dominio.md` §2.3 prevê `Despesa` com enum fechado e "reavaliar como tabela configurável só se o usuário pedir categorias customizadas" — o pedido foi feito, o que justifica a tabela de categorias personalizadas.
- Antigravity desenvolve **lembretes** (`D:\Projetos\MeusVeiculos-agy`, `feat/mobile-lembretes`): schema 7, backup formato 4, ainda não integrado (56 arquivos alterados, vários compartilhados — ver `design.md` §Coordenação).
- `git status` do worktree: apenas `openspec/changes/mobile-relatorios-e-indicadores/uat/` preexistente (não tocado).

## What Changes

**A. Despesas** — cadastro, edição, exclusão reversível e desfazer, vinculadas a um veículo. Categorias iniciais: IPVA, Licenciamento, Seguro, Multas, Pedágios, Estacionamento, Lavagem e estética, Financiamento, Documentação, Acessórios, Outros; categorias personalizadas. Campos: veículo, categoria, descrição, data e hora, valor (centavos), odômetro opcional, forma de pagamento opcional, estabelecimento opcional, observações. Odômetro informado gera/atualiza leitura vinculada **na mesma transação**, com as regras existentes.

**B. Receitas** — mesmo ciclo de vida, vinculadas a um veículo. Categorias: Prestação de serviços, Transporte de passageiros, Entregas, Aluguel, Reembolso, Outras receitas; categorias personalizadas.

**C. Categorias personalizadas** — por conta e por tipo (despesa/receita), criar/renomear/arquivar.

**D. Relatórios e indicadores** — gastos com combustível, manutenção, despesas avulsas, receitas, despesas totais registradas, saldo, custo bruto por km e resultado líquido por km, comparativos por período, distribuição por categoria, evolução mensal de despesas e receitas. Sem dupla contagem de manutenção. Regras de consumo, distância estimada e correções de odômetro **inalteradas**.

**E. Interface** — ações "Registrar despesa" e "Registrar receita" no botão central; categorias "Despesas" e "Receitas" na linha do tempo; filtros e busca; histórico financeiro por veículo; cartões em Relatórios; tema claro/escuro; acessibilidade; estados vazios. Mockups em `proposta-visual.html`.

**F. Persistência** — schema 6 → 8 em relação à main atual (7 pertence aos lembretes), backup formato 5, retrocompatível com 1–4 (e 4 depende da integração dos lembretes). Valores em centavos, isolamento por conta e veículo, exclusão reversível, D-R1 integral.

## Capabilities

### New Capabilities
- `despesas`, `receitas`, `categorias-financeiras`, `historico-financeiro`

### Modified Capabilities
- `relatorios-indicadores`, `indicadores-calculo`, `tela-principal`, `odometro`, `backup-local`

## Fora de escopo

Sincronização com API (RF-09 é atendido localmente, como nos demais módulos); contratos da API; despesas recorrentes/parceladas e controle de parcelas de financiamento; orçamento/metas; anexos e fotos de comprovantes; depreciação e valor do veículo ("custo total do veículo" continua proibido na interface); múltiplas moedas; conciliação bancária; exportação CSV/PDF; geração de despesa a partir da conclusão de lembrete (ponto de extensão futuro); instalação no Samsung, commit, push e merge.

## Decisões funcionais pendentes

F1–F13 em `design.md` §Decisões; todas aprovadas em 22/12/2026 (F2, F8, F11, F12, F13, tema e seletor de categorias inclusive). Bloqueantes para iniciar a persistência: **F1, F3, F4, F5, F6**; as demais podem ser decididas durante o domínio/UI.

## Impacto

- `src/mobile` somente. Contratos da API: nenhum. Dados existentes: nenhum registro é reescrito.
- Backup: formato 5 (um app anterior recusará arquivo v5 com a mensagem existente de versão não suportada).
- Texto da interface "Não inclui despesas avulsas" é removido/alterado (spec `relatorios-indicadores` MODIFIED).

## Dependências

1. **Lembretes (schema 7, backup 4)** deve estar integrado na `main` antes de qualquer alteração de banco/backup desta mudança (Etapa B). As Etapas A e C não dependem dele.
2. Aprovação humana da mudança e das decisões bloqueantes.
3. Número de schema/formato/versão (8 / 5 / 1.7.0+9) só é fixado na integração, como em `docs/coordenacao.md`; se os lembretes mudarem de número, ajustar.

## Riscos

| Risco | Mitigação |
|---|---|
| Conflito em arquivos compartilhados com lembretes (`banco_local`, `registros_locais`, `backup_local`, `inicio_page`, `detalhes_veiculo_page`, `main`, `area_*`) | Etapas A/C em arquivos novos; toque nos compartilhados só na Etapa B, após merge dos lembretes; `.g.dart` sempre regenerado, nunca mesclado à mão |
| Dupla contagem manutenção × despesa | Fontes separadas (tabelas distintas), sem categoria "Manutenção" em despesas, aviso no formulário, teste de propriedade nos indicadores |
| `EventoHistorico.km` é `int` obrigatório; receita não tem km | Tornar `km` anulável com ordenação/busca ajustadas (Etapa C), cobertura de regressão na linha do tempo |
| Despesa com odômetro altera a distância/consumo | Mesma `avaliarLeitura`/leitura vinculada das manutenções; testes de regressão de consumo e distância com correções |
| Hook `aoMudarOdometro` dos lembretes não é disparado por despesas | Despesa grava leitura via o mesmo ponto central de `RegistrosLocais`; teste de integração na Etapa B |
| Categoria personalizada renomeada/arquivada quebra histórico/backup | Referência por id; arquivar em vez de excluir; backup valida a categoria |
| Interpretação do saldo para quem só usa o app pessoalmente | Cartões de receita/saldo/líquido condicionais (F9) |
