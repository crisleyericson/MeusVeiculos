# UAT e backup seguro — 1.4.0+6

> Executado em 22/12/2026 no app debug do Samsung (ver **Resultado** no fim). O app pessoal não foi tocado.

## A. Backup antes de instalar (obrigatório)

1. No app **1.3.1 atual** (o de dados reais): Backup → **Salvar backup**. Guarde o arquivo `.json` fora do app (Drive/PC).
2. Confira o arquivo: ~tamanho > 0, abre como JSON, campo `"versao": 2`, contém seus veículos.
3. Anote para comparação: nº de veículos, abastecimentos, **odômetro atual de cada veículo**, e o consumo médio mostrado.
4. Faça uma **segunda cópia** do arquivo (PC) antes de qualquer instalação.
5. O APK debug usa `applicationId` com sufixo `.debug`: instala **ao lado** do app real, com banco separado. Os dados reais não são tocados.

## B. Ensaio em cópia (recomendado antes de atualizar o app real)

1. Instale o APK debug (`...\flutter-apk\app-debug.apk`, SHA-256 `d8f87b1592d70a57472e89cd3767d863d153eaa1e3cf8da68e89d7baca385dab`).
2. Nele: Backup → Restaurar do arquivo salvo em A. Leia a prévia: a restauração **não pode aparecer como "Restauração bloqueada"**. Se bloquear, a tela lista cada registro recusado e o motivo: **pare** e me envie (nada é gravado).
3. Compare com as anotações de A.3.

## C. Roteiro (no app de ensaio)

| # | Passo | Esperado |
|---|---|---|
| 1 | Abrir veículos/histórico | Dados e odômetros idênticos aos de A.3; nenhuma manutenção |
| 2 | Nova manutenção preventiva (óleo): peças 120,00, mão de obra 80,00, total 200,00, km acima do atual | Salva; aparece na linha do tempo e no veículo; odômetro atual = km informado |
| 3 | Corretiva com total 0,00 | Salva como sem custo; total vazio é recusado |
| 4 | Categoria "Outros" sem descrição | Recusa |
| 5 | Peças 100 + mão de obra 50, total 160 | Aviso (não bloqueia) |
| 6 | Km menor que o último, sem correção | Diálogo de conflito, nada gravado; "registrar como correção" exige motivo |
| 7 | Km **igual** ao de outro lançamento | Aceita |
| 8 | Retroativa entre dois lançamentos (km intermediário) | Aceita |
| 9 | Editar só a observação; depois editar o km | Observação não mexe no odômetro; km muda a leitura (sem duplicar) |
| 10 | Excluir e **Desfazer** | Some e volta junto com a leitura |
| 11 | Filtro "Manutenções" e busca por oficina/categoria | Só manutenções / resultado correto |
| 12 | Consumo médio | **Igual** ao anotado em A.3 (manutenção não entra no consumo) |
| 13 | Digitar 1, 200, 10000 em campo de valor | 0,01 / 2,00 / 100,00; apagar remove o último dígito; colar `119,83` |
| 14 | Abrir abastecimento antigo (ex.: 11,995 L / R$ 9,990) e salvar sem mudar | Valores idênticos, 3 casas |
| 15 | Digitar minúsculas em apelido, posto, observação, oficina | Primeira letra maiúscula; placa, busca e e-mail/senha inalterados; registros antigos inalterados |
| 16 | Backup → Salvar (formato 3); em seguida restaurar em instalação limpa (ou desinstalar o app de ensaio e reinstalar) | Prévia sem bloqueio; mesmos dados |
| 17 | Restaurar o arquivo da 1.3.1 (A.1) sobre o app de ensaio | Aceito; sem manutenções novas apagadas |
| 18 | Modo avião | Tudo funciona |

## D. Atualizar o app real

Só depois de B e C aprovados e com sua autorização. Rollback: a 1.3.1 **não** lê leituras de manutenção; para voltar, desinstalar a 1.4.0 e restaurar o arquivo de A.1 (formato 2).

Critério de bloqueio: qualquer diferença nos odômetros/consumo de A.3, descartados > 0 na prévia, ou conflito inesperado.


## Resultado (22/12/2026, app debug 1.4.0+6, Samsung)

Dados: instalação limpa (desinstalar/instalar o `.debug`) restaurada com o backup pré-UAT (3 veículos, 100 lançamentos; 97 do Drivvo). Os testes que gravam usaram só o veículo fictício `UAT Veículo Fictício` (id `uat-veiculo-ficticio`); os registros reais ficaram intocados (backup final x base: 0 diferenças). O backup final contém registros de teste e **não deve ser importado** no app pessoal. Evidências (capturas) em `uat-evidencias/` (fora do repositório).

| # | Resultado | Evidência |
|---|---|---|
| 1 | OK. Históricos e odômetros dos veículos importados conferidos (CB300 77.743 km; Uno 253.818 km; CBR 27.700 km) | `meses_*`, listas |
| 2 | OK (execução anterior): preventiva óleo, peças 120,00 + mão de obra 80,00, total 200,00 a 77.800 km | lista de manutenções |
| 3 | OK. Total vazio recusado ("Informe o total…"); `0,00` salva como corretiva sem custo | 03b, 03c, 03d |
| 4 | OK. "Outros" sem descrição recusado | execução anterior |
| 5 | OK. Aviso de soma divergente, não bloqueia | execução anterior |
| 6 | OK. Km menor abre o conflito; "Registrar como correção" exige motivo | execução anterior |
| 7 | OK. Km igual a outro lançamento (10.400 km) aceito | 07a, 07b |
| 8 | OK. Retroativa 09/12 a 10.250 km (entre 10.200 e 10.300) aceita e ordenada | 08a, 08b |
| 9 | OK. Editar só a observação mantém o km; editar o km (10.250 → 10.260) atualiza a leitura sem duplicar (9 leituras = 8 lançamentos + inicial) | 09a–09c; backup final |
| 10 | OK. Excluir e Desfazer devolve manutenção e leitura | execução anterior; backup |
| 11 | OK. Filtro "Manutenções" e busca por descrição | execução anterior |
| 12 | OK. Indicadores mensais da CB300 antes e depois da restauração limpa idênticos nos 26 meses comparáveis (exceto "Autonomia estimada", que depende da capacidade do tanque editada no aparelho fora do backup — ver relatório); manutenções não entram no consumo | `meses_antes.json`, `meses_depois_restauracao.json` |
| 13 | OK. `1`→`0,01`; `200`→`2,00`; `10000`→`100,00`; apagar remove o último dígito (`10,00`); `119,83` digitado → `119,83`. Colar pela área de transferência não foi possível via adb: coberto por `mascara_formularios_test` | 13a–13e |
| 14 | OK. Abastecimento 11,995 L / R$ 9,990 / R$ 119,83 aberto e salvo sem alteração; valores idênticos | 14a, 14b |
| 15 | OK. Descrição, oficina, observação, nome/bandeira/cidade do posto capitalizados; busca em minúsculas preservada | 15a–15f |
| 16 | OK. Backup formato 3 salvo, restaurado em instalação limpa com prévia sem bloqueio (3 veículos, 100 lançamentos), registros idênticos | 16a, 16b |
| 17 | OK (execução anterior). Arquivo da 1.3.1 aceito (0 adicionados, 1 mantido) | — |
| 18 | OK. Modo avião: manutenção salva e backup salvo; configuração restaurada | 18a–18c |
| Fix | Total calculado seleciona tudo ao ganhar o foco: `119,83` + `5` → `0,05`; total já digitado não é selecionado (`0,05` + `7` → `0,57`) | FIX-a–FIX-d |

## Aprovação (22/12/2026)

UAT aprovado. Limitação aceita: a colagem física pela área de transferência (passo 13) não é automatizável via adb e segue coberta por teste de widget. O app pessoal foi atualizado para 1.4.0+6 e recebeu a importação de histórico externo com sucesso (integridade validada; detalhes e dados pessoais fora do repositório). A partir desta entrega, o UAT roda em emulador; o Samsung fica só com o app pessoal oficial.
