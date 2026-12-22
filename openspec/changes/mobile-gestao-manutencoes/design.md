# Design — mobile-gestao-manutencoes

## Contexto reaproveitado (diagnóstico)

| Necessidade | Já existe | Uso |
|---|---|---|
| Regra de odômetro | `avaliarLeitura`, `OdometroRecusado`, `RegistrosLocais._validarLeitura` (`dominio/registros.dart`, `dados/registros_locais.dart`) | Reutilizar; tornar pública a validação e a gravação da leitura vinculada |
| Leitura vinculada | `leituras_odometro.abastecimento_id` + transação em `salvarAbastecimento` | Mesmo padrão com `manutencao_id` |
| Exclusão reversível | `excluido_em` + `_marcarExclusao` | Idem |
| Dinheiro sem ponto flutuante | `totalCentavos`, `lerDecimal`, `formatarDecimal`, `formatarReais` (`calculo_abastecimento.dart`) | Reutilizar |
| Linha do tempo | `CategoriaHistorico`, `EventoHistorico`, `montarHistorico`, `filtrarHistorico`, `estiloDe` | Nova categoria/evento |
| Backup | `backup_local.dart` formato 2, validação por registro | Formato 3 aditivo |
| Campos | `CampoNumero`, `CampoDataHora`, diálogo de conflito/duplicidade em `abastecimento_page.dart` | Evoluir/extrair para reuso |

Escopo de conta: mesmo de `veiculos` (`issuer`/`subject`, `escopoDe`). Offline: tudo local.

## Modelo de dados (schema 6, somente acrescenta)

`manutencoes` (padrão `_Registro`: id opaco, issuer, subject, criado_em, atualizado_em, excluido_em):
`veiculo_id`, `data_hora`, `tipo` (`preventiva`|`corretiva`), `categoria` (nome do enum), `descricao` (nullable), `pecas_centavos` (nullable), `mao_de_obra_centavos` (nullable), `total_centavos`, `oficina` (nullable), `observacao` (nullable).
`leituras_odometro` ganha `manutencao_id` (nullable); `OrigemLeitura.manutencao`.
Migração: `createTable(manutencoes)` + `addColumn`; nada é reescrito; teste de migração 5→6 com dados preservados (padrão de `migracao_schema4_test`).

A manutenção não guarda `km`: o km vive na leitura vinculada (igual ao abastecimento), evitando duas fontes de verdade.

## Operações atômicas

`ManutencoesLocais` (novo arquivo, usa `RegistrosLocais`): `salvarManutencao`, `listarManutencoes`, `excluir`, `desfazerExclusao`, cada uma em `_banco.transaction`: valida veículo/escopo → valida valores → valida leitura (`avaliarLeitura`, salvo correção com motivo) → grava manutenção → grava/atualiza a leitura. Qualquer falha desfaz tudo. Edição só revalida a leitura se km ou data mudaram (igual ao abastecimento). Exclusão e desfazer afetam manutenção e leitura juntas. `OdometroRecusado` e `RegistroInvalido` são reutilizados; o diálogo de conflito (ajustar data da inicial, registrar como correção com motivo, revisar) é extraído de `abastecimento_page.dart` para um componente compartilhado, sem mudar comportamento.

## Valores monetários

Inteiros em centavos. Total = peças + mão de obra quando ao menos um é informado e o total não foi digitado; o total pode ser digitado diretamente. Divergência entre soma e total digitado gera aviso (tolerância a definir em M1), sem ponto flutuante.

## Linha do tempo

`CategoriaHistorico.manutencao('Manutenções')`, `EventoManutencao`, `estiloManutencao` (ícone `Icons.build`; cor distinta, sempre com ícone e rótulo). `montarHistorico` recebe manutenções e continua omitindo leituras `origem = manutencao`. Busca cobre descrição, categoria, tipo, oficina, observação e km. Resumo mensal: ver M4. `historico_page.dart` e `detalhes_veiculo_page.dart` ganham o acesso por veículo e a ação "Nova manutenção".

## Backup formato 3

`versaoBackup = 3`; novo array `manutencoes`; leituras com `origem = manutencao` exigem `manutencaoId` existente; `manutencao_id` só em leituras de manutenção; valores `>= 0`, tipo/categoria válidos, `veiculoId` existente. Formatos 1 e 2 restauram sem o array (padrão `r.campo<bool?>() ?? false`). Teste: backup 1.3.1 restaura; round-trip v3; arquivo v3 inválido é recusado sem alterar o banco.

## Melhoria 1 — máscara numérica

Local: `lib/nucleo/formatacao/`. Mover `lerDecimal/formatarDecimal/formatarReais` para `numeros.dart` e reexportar em `calculo_abastecimento.dart` (sem quebrar imports/testes). Novo `MascaraDecimal(casas)` (`TextInputFormatter`):
- Mantém só dígitos, remove zeros à esquerda, reposiciona o decimal `casas` dígitos da direita; limite de 9 dígitos inteiros (igual a `lerDecimal`). Zero total mostra campo vazio (preserva validação de obrigatório e placeholder).
- Cursor sempre no fim. Apagar remove o último dígito (no meio, remove o dígito e reformata); selecionar-e-digitar/substituir recalcula a partir dos dígitos restantes; texto colado: se contiver `,` (ou único `.` com ≤ `casas` dígitos depois, regra de `lerDecimal`) é interpretado como número (`119,83`, `9,990`, `1,5 → 1,500`), senão só os dígitos entram como centavos/milésimos.
- Só atua em entrada do usuário; `controller.text = ...` programático (campo calculado, edição de registro existente) não passa pelo formatador, então não há laço entre campos. `CalculoAbastecimento` continua a única fonte do terceiro valor; o campo calculado é atualizado uma vez por digitação (teste conta chamadas).
- `CampoNumero` ganha modo mascarado (`mascara: true`, `casas` por campo); o modo atual (inteiros, normalização ao sair do foco) permanece para odômetro/ano. Registros existentes são exibidos com `formatarDecimal(valor, casas)` na própria escala; nada é regravado por formatação.

## Melhoria 2 — capitalização

`lib/nucleo/formatacao/capitalizacao.dart`: `CapitalizarInicio` (`TextInputFormatter`) coloca em maiúscula apenas a primeira letra do texto (ignorando espaços iniciais), via `toUpperCase` de um único ponto de código quando o resultado tem o mesmo tamanho (evita `ß`→`SS` e desalinhar o cursor); não toca o resto, acentos, siglas nem capitalização manual. Widget `CampoTexto` (envolve `TextFormField`/`TextField`) fixa `TextCapitalization.sentences` + o formatador; campos fora da regra (e-mail, senha, URL, placa, buscas, códigos) continuam usando `TextField` direto. Inventário a aplicar: apelido, modelo e marca personalizada (`cadastro_veiculo_page`, `seletor_marcas`), posto/bandeira/cidade (`postos_page`), observações e motivo de correção (`abastecimento_page`, `odometro_page`), e os textos de manutenção. Registros gravados não são tocados: o formatador só roda em edição do usuário.

## Alternativas rejeitadas

- Tabela configurável de categorias/oficinas: YAGNI (modelo de domínio já decidiu enum no MVP).
- Guardar `km` na manutenção: duplica a fonte de verdade do odômetro.
- Máscara de 2 casas em todos os campos: arredonda silenciosamente litros/preço existentes (ver P1).
- Substituir `CampoNumero` por componente novo: quebraria odômetro; evolui-se o existente.

## Decisões (aprovadas em 21/12/2026)

Todas as recomendações abaixo foram aprovadas, com os ajustes: **M2** inclui elétrica, arrefecimento, funilaria, escapamento e transmissão/relação (categorias finais: óleo e lubrificantes, filtros, pneus, freios, bateria, transmissão/relação, suspensão, revisão, elétrica, arrefecimento, funilaria, escapamento, outros); **M4** o rótulo do indicador mensal existente deve dizer claramente que é gasto com combustível; **M1** o aviso de divergência (> R$ 0,05) é não bloqueante; **P1** litros, m³ e preço com 3 casas, totais com 2; **P2** capacidade do tanque/GNV com máscara na escala armazenada; **P3** buscas sem capitalização.


| # | Decisão | Recomendação |
|---|---|---|
| M1 | Valores: total obrigatório? peças/mão de obra opcionais? serviço sem custo? tolerância soma × total | Total obrigatório (≥ 0,00; `0,00` = sem custo, garantia/revisão gratuita); peças e mão de obra opcionais; total preenchido pela soma e editável; aviso se divergir > R$ 0,05 (mesma tolerância D6) |
| M2 | Categorias | Óleo e lubrificantes, filtros, pneus, freios, bateria, transmissão, suspensão, revisão, outros (+ confirmar: elétrica, arrefecimento, funilaria/pintura). Descrição obrigatória só em "Outros" |
| M3 | Próxima manutenção (km/data) | Não incluir agora; pertence a MAN-04/lembretes; evita dado sem uso |
| M4 | O gasto mensal da tela inicial inclui manutenção? | Não alterar HOME-02 (hoje só combustível, rótulo "combustível"); consolidação fica para o financeiro |
| M5 | Odômetro obrigatório? | Sim (RF-05 e RF-10); sem ele não há leitura vinculada |
| M6 | Oficina | Texto livre opcional; cadastro de oficinas depois |
| M7 | Alerta de duplicidade (veículo, dia, km, categoria, total) | Não nesta versão (YAGNI); reavaliar |
| **P1** | **Precisão da máscara** (**bloqueante**) | Hoje litros/m³ = 3 casas (milésimos), preço = 3 casas, total = 2. Máscara fixa de 2 casas não representa `11,995 L` nem `R$ 9,990/L`: arredondaria silenciosamente. **Recomendo escala por campo**: total e campos monetários de manutenção com 2 casas (`1→0,01`, `200→2,00`, `10000→100,00`); litros e preço com 3 casas (`1→0,001`, `5999→5,999`). Alternativa: 2 casas só para novos registros, exigindo política para editar os de 3 casas (mais complexa) |
| P2 | Capacidade do tanque/GNV no cadastro | Aplicar a máscara na escala já armazenada |
| P3 | Campos de busca recebem capitalização? | Não |

## Migração e rollback

Migração só aditiva e transacional. Rollback: restaurar o backup feito antes da 1.4.0 (a 1.3.1 não lê leituras `manutencao`). Nada é removido.

## Segurança

Dados locais, escopo por conta, sem rede, sem logs de dados pessoais; textos livres tratados como dados (sem SQL concatenado; Drift parametrizado); backup validado campo a campo e limitado a 5 MB como hoje; sem nova permissão Android nem dependência.

## D-R1 e correções de integridade (aprovadas em 21/12/2026, após a auditoria)

- **Restauração:** `restaurar` valida o arquivo inteiro (`prever` dentro da mesma transação) e lança `RestauracaoBloqueada` se houver qualquer `RegistroRecusado` (veículo, origem, data, odômetro, motivo); a tela mostra válidos × recusados e a lista, sem botão de restaurar. Sem restauração parcial, sem alterar o arquivo, banco intacto, sem assistente de recuperação. Regras: ordem do odômetro em ordem cronológica (corrige defeito de ordem de tabelas herdado da 1.3.1), leitura vinculada obrigatória, do mesmo veículo e com o mesmo estado de exclusão, e registro de outra conta. Lançamentos excluídos não entram na checagem de ordem. Conflito no nível do **veículo** (mesma placa com outro id; id de outra conta) também é `RegistroRecusado` (origem "Veículo") e bloqueia nos dois modos; registros idênticos já existentes são idempotentes e permitidos; a contagem "ignorados" foi removida. Vínculo: a leitura local já ligada a outro lançamento recusa o lançamento do arquivo (manter e substituir), e leitura avulsa não pode ter o id de leitura vinculada. Com "substituir" a tela refaz a prévia antes de gravar. Desfazer exclusão sem leitura vinculada é recusado (transação desfeita): a migração e todo o cadastro sempre criam a leitura, então o caso só existe por dado corrompido e reativá-lo violaria "leitura única e obrigatória".
- **Desfazer exclusão:** abastecimento e manutenção reavaliam a leitura (`validarLeituraRestaurada`) na mesma transação; conflito mantém o registro excluído, não converte em correção (uma correção original continua válida) e a tela mostra o motivo (`mensagemDesfazerRecusado`).
- **Fora de escopo:** capitalização de nomes como "iPhone" (limitação aceita).
