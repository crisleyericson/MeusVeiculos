# Data da leitura inicial, conflitos de odômetro e formatação PT-BR (1.3.1)

## Why

Veículo cadastrado em 21/12/2026 com odômetro inicial de 27.570 km: um abastecimento de 20/12/2026 com 27.664 km foi recusado, e o aplicativo exigiu "correção do odômetro". A leitura inicial recebe `criado_em` (data do cadastro) como data da leitura, então um lançamento retroativo e coerente fica "antes" da leitura inicial e parece uma regressão. A mensagem não informa quais leituras conflitam, a recusa marcava a correção sozinha, e o campo Total mantém o texto digitado (`119.83`).

Referência (Drivvo 14.3, análise estática com REA/JADX): valida por data e por km nos dois sentidos e abre um diálogo de conflito com o formulário preservado; bloqueia abastecimento duplicado com o mesmo km.

## What Changes

- A data da leitura inicial passa a ser independente da data de cadastro: preenchida com hoje, editável no cadastro, na edição do veículo e no histórico do odômetro. Nenhuma coluna nova: a data é a `data_hora` da leitura `inicial`.
- Conflito de odômetro: diálogo com data, hora, km e origem das leituras conflitantes; ações "ajustar a data da leitura inicial" (quando só a data causa o conflito), "registrar como correção" (exige motivo) e "revisar". O formulário nunca é perdido e nenhum registro histórico é alterado sem confirmação.
- Mesmo km: não bloqueia. Alerta de possível duplicidade (veículo, dia, km, combustível e total iguais) com confirmação explícita.
- Campos numéricos em PT-BR: aceitam ponto ou vírgula e normalizam ao perder o foco (27.664 km, 11,995 L, R$ 9,990/L, R$ 119,83).
- Versão 1.3.1+5.

## Capabilities

### Modified Capabilities
- `odometro`: data da leitura inicial, conflitos e regressões.
- `abastecimentos`: lançamento retroativo, duplicidade e formatação.

## Fora de escopo

Alterar leituras existentes automaticamente, novo formato de backup, sincronização, instalação no Samsung, commit.

## Impacto

- `src/mobile`. Contratos públicos da API: nenhum. Schema do banco: nenhum (continua 5). Backup: formato 2 inalterado; a data da leitura inicial já viaja em `leituras[].dataHora`.

## Riscos

- Ajustar a data da inicial pode reordenar o histórico: só ocorre por ação explícita e é revalidado.
- Leituras duplicadas de 27.570 km no aparelho: investigar somente em cópia dos dados.
