# Design — mobile-gestao-financeira

## Contexto reaproveitado (diagnóstico em 22/12/2026)

| Necessidade | Já existe (main `ef14424`) | Uso |
|---|---|---|
| Padrão de registro | `_Registro` (id opaco, issuer/subject, `criado_em`, `atualizado_em`, `excluido_em`) em `veiculos/dados/tabelas/registros.dart` | Tabelas novas seguem o padrão |
| Leitura vinculada atômica | `RegistrosLocais.validarLeitura`, `gravarLeituraVinculada`, `validarLeituraRestaurada`; `ManutencoesLocais` como molde | Despesa usa o mesmo caminho (`despesa_id`) |
| Exclusão reversível | `excluido_em` + `_marcarExclusao` | Idem |
| Dinheiro | centavos inteiros; `formatarReais`, `lerDecimal`, `MascaraDecimal(casas: 2)`, `CampoNumero` mascarado | Campo de valor |
| Texto | `CampoTexto` + `CapitalizarInicio` | Descrição, estabelecimento, observações, nome de categoria |
| Validação de formulário | `RegistroInvalido`, `OdometroRecusado`, diálogo de conflito compartilhado, `CampoDataHora` | Reutilizados sem mudança de comportamento |
| Linha do tempo | `CategoriaHistorico`, `EventoHistorico` (sealed), `montarHistorico`, `filtrarHistorico`, `estiloDe` | Duas novas categorias |
| Botão central | `InicioPage.abrirInclusao` (sheet com Abastecer / Registrar manutenção / Atualizar odômetro) | Mais duas ações |
| Relatórios | `calcularGastos`, `serieMensal`, `CustoPorKm`, `Relatorio`, `montarRelatorio`, `CarregadorRelatorio`, `distancia.dart` (genérico quanto à origem da leitura) | Estendidos (módulo de relatórios é do mesmo dono) |
| Backup | `backup_local.dart` formato 3 (4 nos lembretes), `prever`/`RegistroRecusado`/`RestauracaoBloqueada` | Formato 5 aditivo, D-R1 |

Escopo de conta: igual a `veiculos` (`issuer`/`subject`, `escopoDe`). Tudo local, sem rede.

## Estrutura de módulo (isolamento)

Novo módulo `lib/funcionalidades/financeiro/{dominio,dados,apresentacao}` — arquivos novos, sem conflito com os lembretes. Os cálculos continuam em `relatorios/dominio` (puros, sem Drift). Pontos de contato com arquivos existentes são poucos e listados em §Coordenação.

## Modelo de dados (schema 8, somente acrescenta; 7 = lembretes)

**`categorias_financeiras`** (`_Registro`): `tipo` (`despesa`|`receita`), `nome`, `ativa` (bool, padrão true). Só categorias **personalizadas**; as iniciais ficam em enum no código (não semeia linhas por conta, evita migração de dados e conflito entre contas).

**`despesas`** (`_Registro`): `veiculo_id`, `data_hora`, `categoria_padrao` (nome do enum, nullable), `categoria_id` (FK lógica para `categorias_financeiras`, nullable), `descricao`, `valor_centavos`, `forma_pagamento` (nullable, enum), `estabelecimento` (nullable), `observacao` (nullable). Exatamente **um** entre `categoria_padrao` e `categoria_id` (validado no domínio, na gravação e no backup).

**`receitas`** (`_Registro`): `veiculo_id`, `data_hora`, `categoria_padrao`/`categoria_id` (idem), `descricao`, `valor_centavos`, `forma_recebimento` (nullable), `origem` (nullable, quem pagou/cliente), `observacao` (nullable). **Sem odômetro.**

**`leituras_odometro`** ganha `despesa_id` (nullable); `OrigemLeitura.despesa`.

A despesa não guarda `km`: o km vive na leitura vinculada (fonte única de verdade, como em abastecimento e manutenção). Despesa **sem** odômetro simplesmente não tem leitura.

Migração: `createTable` ×3 + `addColumn`; nada é reescrito. Testes: 7→8, 6→8 e 1→8 (dados preservados, idempotente), no padrão de `migracao_test` e com fixture `banco_v7`.

## Operações atômicas

`FinanceiroLocais` (novo arquivo, usa `RegistrosLocais`): `salvarDespesa`, `listarDespesas`, `excluirDespesa`, `desfazerExclusaoDespesa`; análogos para receita; `salvarCategoria`, `renomear`, `arquivar`, `reativar`, `listarCategorias`. Cada operação em `_banco.transaction`: valida veículo/escopo → valida valor e categoria (existe, mesma conta, mesmo tipo, ativa ao **criar**; ao editar, categoria já arquivada do próprio lançamento é mantida) → se há odômetro, `validarLeitura` (salvo correção explícita com motivo) → grava lançamento → grava/atualiza/remove leitura vinculada. Falha em qualquer passo desfaz tudo.

Regras de edição do odômetro da despesa: informar onde não havia → cria leitura; alterar km/data → revalida; limpar → marca a leitura vinculada como excluída na mesma transação (remover leitura não cria regressão). Exclusão/desfazer afetam lançamento e leitura juntos; desfazer reavalia a leitura (`validarLeituraRestaurada`), conflito mantém o lançamento excluído e mostra o motivo (padrão `mensagemDesfazerRecusado`). Desfazer despesa **sem** leitura é permitido (diferente de manutenção, onde a leitura é obrigatória).

Hook dos lembretes: depois da integração, despesa com odômetro deve chamar o mesmo ponto central que dispara `aoMudarOdometro`/reavaliação de lembretes por km (teste de integração na Etapa B). O hook já está na `main` (`RegistrosLocais.aoMudarOdometro` → `reavaliarPorOdometro`, ligado em `area_local.dart` e `area_autenticada.dart`).

## Categorias

- Iniciais (enum, ordem de exibição fixa): despesas — IPVA, Licenciamento, Seguro, Multas, Pedágios, Estacionamento, Lavagem e estética, Financiamento, Documentação, Acessórios, Outros; receitas — Prestação de serviços, Transporte de passageiros, Entregas, Aluguel, Reembolso, Outras receitas. `porNome` tolerante como nos enums existentes.
- Personalizadas: criar no próprio formulário ("+ Nova categoria") ou em "Gerenciar categorias"; nome 2–30 caracteres, capitalizado, único por conta+tipo (comparação sem acento/caixa, inclusive contra as iniciais). Renomear altera o rótulo em todo o histórico (referência por id). **Não há exclusão definitiva**: arquivar (some do seletor, mantém o histórico e os relatórios), reativar.
- Sem categoria "Manutenção" nem "Combustível" em despesas (ver §Dupla contagem).

## Valores e campos

Centavos inteiros, `MascaraDecimal(2)`, exibição pt-BR. Valor > 0 e ≤ 999.999.999 centavos (mesmo teto de 9 dígitos da máscara). Descrição opcional até 120 caracteres, obrigatória em "Outros" (despesa, F5) e em "Outras receitas" (F13), estabelecimento até 80, observação até 500. Forma de pagamento/recebimento opcional (enum, F2 aprovada): dinheiro, PIX, cartão de débito, cartão de crédito, boleto, transferência, outro. Data/hora com `CampoDataHora`; **datas e horas futuras são recusadas** (F11), com folga de 1 minuto de relógio, no domínio (`validarDespesa`/`validarReceita(agora:)`) e no seletor. Edição de lançamento antigo não é afetada.

**Aritmética monetária:** tudo em centavos inteiros (`int`). Custo por km em milésimos de real e variação percentual usam só inteiros, com meio afastando do zero (`milesimosPorKm`, `percentualInteiro`); `percentuaisQueFecham` (maiores restos) desempata pelo primeiro da lista. `double` aparece apenas em proporções de desenho (altura de barras, `LinearProgressIndicator`), nunca em valores exibidos.

## Dupla contagem (manutenção × despesa)

1. Fontes **disjuntas**: manutenção é só `manutencoes`; despesa avulsa é só `despesas`; combustível só `abastecimentos`. Nada é derivado de um para o outro.
2. Não existe categoria de despesa equivalente a manutenção; o formulário de despesa mostra a dica "Serviços mecânicos e revisões: use Registrar manutenção".
3. Totais: `despesasTotais = combustível + manutenção + avulsas` (soma de três fontes distintas). Teste de propriedade: para qualquer conjunto aleatório, mover um lançamento de uma fonte para outra muda a divisão, nunca o total; dois lançamentos nunca somam o mesmo id duas vezes.
4. Conclusão de lembrete (lembretes ↔ manutenção) não cria despesa automaticamente nesta mudança.

## Indicadores (módulo `relatorios/dominio`, puro)

Entrada: `DadosRelatorio` ganha `despesas` e `receitas`. Para o período `P` e centavos inteiros:

| Indicador | Definição |
|---|---|
| Combustível | Σ `totalCentavos` dos abastecimentos em P (inalterado) |
| Manutenção | Σ `totalCentavos` das manutenções em P (inalterado) |
| Despesas avulsas | Σ `valorCentavos` das despesas em P |
| **Despesas totais registradas** | combustível + manutenção + avulsas |
| Receitas | Σ `valorCentavos` das receitas em P |
| **Saldo financeiro** | receitas − despesas totais (pode ser negativo) |
| **Custo bruto por km** | despesas totais ÷ distância válida (hoje: "custo por km"; mantém custo só de combustível por km) |
| **Resultado líquido por km** | saldo ÷ distância válida, com sinal |

- Distância, estimativa por correção de odômetro, mínimo de 100 km (amostra pequena) e indisponibilidade **não mudam**: `CustoPorKm.de` continua decidindo disponibilidade; o resultado líquido herda o mesmo estado. Leituras vinculadas a despesas entram na distância como as demais (a função é genérica quanto à origem); correções seguem a regra atual.
- Arredondamento do líquido: milésimos, meio afastando do zero (simétrico) para valores negativos; o bruto mantém a fórmula atual.
- Os dois "por km" aparecem juntos e rotulados ("Custo bruto por km — só despesas" × "Resultado líquido por km — receitas menos despesas"), nunca com o mesmo nome.
- Comparativo: mesma regra de período equivalente para despesas totais, avulsas, receitas, saldo, bruto e líquido. Variação % **não** é calculada quando a referência é zero, indisponível ou, no saldo/líquido, não positiva (variação percentual sobre base negativa engana); mostra valor anterior e "sem referência".
- Distribuição por categoria: despesas totais em três grupos (combustível, manutenção, avulsas) com detalhe por `Combustivel`, `CategoriaManutencao` e categoria de despesa (inicial ou personalizada, inclusive arquivada); receitas em distribuição própria. Percentuais pelo algoritmo `percentuaisQueFecham` existente.
- Evolução mensal: `GastoMensal` evolui para `ResumoMensal(ano, mês, combustível, manutenção, avulsas, receitas)`; mesmas janelas (6 meses, 12 meses, intervalo) e a regra de recorte do personalizado/tudo; soma da série = total do período.
- Rótulos: "Despesas totais registradas" substitui "Total registrado no app"; a nota "Não inclui despesas avulsas" sai, e entra "Não inclui depreciação, valor do veículo nem lançamentos não registrados". Continua proibido "custo total"/"custo do veículo".

## Interface

- **Botão central** (`abrirInclusao`): Abastecer, Registrar manutenção, **Registrar despesa**, **Registrar receita**, Atualizar odômetro (itens ≥ 48 dp, ícones + texto).
- **Formulários** `despesa_page` e `receita_page` no estilo de `manutencao_page`: categoria em seletor de chips/lista com botão "Nova categoria", valor mascarado, odômetro opcional (despesa), forma de pagamento, aviso de conflito de odômetro reaproveitando o diálogo. Excluir com SnackBar "Desfazer".
- **Linha do tempo**: `CategoriaHistorico.despesa('Despesas')` e `.receita('Receitas')`; `EventoDespesa`, `EventoReceita`; `EventoHistorico.km` passa a `int?` (receita não tem km; despesa sem odômetro também não). Leituras `origem = despesa` não aparecem separadas. Ordenação por data/hora; busca cobre descrição, categoria, estabelecimento, observação, forma de pagamento e km quando houver. Sinal explícito: despesa "−R$", receita "+R$", além de ícone e rótulo (nunca só cor).
- **Histórico financeiro por veículo** (F7): tela acessível em Detalhes do veículo e no Início, extrato cronológico de combustível, manutenção, despesas e receitas, com filtros por tipo, período e categoria, busca e cabeçalho de totais (despesas, receitas, saldo do filtro). Edição/exclusão levam ao formulário de cada tipo.
- **Relatórios**: novos cartões (despesas avulsas, receitas, despesas totais, saldo), custo bruto × líquido por km, distribuição (despesas e receitas), evolução mensal despesas × receitas; comparativos. Cartões de receita/saldo/líquido só aparecem se houve receita no escopo (F9); caso contrário o texto de apoio explica como registrar.
- **Gerenciar categorias**: lista por tipo com renomear, arquivar/reativar.
- **Seletor de categoria**: `DropdownMenu` pesquisável (filtro sem diferença de caixa/acento); **"Nova categoria" é um botão fora da lista, sempre visível abaixo do campo** (validação A2.6: dentro da lista filtrada, seta + Enter podiam acioná-la por engano); ao perder o foco o texto volta à categoria escolhida; Enter sem opção realçada mantém a escolha; categorias arquivadas ficam indisponíveis para novos lançamentos e só aparecem no lançamento que já as usa (rotuladas "(arquivada)"). Cancelar a criação restaura a escolha anterior.
- **Tema**: preservar o **tema escuro atual** (único do aplicativo); tema claro global está **fora do escopo** desta change. Cores de despesa (âmbar/vermelho) e receita (verde) com contraste ≥ 4,5:1 sobre o fundo escuro. Os mockups claros de `proposta-visual.html` são apenas ilustrativos.
- **Acessibilidade**: `Semantics` com valor por extenso ("despesa de cento e oitenta e nove reais e noventa centavos"), alvos ≥ 48 dp, ordem de foco, gráficos com resumo textual e tabela alternativa, escala de fonte 200% sem corte.
- **Estados vazios**: sem despesas, sem receitas, sem categorias personalizadas, período sem lançamentos, busca sem resultado.

## Backup formato 5

`versaoBackup = 5` (4 = lembretes). Novos arrays `categoriasFinanceiras`, `despesas`, `receitas`; leituras com `origem = despesa` exigem `despesaId` existente, do mesmo veículo, com o mesmo estado de exclusão; `despesa_id` só em leituras de despesa; no máximo **uma** leitura por despesa. Valores > 0 e inteiros; exatamente uma categoria; `categoria_id` precisa existir na conta e ter o `tipo` correto; veículo existente; nenhum registro de outra conta (D-R1: arquivo inteiro validado antes de gravar, `RegistroRecusado` com origem "Despesa"/"Receita"/"Categoria", `RestauracaoBloqueada`, sem restauração parcial, sem descarte silencioso; idempotência para registros idênticos; conflitos de id/nome de categoria recusados). Formatos 1–4 restauram sem os arrays. Testes: v1–v4 restauram; ida e volta v5; arquivo v5 inválido recusado com banco intacto; backup v5 recusado por app anterior com a mensagem existente.

## Estratégia em etapas e coordenação com lembretes

Regra: não alterar `main`, banco, migrations, backup, `pubspec.yaml` nem worktree de outro agente antes da integração dos lembretes.

| Etapa | Conteúdo | Depende dos lembretes? | Arquivos |
|---|---|---|---|
| **A — Domínio e cálculo** | Enums de categoria/forma, `DadosDespesa`/`DadosReceita`, validações, regras de valor, `categorias` (nome único, normalização), indicadores novos (`relatorios/dominio`), série mensal, comparativos | **Não** | Somente novos (`financeiro/dominio`) e `relatorios/dominio` |
| **A2 — UI isolada** | Formulários, seletor de categoria, extrato, cartões de relatório e gráficos contra uma interface `FinanceiroRepositorio` com fake em memória; widget tests e golden/mockup | **Não** | Somente novos (`financeiro/apresentacao`, `relatorios/apresentacao`) |
| **B — Persistência** | Schema 8, `FinanceiroLocais`, leitura vinculada, backup 5, D-R1, hook de lembretes | **Sim** (base integrada por merge da `main`, schema 7 / formato 4) | `tabelas/*`, `banco_local*.dart`, `registros_locais.dart`, `backup_local.dart`, testes de migração/backup |
| **C — Integração de UI** | Botão central, linha do tempo, detalhes do veículo, ligação das telas ao repositório real, navegação | Parcial (arquivos compartilhados) | `inicio_page.dart`, `historico.dart`, `detalhes_veiculo_page.dart`, `main.dart`/`area_*` |
| **D — Verificação** | Regressão, revisão de código/segurança, UAT em emulador, versão 1.7.0+9 | Sim | `pubspec.yaml` só na integração |

### Arquivos compartilhados e pontos de conflito (lembretes já integrados na `main`; levantamento histórico de 22/12/2026, tratamento válido para a Etapa B)

| Arquivo | Alterado por lembretes? | Nossa alteração | Tratamento |
|---|---|---|---|
| `nucleo/armazenamento/banco_local.dart`, `banco_local.g.dart`, `tabelas/*` | Sim (schema 7; `.g.dart` com ~5.200 linhas) | Tabelas, `schemaVersion = 8`, migração 7→8 | Etapa B (merge feito); **regenerar** `.g.dart` (`build_runner`), nunca mesclar à mão |
| `backup/dados/backup_local.dart` | Sim (+378: formato 4) | Formato 5 | Etapa B; reler o arquivo atual (merge `c16ec04`); manter a ordem v4 → v5 |
| `veiculos/dados/registros_locais.dart` | Sim (+158: `aoMudarOdometro`, `notificarOdometroAlterado`, `odometroAtual`, `_marcarExclusao` assíncrono) | Origem `despesa`, vínculo | Etapa B; reutilizar o hook, não duplicar |
| `veiculos/dados/manutencoes_locais.dart`, `manutencao_page.dart` | Sim | **Nenhuma** (apenas molde) | Não tocar |
| `inicio/apresentacao/inicio_page.dart` | Sim (+55: card de lembretes) | Duas ações no botão central; leitura/exclusão de despesa/receita | Mudança mínima, commit separado, Etapa C |
| `veiculos/apresentacao/detalhes_veiculo_page.dart` | Sim (+11) | Entrada do histórico financeiro | Etapa C, uma linha |
| `main.dart`, `area_autenticada.dart`, `area_local.dart`, `servico_sessao.dart`, `veiculo_repositorio_local.dart` | Sim | Registro do repositório financeiro (injeção) | Etapa C; seguir o padrão de injeção usado pelos lembretes |
| `pubspec.yaml`/`pubspec.lock` | Sim (dependência de notificações) | Nenhuma dependência nova | Não tocar |
| `test/.../fixtures/*`, `migracao_test.dart`, `backup_*_test.dart` | Sim | Fixture `banco_v7`, novos casos | Etapa B |
| `relatorios/**` | **Não** | Estende `indicadores.dart`, `carregador_relatorio.dart`, páginas | Livre (dono: este agente) |
| `inicio/dominio/historico.dart` | Não | Novas categorias/eventos, `km?` | Livre, mas dentro de `inicio/**` (alteração mínima, descrita no commit) |

Pendência de coordenação: `docs/coordenacao.md` ainda lista o schema 7/formato 4 como exclusivos dos lembretes e a branch de relatórios já integrada; será atualizado na integração (fora desta mudança).

## Alternativas rejeitadas

- **Tabela única `lancamentos` com tipo despesa/receita:** mistura regras (odômetro só em despesa) e dificulta evolução e backup; duas tabelas pequenas são mais simples de validar.
- **Semear categorias iniciais como linhas por conta:** exige migração de dados, duplica ids entre contas e complica D-R1; enum no código é mais simples e estável.
- **Categoria como texto livre:** duplicatas ("Seguro"/"seguro "), relatórios inconsistentes, sem renomear central.
- **Excluir categoria personalizada em uso:** perde histórico; arquivar é suficiente.
- **Guardar `km` na despesa:** duplica a fonte de verdade do odômetro.
- **Converter manutenção em despesa ou espelhar:** dupla contagem.
- **Esperar os lembretes para começar:** desnecessário; domínio, cálculo e componentes são independentes (Etapas A/A2).

## Migração e rollback

Só aditiva e transacional. Rollback: restaurar backup anterior à 1.7.0 (apps anteriores não leem leituras `despesa` nem backup v5). Etapas A/A2 não alteram dados e podem ser descartadas sem efeito.

## Segurança

Dados locais, escopo por conta, sem rede e sem logs de dados financeiros; textos livres tratados como dados (Drift parametrizado); backup validado campo a campo, limite de 5 MB como hoje; sem nova permissão Android nem dependência; dados fictícios em testes/UAT; Samsung pessoal intocado (UAT em emulador `Pixel8`, `emulator-5554`).

## Decisões funcionais pendentes (recomendações)

| # | Decisão | Recomendação |
|---|---|---|
| **F1** (bloq.) | Modelo de categorias personalizadas | Tabela por conta/tipo; iniciais em enum; renomear sim, **arquivar em vez de excluir**; nome único (sem acento/caixa) |
| F2 (aprovada) | Formas de pagamento | Enum fixo: dinheiro, PIX, débito, crédito, boleto, transferência, outro; campo **opcional**; sem parcelamento |
| **F3** (bloq.) | Receita tem odômetro? | **Não** (o pedido só prevê odômetro em despesas; receita não depende do km) |
| **F4** (bloq.) | Valor zero/negativo | Valor **> 0** em ambos; estorno/ressarcimento = receita "Reembolso" |
| **F5** (aprovada) | Descrição | **Opcional, exceto na categoria Outros**; sem descrição o título é a categoria; ≤ 120 caracteres |
| **F6** (bloq.) | Campos da receita | Veículo, categoria, descrição, data/hora, valor, **forma de recebimento** (opcional), **origem/cliente** (opcional), observações |
| F7 | Histórico financeiro | Extrato unificado (combustível, manutenção, despesas, receitas) com filtros e totais; alternativa: apenas despesas e receitas |
| F8 (aprovada) | Financiamento | Cada pagamento é uma despesa comum (categoria Financiamento); **sem** gerenciamento de parcelas, juros ou saldo devedor nesta versão; entra integral em despesas |
| F9 (aprovada) | Cartões de receita/saldo/líquido | Mostrar quando houver receita **no período selecionado**; senão, texto de apoio |
| F10 (aprovada) | Variação % do saldo | Não calcular com referência zero ou negativa; mostrar valor anterior |
| F11 (aprovada) | Data futura | **Bloquear** datas e horas futuras em despesa e receita; lançamento agendado fica para lembretes |
| F12 (aprovada) | Alerta de duplicidade | **Não implementar** nesta versão (precedente M7) |
| **F13** (aprovada) | Descrição em Outras receitas | **Obrigatória** também em "Outras receitas" (como "Outros" em despesas) |
| Tema (aprovada) | Tema claro | Preservar o tema escuro atual; tema claro global fora do escopo |
| Categorias (aprovada) | Seletor | Dropdown pesquisável; arquivadas indisponíveis para novos lançamentos |

## Estratégia de testes

- **Domínio (unit):** validações (inclusive data futura e descrição obrigatória), aritmética inteira (`percentualInteiro`, desempate determinístico),  de valor/descrição/categoria, normalização e unicidade de nomes, enums `porNome`, soma em centavos exata, `percentuaisQueFecham`.
- **Indicadores (unit + propriedade):** combustível/manutenção/avulsas/receitas/totais/saldo; **sem dupla contagem** (permutações e conjuntos aleatórios); custo bruto × líquido incluindo líquido negativo e arredondamento simétrico; mínimo de 100 km; distância estimada ⇒ indisponível; correções de odômetro com despesa; período equivalente (mês/ano em andamento, fevereiro, referência zero/negativa); série mensal somando o total; regressão dos testes de relatórios existentes (consumo e distância **inalterados**).
- **Dados (Etapa B):** transações atômicas (rollback se leitura falha), retroativo/conflito/correção, edição que adiciona/remove odômetro, exclusão e desfazer com e sem odômetro, escopo por conta e veículo, categorias (arquivar, renomear, unicidade), migração 7→8/6→8/1→8, hook de lembretes.
- **Backup:** v1–v5, ida e volta, todos os cenários D-R1 (categoria de outra conta, tipo incorreto, leitura sem despesa, duas leituras, vínculo cruzado, banco intacto em falha).
- **Widget:** formulários (máscara, capitalização, erros, odômetro opcional, nova categoria), botão central, linha do tempo/filtros/busca, extrato, cartões e estados vazios, tema escuro atual (claro fora do escopo)ro, escala de fonte 200%, semântica.
- **Integração/UAT (emulador `Pixel8`, dados fictícios):** roteiro em `uat.md` (criado na Etapa D): cadastro, edição, exclusão/desfazer, categoria personalizada, odômetro com conflito e correção, relatórios, backup/restauração v5, atualização sobre a versão anterior preservando dados.
- **Gates:** `flutter analyze`, `flutter test` completo, build debug, `/code-review`, `/security-review`, `openspec validate mobile-gestao-financeira --strict`.

## Estimativa de complexidade

**Alta**, comparável a manutenções + relatórios somadas, porém dividida em etapas de risco distinto: domínio/cálculo **média**; persistência e backup **alta** (schema, D-R1, compatibilidade com lembretes); UI de formulários **média**; extrato, linha do tempo e Início **média** (km anulável, arquivos compartilhados); relatórios **média**; verificação/UAT **média**. Maior risco: persistência/backup sobre o schema 7 e o hook de lembretes já integrados, não a regra de negócio.

## Plano detalhado da B.2 (schema 8) — base `c16ec04`

- **Pré-condição verificada:** `schemaVersion = 7`, `versaoBackup = 4`; `registros.origem` é `TextColumn` gravada com `OrigemLeitura.name` e lida com `values.byName`. Logo, **não há índice numérico**: acrescentar `despesa` **ao final** do enum (`inicial, avulsa, abastecimento, manutencao, despesa`) preserva ordem e valores persistidos. Proibido reordenar/renomear. Um app 1.6.0 que leia um banco 8 não é suportado (sem downgrade); backup v5 é recusado por app anterior pela mensagem existente.
- **Tabelas novas** (arquivos novos em `financeiro/dados/tabelas/`): `categorias_financeiras` (id, conta, tipo despesa|receita, nome, nome_normalizado, arquivada, criada_em; único por conta+tipo+nome_normalizado), `despesas`, `receitas` (valores em centavos inteiros, categoria por id ou chave do enum iniciais, veículo, data/hora, exclusão reversível como manutenções).
- **Coluna nova** `registros.despesa_id` (nullable), espelhando `manutencao_id`. Sem reescrever linhas existentes.
- **Migração `from < 8`**, somente aditiva: `createTable` das três tabelas + `addColumn(registros, despesaId)` + índices. Nenhum `UPDATE`/`DELETE`. Ramos `from` anteriores ficam intactos (7→8, 6→8, 1→8 passam pela mesma cadeia).
- **Geração:** `build_runner` regenera `banco_local.g.dart`; nunca editar à mão.
- **Testes B.2:** fixture `banco_v7` (copiar de um banco real schema 7 gerado pelo app/teste, dados fictícios); migração 7→8, 6→8 (fixture `banco_v6_*` existente) e 1→8; dados existentes intactos (contagens e conteúdo de veículos, leituras, abastecimentos, manutenções, lembretes); `origem` legada continua lida; índices/unicidade.
- **Fora da B.2:** `FinanceiroLocais` (B.3), hook de lembretes (B.4), backup (B.5), versão `1.7.0+9` (D.4).

### Pontos de integração com a reavaliação de lembretes por odômetro
1. `RegistrosLocais.notificarOdometroAlterado(veiculoId)` → `aoMudarOdometro` → `NotificacoesLembretes.reavaliarPorOdometro` (`area_local.dart:51`, `area_autenticada.dart:63`). É o único ponto; `FinanceiroLocais` deve recebê-lo por injeção e chamá-lo **após o commit** da transação, de forma tolerante a falha (padrão do `try/catch` existente).
2. Chamar quando a despesa criar, alterar, remover ou desfazer uma leitura vinculada (incluindo edição que adiciona/remove odômetro e exclusão/desfazer); não chamar quando não houver leitura.
3. Reaproveitar `avaliarLeitura`/leitura vinculada e `_marcarExclusao` de `RegistrosLocais`, como `manutencoes_locais.dart`; sem segundo caminho de gravação de odômetro.
4. `notificacoes_lembretes.dart` (`reavaliarPorOdometro`, `_reavaliarPorOdometroInterno`) **não é alterado**.

### Registro da implementação da B.2 (desvios e decisões)
- Tabela das leituras é `leituras_odometro` (não `registros`); `despesa_id` foi adicionada nela.
- `categorias_financeiras` usa `ativa` e ganhou `nome_normalizado` (necessário para o índice único). Unicidade por **dois índices parciais** (escopo local `issuer/subject IS NULL`; escopo de conta), porque índices únicos tratam NULL como distinto. Categoria arquivada continua reservando o nome.
- **Sem chaves estrangeiras** (nenhuma tabela do app as usa; exclusão de veículo e restauração apagam e reinserem linhas). A integridade é feita por **gatilhos `BEFORE INSERT/UPDATE`** nas tabelas filhas: veículo existente e do mesmo escopo; categoria existente, do mesmo escopo e tipo; leitura com origem `despesa` ⇔ `despesa_id`, despesa do mesmo veículo e escopo. Mais `CHECK`s: valor 1..999.999.999 centavos, exatamente uma categoria, `issuer` e `subject` ambos nulos ou ambos preenchidos.
- Índice único parcial `leituras_odometro_despesa_unica`: no máximo **uma leitura ativa** por despesa (excluída libera novo vínculo).
- Consequência para a B.5: restaurar linhas filhas antes dos pais (categorias → despesas → leituras) e validar a origem `despesa` em backups formato 4 (hoje o validador aceita qualquer nome de origem; um arquivo v4 forjado com origem `despesa` sem vínculo seria recusado só pelo gatilho).

### Registro da implementação da B.3 (decisões)
- `FinanceiroLocais(RegistrosLocais)` implementa `FinanceiroRepositorio`; cada operação em uma transação; `notificarOdometroAlterado` só **após o commit** e só se uma leitura foi criada, alterada, removida ou restaurada.
- A categoria é conferida contra o banco (existência, conta, tipo, ativa); arquivada só é aceita se for a já gravada no lançamento em edição. Nomes validados pelo domínio; o índice único é a última defesa (erro `UNIQUE` vira `RegistroInvalido`).
- Edição: revalida a leitura se km, data ou motivo mudou; limpar o km marca a leitura vinculada como excluída. Reinformar cria nova leitura (o índice parcial libera o vínculo).
- Exclusão/desfazer: a leitura que sai com a despesa tem o mesmo `excluido_em` da despesa e só ela é restaurada; leituras removidas antes por edição permanecem excluídas (se coincidirem no mesmo segundo, a exclusão desloca 1 s). Desfazer reavalia a leitura; conflito desfaz a transação e a despesa segue excluída. Excluir/desfazer repetidos são idempotentes.
- Despesa sem leitura é desfeita sem criar leitura; receita nunca toca em leituras.

### Registro da implementação da B.4 e da B.5 (decisões)
- **B.4:** nenhuma alteração de produção; o hook `notificarOdometroAlterado` já é chamado por `FinanceiroLocais` após o commit e só se uma leitura mudou. Cobertura por testes de integração com o serviço de notificações real.
- **Exportação v5:** `categoriasFinanceiras`, `despesas`, `receitas`, e `despesaId` nas leituras. Cada despesa leva **no máximo uma** leitura: a que vale com ela (ativa; ou a que saiu junto com a despesa excluída). Leituras removidas antes por edição do odômetro são marcas de exclusão sem lançamento visível e **não entram** no arquivo (não afetam odômetro, relatórios nem lembretes).
- **Leitura do arquivo (`ler`, `BackupInvalido`):** estrutura e valores (valor inteiro 1..999.999.999, exatamente uma categoria, categoria inicial do tipo certo, forma válida, tipo de categoria, nome não vazio, veículo do arquivo, `despesaId` ⇔ origem `despesa` e existente no arquivo). Formatos < 5 recusam os arrays novos, `despesaId` e a origem `despesa`.
- **Prévia D-R1 (`RegistroRecusado`, origens “Categoria”, “Despesa”, “Receita”):** id em outra conta; despesa/receita de outro veículo; categoria personalizada inexistente na conta ou de outro tipo (estado final = locais + arquivo); nome de categoria duplicado, igual a inicial ou fora de 2–30 caracteres; categoria local de outro tipo com o mesmo id; mais de uma leitura por despesa; leitura de outro veículo, de outro lançamento, de outra origem ou com estado de exclusão diferente; divergência com a leitura local da despesa (substituir nunca solta odômetro local); conflito de sequência de odômetro (mesma regra dos demais lançamentos).
- **Gravação:** na mesma transação da restauração, na ordem exigida pelos gatilhos: veículos → categorias → manutenções → abastecimentos → despesas → receitas → leituras → lembretes. Nada é apagado; “substituir” regrava por id. Protocolo de bloqueio de notificações, marcador de restauração e revisões de lembretes inalterados.
- **Veículos:** não há exclusão física (`inativar`/`recuperar` só alteram `ativo`), então lançamentos financeiros permanecem íntegros; coberto por teste.
