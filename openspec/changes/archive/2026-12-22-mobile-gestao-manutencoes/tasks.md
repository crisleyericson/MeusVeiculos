# Tasks — mobile-gestao-manutencoes (1.4.0+6)

> Artefatos e decisões M1–M7 e P1–P3 aprovados em 21/12/2026. Sem commit, push, merge ou instalação no Samsung sem autorização.

## 0. Pré-requisitos
- [x] 0.1 Aprovação dos artefatos e decisões M1–M7, P1–P3.
- [x] 0.2 `flutter analyze` e `flutter test` base verdes (referência de 229 testes da 1.3.1) e backup do aparelho antes de instalar.

## 1. Fundação compartilhada (melhorias 1 e 2)
- [x] 1.1 `nucleo/formatacao/numeros.dart` (mover `lerDecimal`, `formatarDecimal`, `formatarReais`, reexportando); `MascaraDecimal`. Testes unitários: dígitos, zeros, limite, apagar, selecionar/substituir, colar, escala 2 e 3, cursor.
- [x] 1.2 `CampoNumero` com modo mascarado (odômetro inalterado). Testes de widget.
- [x] 1.3 `capitalizacao.dart` (`CapitalizarInicio`) e `CampoTexto`. Testes unitários (acento, siglas, `ß`, emoji, vazio, espaços) e de widget.
- [x] 1.4 Aplicar nos formulários existentes (inventário em design.md); excluir e-mail, senha, URL, placa, busca. Regressão: `abastecimento_telas_test`, `cadastro_veiculo_page_test`, `odometro_data_inicial_test`, `postos`, `calculo_placa_marcas_test`, `identidade/*`. Novos testes: litros/preço/total sem laço, registro existente não regravado.

## 2. Dados
- [x] 2.1 Tabela `manutencoes`, coluna `manutencao_id`, schema 6, `OrigemLeitura.manutencao`; teste de migração 5→6 e 1→6 (dados preservados, idempotente).
- [x] 2.2 Tornar pública a validação/gravação de leitura vinculada em `RegistrosLocais` e reutilizá-la em abastecimento (refatoração coberta por regressão) e manutenção.
- [x] 2.3 `ManutencoesLocais`: salvar/editar/listar/excluir/desfazer atômicos; testes: retroativo, conflito, correção, rollback em falha, escopo de conta, centavos.
- [x] 2.4 Backup formato 3 (exportar/restaurar/validar); testes: v1, v2, v3, ida e volta, inválidos, banco intacto em falha.

## 3. Domínio e interface
- [x] 3.1 Domínio: tipos, categorias, `DadosManutencao`, regras de valores; testes.
- [x] 3.2 Rótulo "Gasto com combustível" no indicador mensal (M4). Linha do tempo: categoria, evento, estilo, filtro, busca; testes de domínio e widget.
- [x] 3.3 Tela de manutenção (novo/editar), lista por veículo, exclusão com desfazer, diálogo de conflito compartilhado; formatação PT-BR; testes de widget.
- [x] 3.4 Versão `1.4.0+6`.

## 4. Verificação
- [x] 4.1 `flutter analyze` sem problemas; `flutter test` completo; build do APK debug.
- [x] 4.2 Revisão de código (`/code-review medium`) e de segurança (`/security-review`) executadas em 21/12/2026 após as correções D-R1; achados importantes do code-review corrigidos (leitura de outra conta, leituras duplicadas, ordem em "substituir"); security-review sem achados ≥ 8/10.
- [x] 4.3 Roteiro UAT (`uat.md`) executado em 22/12/2026 no aplicativo **debug** (Samsung), com os dados do Drivvo e um veículo fictício `UAT Veículo Fictício`; backup antes e depois idênticos para todos os registros preexistentes (0 diferenças). Evidências individuais: `uat.md` (seção Resultado) e `uat-evidencias/` fora do repositório. Colar pela área de transferência (passo 13) não é possível via adb e está coberto por teste de widget; passos 2, 4, 5, 6, 10, 11 e 17 foram executados antes, sem capturas de imagem salvas; **a atualização do app pessoal continua pendente de autorização**.
- [x] 4.4 `openspec validate mobile-gestao-manutencoes --strict`.

## Roteiro UAT
1. Atualizar sobre a 1.3.1: veículos, abastecimentos, postos e odômetros intactos; nenhuma manutenção.
2. Registrar manutenção preventiva (óleo) com peças, mão de obra e total; ver na linha do tempo e no histórico do veículo.
3. Registrar corretiva sem custo (`0,00`) se M1 aprovar; recusa de total vazio.
4. Retroativa coerente; km menor sem correção (conflito); correção com motivo; ajustar data da leitura inicial.
5. Editar só observação; editar km; excluir e desfazer.
6. Filtro "Manutenções" e busca por oficina/categoria.
7. Digitar `1`, `200`, `10000` nos campos monetários; apagar, selecionar, colar `119,83`; abrir abastecimento existente com 11,995 L / R$ 9,990 e salvar sem alterações.
8. Digitar textos em minúsculas em apelido, posto, observações, oficina; conferir primeira maiúscula; e-mail, senha e placa intactos; registros antigos inalterados.
9. Exportar backup v3, restaurar em instalação limpa, conferir; restaurar backup da 1.3.1.
10. Modo avião: tudo funciona.

## Estado da implementação (21/12/2026, 1.4.0+6)

`flutter analyze` sem problemas; 301 testes passando; APK debug compilado. Pendentes, por dependerem de você: 4.2 (revisão de código e de segurança formais; houve apenas autorrevisão), 4.3 (UAT no aparelho) e instalação no Samsung, commit e merge (somente com aprovação).

Ajustes durante a implementação: o diálogo de conflito de odômetro já era uma função compartilhada (`mostrarConflitoOdometro`), então não houve extração; `MascaraDecimal(zeroVisivel)` foi acrescentado para que o total aceite `0,00` (M1); testes antigos de abastecimento passaram a digitar valores mascarados (`40000` → `40,000`) e o motivo de correção passa a ser gravado capitalizado.

## Auditoria (21/12/2026)

Corrigido: (1) restauração de backup validava a ordem do odômetro na ordem das tabelas, não cronológica; um histórico com correção de odômetro perdia registros válidos (defeito herdado da 1.3.1, agora também afetando manutenções) — passou a validar em ordem cronológica; (2) a máscara truncava em silêncio o dígito mais à esquerda ao passar de 9 inteiros — passou a recusar o dígito excedente. Testes novos: `auditoria_manutencoes_test.dart`, `nucleo/formatacao/auditoria_formatacao_test.dart`. Decisão pendente D-R1: relatório detalhado dos registros recusados na restauração (hoje só contagem). UAT físico e instalação: pendentes.

## D-R1 e integridade (21/12/2026)

- [x] 5.1 Restauração bloqueada: validação integral antes de gravar, lista de recusados (veículo, origem, data, odômetro, motivo), sem parcial, banco e arquivo intactos (`politica_restauracao_test`, `backup_bloqueio_tela_test`).
- [x] 5.2 Vínculo no mesmo veículo e conta, estado de exclusão coerente, leitura única e obrigatória, ordem cronológica também em "substituir".
- [x] 5.3 Desfazer exclusão reavalia o odômetro (abastecimento e manutenção), atômico; conflito mantém excluído e mostra o motivo; não vira correção.
- [x] 5.4 Aprovado em 21/12/2026: conflito de placa/conta no nível do veículo bloqueia (manter e substituir), idênticos idempotentes permitidos, sem descarte silencioso (`conflitos_restauracao_test`).
- [x] 5.5 Achados menores: (a) desfazer exclusão sem leitura vinculada permitia reativar lançamento sem odômetro → agora recusa e mantém excluído; (b) restauração (manter/substituir) deixava lançamento novo sem leitura ou soltava a leitura de lançamento existente → agora recusado. Ambos violavam invariantes; corrigidos com testes (mutação confirma que os testes falham sem a correção).
- [x] 4.3 UAT físico concluído em 22/12/2026 (ver 4.3 acima e `uat.md`).

## UAT e melhoria do campo Total (22/12/2026)

- [x] 6.1 Achado no UAT: o total calculado (peças + mão de obra) era mantido com o cursor no fim; digitar nele concatenava dígitos (`200,00` + `20000` → `20.000.200,00`).
- [x] 6.2 Correção: `CampoNumero.selecionarAoFocar`; o total seleciona todo o conteúdo ao ganhar o foco **somente enquanto é calculado** (`!_totalManual`). Total digitado, máscara, soma automática e demais campos inalterados. Testes de regressão em `manutencao_telas_test.dart` (3 novos; o primeiro falha sem a correção). Confirmado no aparelho (debug): total calculado `119,83` + dígito `5` → `0,05`; total já digitado `0,05` + `7` → `0,57`.
- [x] 6.3 `flutter analyze` sem problemas; 304 testes passando; `openspec validate --strict` válido; build pessoal 1.4.0+6 regenerado.

## Entrega e aceite (22/12/2026)

- [x] 7.1 UAT aprovado pela pessoa responsável. Limitação aceita: a colagem pela área de transferência (passo 13) não pôde ser exercitada fisicamente via adb; permanece coberta por teste de widget (`mascara_formularios_test`).
- [x] 7.2 Atualização do aplicativo pessoal para 1.4.0+6 concluída por cima da instalação existente, com backup validado antes e dados preservados.
- [x] 7.3 Importação de histórico externo no aplicativo pessoal concluída com sucesso: prévia conferida (sem registros recusados), modo "manter existentes", registros preexistentes idênticos antes e depois, sem vínculos órfãos nem veículos duplicados, e backup definitivo no formato 3 validado com duas cópias. Nenhum dado pessoal é registrado neste repositório.
- [x] 7.4 Pendências futuras aceitas nesta entrega: logotipos de Avelloz, Dafra e Haojue (hoje exibem a inicial; ver `assets/marcas/ORIGEM.md`).
- [x] 7.5 Estratégia de testes alterada: o Samsung fica reservado ao aplicativo pessoal oficial; UAT e testes destrutivos passam a ser feitos em emulador (ver `AGENTS.md` e `docs/coordenacao.md`).
