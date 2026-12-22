# Gestão de manutenções, máscara numérica e capitalização (1.4.0+6)

## Why

O aplicativo registra odômetro e abastecimentos, mas não o histórico de serviços do veículo (RF-05, US-05, MAN-01 a MAN-03). A garagem também precisa de duas melhorias transversais: digitação monetária/decimal com máscara em tempo real e capitalização automática de textos livres.

Estado confirmado no diagnóstico (21/12/2026): branch `main`, versão `1.3.1+5`, schema Drift 5, backup formato 2, `git status` com apenas dois arquivos `.planning/` não rastreados (preexistentes), nenhuma mudança OpenSpec pendente sobre manutenção. Nenhum código de manutenção existe.

## What Changes

**A. Manutenções (MAN-01, MAN-02, MAN-03; RF-05, RF-09, RF-10)**
- Cadastro, edição, consulta e exclusão reversível de manutenções, offline.
- Tipo preventiva/corretiva; categoria (enum fechado); descrição; data e hora; odômetro; custo de peças, mão de obra e total em centavos inteiros; oficina; observações.
- Histórico por veículo e integração à linha do tempo da tela inicial (nova categoria "Manutenções", com filtro e busca).
- Cada manutenção gera/atualiza uma leitura de odômetro vinculada na **mesma transação**, reaproveitando `avaliarLeitura`, conflitos, correção explícita e diálogo existentes (sem duplicar regra).
- Schema 5 → 6, somente acrescentando: tabela `manutencoes` e coluna `manutencao_id` em `leituras_odometro`. Backup formato 2 → 3 (formatos 1 e 2 continuam aceitos).

**B. Melhoria 1 — máscara numérica em tempo real** (`mascara-numerica`): formatador reutilizável com deslocamento decimal da direita para a esquerda, padrão pt-BR, aplicado a litros/m³, preço, total e campos monetários de manutenção. Não se aplica ao odômetro.

**C. Melhoria 2 — capitalização automática** (`capitalizacao-de-texto`): `TextCapitalization.sentences` mais formatador que garante a primeira letra maiúscula nos textos livres. Não altera registros gravados.

**D. Versão** `1.4.0+6`.

## Capabilities

### New Capabilities
- `manutencoes`, `mascara-numerica`, `capitalizacao-de-texto`

### Modified Capabilities
- `odometro` (leitura vinculada de manutenção), `tela-principal` (categoria na linha do tempo), `backup-local` (formato 3)

## Fora de escopo

API e sincronização (RF-09 é atendido localmente, como nos demais módulos); notificações e lembretes (LEM-*, MAN-04); módulo financeiro/despesas; itens, peças detalhadas e garantia (MAN-05); checklists (MAN-06); cadastro de oficinas; próxima manutenção; alteração de design além do necessário; instalação no Samsung, commit, push e merge.

## Preparação para o futuro (sem implementar)

Valores em centavos e categoria/tipo estáveis permitem consolidar custos (gestão financeira) e gerar lembretes (MAN-04/LEM-01) depois; `id` opaco e `atualizado_em`/`excluido_em` já seguem o padrão de sincronização dos demais registros. Nenhum campo, tela ou serviço dessas funcionalidades é criado.

## Decisões (aprovadas em 21/12/2026; ver design.md §Decisões)

M1 obrigatoriedade/semântica de valores e "sem custo"; M2 lista de categorias; M3 próxima manutenção; M4 gasto mensal inclui manutenção?; M5 odômetro obrigatório; M6 oficina texto livre; M7 duplicidade; **P1 precisão decimal da máscara (litros e preço têm 3 casas hoje)**; P2 capacidade do tanque; P3 busca/outros campos.

## Impacto

- `src/mobile`. Contratos da API: nenhum. Dados existentes: nenhum registro é reescrito. Backup: novo formato 3 (um app 1.3.1 recusará arquivos v3 com mensagem existente de versão não suportada).

## Riscos

- Refatorar `RegistrosLocais` para compartilhar a leitura vinculada pode regredir abastecimentos → testes de regressão antes e depois.
- Máscara muda a digitação em formulários existentes → decisão P1 e testes de widget.
- Leituras `origem = manutencao` em app anterior quebrariam `OrigemLeitura.byName`; downgrade não é suportado (rollback = restaurar backup anterior à 1.4.0).
- Backup v3 restaurado em 1.3.1 é recusado (comportamento desejado, não corrompe).
