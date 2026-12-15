# Phase 2: Cadastro e consulta da garagem - Research

**Researched:** 2026-12-15
**Domain:** Flutter/Dart local-first vehicle garage with Drift/SQLite
**Confidence:** HIGH for repository patterns and Flutter/Drift APIs; MEDIUM for Brazilian plate rules because the phase does not cite a government specification and no new external validator is justified.

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions
- **D-01:** Usar uma única tela de cadastro, sem etapas intermediárias, com os campos nesta ordem: apelido, marca, modelo, ano, placa opcional e odômetro inicial em quilômetros.
- **D-02:** Marca e modelo são campos de texto livre, sem catálogos externos, FIPE, APIs ou conectividade.
- **D-03:** Usar teclado adequado ao tipo de campo, navegação natural, identificação clara dos obrigatórios, ação principal “Salvar veículo” e ação secundária de cancelamento.
- **D-04:** Ao cancelar ou voltar sem alterações, retornar diretamente à garagem; com dados preenchidos ou modificados, solicitar confirmação antes de descartar. Não persistir rascunhos nesta fase.
- **D-05:** Apelido, marca e modelo são obrigatórios; remover espaços excedentes nas extremidades, rejeitar vazio/espaços e preservar a grafia informada. Apelidos repetidos são permitidos.
- **D-06:** Ano é inteiro, sem decimais, entre 1886 e o ano corrente + 1; o limite superior é calculado dinamicamente.
- **D-07:** Odômetro inicial é obrigatório e inteiro em quilômetros; aceita zero; rejeita negativos, frações e valores inválidos; não recebe limite máximo arbitrário além dos limites seguros do tipo de dado.
- **D-08:** Apresentar odômetro com formatação brasileira, como “27.600 km”, mas persistir numericamente sem separadores.
- **D-09:** Placa é opcional; normalizar para maiúsculas, removendo espaços e hífen; validar os padrões brasileiro antigo e Mercosul; armazenar sem máscara; exibir antiga como `ABC-1234` e Mercosul como `ABC1D23`; não consultar serviços externos.
- **D-10:** Não permitir dois veículos com a mesma placa normalizada. A unicidade deve ser garantida também na persistência, com compatibilidade avaliada para futura inativação/recuperação sem implementar essas capacidades antecipadamente.
- **D-11:** Exibir mensagens específicas de validação em PT-BR próximas aos campos correspondentes; preservar os dados preenchidos após erro de validação ou falha de persistência.
- **D-12:** Exibir veículos ativos em cartões compactos e legíveis, com apelido em destaque, marca/modelo, ano, placa quando informada e odômetro atual em quilômetros.
- **D-13:** Nesta fase, o odômetro atual é o odômetro inicial cadastrado. Não exibir valores fictícios quando não houver placa.
- **D-14:** Ordenar inicialmente por apelido em ordem alfabética sem distinção entre maiúsculas/minúsculas, usando critério secundário determinístico para apelidos iguais.
- **D-15:** Ao selecionar um veículo, abrir tela de detalhes somente leitura com todos os dados cadastrados.
- **D-16:** Manter ação para cadastrar novos veículos quando já houver registros.
- **D-17:** Quando não houver veículos ativos, exibir o título “Sua garagem está vazia”, a descrição “Cadastre seu primeiro veículo para começar a gerenciar seus registros.” e a ação “Cadastrar veículo”.
- **D-18:** Após salvar com sucesso, persistir localmente, retornar automaticamente à garagem, atualizar a lista sem reinicialização e exibir confirmação discreta “Veículo cadastrado com sucesso.”
- **D-19:** Permitir novo cadastro pela ação disponível na garagem.
- **D-20:** Durante a gravação, impedir submissões duplicadas. Em falha, permanecer no formulário, preservar os dados e permitir nova tentativa.
- **D-21:** Preservar tema, componentes e convenções visuais existentes, priorizando mobile-first, legibilidade, acessibilidade, navegação simples, feedback de carregamento e distinção clara entre carregando, vazio, dados e erro. Manter compatibilidade Android e Windows e funcionamento offline.
- **D-22:** Não introduzir bibliotecas de UI ou gerenciamento de estado sem necessidade comprovada.
- **D-23:** Preservar Drift/SQLite, contrato de repositório, identificador opaco estável, estado simples por tela, schema versionado e separação entre domínio, persistência e apresentação.
- **D-24:** Aplicar TDD às regras de negócio relevantes e manter o projeto Flutter em `src/mobile`, com GSD na raiz.
- **D-25:** Não implementar backend, autenticação ou sincronização.

### Claude's Discretion
- A pesquisa e o planejamento podem escolher a composição concreta de widgets, detalhes de layout dos cartões e da tela somente leitura, mensagens adicionais de erro além das mensagens específicas exigidas, e a forma interna de implementar a unicidade da placa, desde que preservem as decisões acima e avaliem a futura inativação/recuperação.

### Deferred Ideas (OUT OF SCOPE)
- Edição de veículos — Phase 3.
- Veículo principal e priorização do principal — Phase 3.
- Inativação, recuperação e regras completas do ciclo de vida — Phase 4.
- Backend, autenticação, sincronização, catálogos externos, FIPE, fotografias e filtros avançados — fora da primeira entrega/fases futuras.
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| VEIC-01 | Cadastrar apelido, marca, modelo, ano e odômetro inicial; ano entre 1886 e ano corrente + 1. | Domínio validável antes do repositório; formulário único e persistência Drift com campos tipados. |
| VEIC-02 | Placa opcional, formatos brasileiro antigo ou Mercosul após normalização. | Normalizador puro sem dependência externa; persistir valor canônico e formatar somente na apresentação. |
| VEIC-03 | Rejeitar ano/odômetro inválidos com mensagens PT-BR. | `int.tryParse` e validadores específicos preservam formulário e evitam exceções de parsing. |
| VEIC-04 | Estado vazio orientado com ação para primeiro cadastro. | Estado `GaragemVazia` existente deve renderizar título, descrição e ação. |
| VEIC-05 | Listar ativos com resumo. | Repositório deve consultar `ativo = true`, ordenar por apelido normalizado/comparação case-insensitive e mapear entidade completa. |
</phase_requirements>

## Summary

A Fase 1 deixou a garagem com entidade e tabela mínimas: `Veiculo` contém apenas `id`, `ativo` e `principal`, o contrato expõe somente `listarAtivos()`, e a tabela Drift está em schema 1. [VERIFIED: `src/mobile/lib/funcionalidades/veiculos/dominio/veiculo.dart:5-15`; quote: `final String id; final bool ativo; final bool principal;`] [VERIFIED: `src/mobile/lib/funcionalidades/veiculos/dominio/veiculo_repositorio.dart:8-13`; quote: `Future<List<Veiculo>> listarAtivos();`] [VERIFIED: `src/mobile/lib/funcionalidades/veiculos/dados/tabelas/veiculos.dart:13-27`; quote: `TextColumn get id => text()();`, `BoolColumn get ativo => boolean().withDefault(const Constant(true))();`, `BoolColumn get principal => boolean().withDefault(const Constant(false))();`, `Set<Column> get primaryKey => {id};`]

A implementação deve estender domínio, contrato, adaptador, tabela/migração e apresentação sem permitir que a UI importe Drift. O caminho prescritivo é: normalização/validação pura e testável; formulário Flutter com `Form`/`TextFormField`; comando de gravação único com estado ocupado; repositório que grava a entidade e recarrega ativos; cartões e detalhes somente leitura; atualização da garagem após retorno bem-sucedido. Flutter documenta `GlobalKey<FormState>`, `TextFormField.validator`, `validate()` e `SnackBar` para esse fluxo. [CITED: https://github.com/flutter/website/blob/main/sites/docs/src/content/cookbook/forms/validation.md]

**Primary recommendation:** implementar regras como funções/serviços de domínio sem dependências de UI, guardar placa canônica e dados numéricos no SQLite, impor unicidade no banco com índice/constraint e tratar conflito como erro de validação do campo; manter controllers de tela simples e injetar o repositório existente.

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|---|---|---|---|
| Normalização e validação de veículo | API / Backend (equivalente local: domínio) | Browser / Client (mensagens imediatas) | A regra deve existir fora do widget; o formulário apenas apresenta erros e o repositório não deve aceitar entidade inválida. [ASSUMED] camada local equivalente ao tier API por ser a autoridade de regra offline. |
| Cadastro e persistência | Database / Storage | API / Backend (contrato de repositório local) | Drift/SQLite persiste dados; a UI chama o contrato, não o banco. [VERIFIED: `src/mobile/lib/nucleo/armazenamento/banco_local.dart:29-47`; quote: `class BancoLocal extends _$BancoLocal`, `int get schemaVersion => 1;`] |
| Estado da garagem | Browser / Client | API / Backend (repositório) | O estado loading/vazio/dados/erro já é controlador de apresentação. [VERIFIED: `src/mobile/lib/funcionalidades/veiculos/apresentacao/estado_garagem.dart:11-34`; quote: `sealed class EstadoGaragem`, `GaragemCarregando`, `GaragemVazia`, `GaragemComDados`, `GaragemComErro`] |
| Navegação formulário → garagem → detalhes | Browser / Client | — | Navigator e widgets controlam telas; não deve haver persistência de rascunho. [CITED: https://github.com/flutter/website/blob/main/examples/cookbook/effects/nested_nav/lib/prompt_user.dart] |

## Project Constraints (from CLAUDE.md)

Nenhum `CLAUDE.md` foi encontrado no diretório de trabalho. As convenções aplicáveis foram lidas de `docs/convencoes.md`: interface, mensagens, documentação, código e testes usam português brasileiro; identificadores Dart/banco não usam acentos; arquivos Dart usam `snake_case`; testes descrevem comportamento em português. [VERIFIED: `docs/convencoes.md:1-6`; quote: `Todo o aplicativo — interface, menus, botões, formulários, validações, mensagens, notificações, relatórios, documentação, código-fonte, testes e banco de dados — é em **português brasileiro**.`] [VERIFIED: `docs/convencoes.md:9-21`; quote: `Português **sem acentuação**.`] [VERIFIED: `docs/convencoes.md:23-28`; quote: `Dart/Flutter: PascalCase para classes/widgets, camelCase para métodos/variáveis, nomes de arquivo em snake_case.`]

## Standard Stack

### Core

| Library | Version | Purpose | Why Standard |
|---|---:|---|---|
| Flutter SDK | 3.47.5 | UI, forms, navigation, widget tests | Já instalado e é o framework do projeto. [VERIFIED: Flutter CLI, 2026-12-15] |
| Dart SDK | 3.13.4 | Domínio, parsing, testes | Compatível com `environment: sdk: ^3.13.4`. [VERIFIED: `src/mobile/pubspec.yaml:21-22`; quote: `sdk: ^3.13.4`; Flutter CLI, 2026-12-15] |
| drift | ^2.36.0 | Tabelas, queries, companions e migração | Já é dependência do projeto; evita novo mecanismo de persistência. [VERIFIED: `src/mobile/pubspec.yaml:38-40`; quote: `drift: ^2.36.0`, `drift_flutter: ^0.3.1`] |
| flutter_test | SDK | Widget/unit tests | Já configurado e usado pelos testes existentes. [VERIFIED: `src/mobile/pubspec.yaml:43-46`; quote: `flutter_test:` / `sdk: flutter`] |

### Supporting

| Library | Version | Purpose | When to Use |
|---|---:|---|---|
| flutter_localizations | SDK | Locale pt-BR e formatação local de widgets | Manter o locale atual do app. [VERIFIED: `src/mobile/lib/main.dart:79-84`; quote: `locale: const Locale('pt', 'BR')`, `supportedLocales: const [Locale('pt', 'BR')]`] |
| dart:core | SDK | `int.tryParse`, strings e comparações | Parsing seguro de ano/odômetro sem dependência nova. `int.tryParse` retorna `null` quando a entrada não é um inteiro válido. [CITED: https://api.dart.dev/dart-core/int/tryParse.html] |
| Material SDK | Flutter | `Form`, `TextFormField`, `AlertDialog`, `SnackBar`, `Card`/`ListTile` | Composição visual consistente com o tema existente; não introduzir biblioteca de UI. [CITED: https://github.com/flutter/website/blob/main/sites/docs/src/content/cookbook/forms/validation.md] |

### Alternatives Considered

| Instead of | Could Use | Tradeoff |
|---|---|---|
| Validadores puros + widgets Material | pacote externo de validação | Evita dependência e mantém D-22; não adicionar. [ASSUMED] |
| Estado simples por tela | Riverpod/Notifier | A decisão bloqueia introdução sem necessidade; manter `ChangeNotifier`/estado explícito existente. [VERIFIED: `02-CONTEXT.md:44-49`; quote: `estado simples por tela` e `Não introduzir bibliotecas ... sem necessidade comprovada.`] |
| Constraint/index Drift | unicidade apenas em Dart | Dart sozinho permite corrida entre gravações e não protege dados já persistidos; impor no SQLite. [CITED: https://drift.simonbinder.eu/dart_api/tables/] |

**Installation:** nenhuma instalação recomendada nesta fase; usar dependências já presentes no `pubspec.yaml`.

## Architecture Patterns

### System Architecture Diagram

```text
Ação “Cadastrar veículo” / “Novo veículo”
        ↓
Tela única CadastroVeiculoPage
(Form + TextFormField + teclado adequado)
        ↓ validate()
Normalizadores/validadores puros
(trim de textos → ano inteiro/faixa → odômetro inteiro >= 0 → placa canônica)
        ↓ entidade válida
VeiculoRepositorio.registrar(...)
        ↓
VeiculoRepositorioLocal → BancoLocal/Drift/SQLite
        ├─ constraint de placa normalizada
        └─ erro de unicidade → erro de campo, formulário preservado
        ↓ sucesso
Navigator.pop(resultado) → ControladorGaragem.carregar()
        ↓
GaragemVazia ou GaragemComDados ordenada
        ↓ seleção
DetalhesVeiculoPage somente leitura
```

### Recommended Project Structure

```text
src/mobile/lib/funcionalidades/veiculos/
├── dominio/
│   ├── veiculo.dart                 # entidade completa, id opaco
│   ├── veiculo_regras.dart           # normalização/validação pura
│   └── veiculo_repositorio.dart      # contrato de criação/listagem
├── dados/
│   ├── veiculo_repositorio_local.dart
│   └── tabelas/veiculos.dart
└── apresentacao/
    ├── estado_garagem.dart
    ├── garagem_page.dart
    ├── cadastro_veiculo_page.dart
    └── detalhes_veiculo_page.dart
```

A estrutura acima segue a organização por funcionalidade já usada no projeto. [VERIFIED: `src/mobile/lib/funcionalidades/veiculos` via arquivos lidos nesta sessão; quote: `dominio`, `dados`, `apresentacao` aparecem nos caminhos existentes.] A lista é recomendação de planejamento, não afirma que os novos arquivos já existem.

### Pattern 1: Normalização antes da persistência
**What:** trim nas extremidades de apelido/marca/modelo; remover espaços e hífen da placa; uppercase; validar o valor canônico; persistir apenas valores canônicos e odômetro/ano como inteiros.
**When to use:** em submissão e também na camada de domínio/repositório para não depender de um único chamador.
**Example:**
```dart
final placaNormalizada = entrada
    .trim()
    .replaceAll(RegExp(r'[ -]'), '')
    .toUpperCase();
final ano = int.tryParse(anoTexto);
final odometro = int.tryParse(odometroTexto);
```
`int.tryParse` é documentado como retorno nullable para entrada inválida. [CITED: https://api.dart.dev/dart-core/int/tryParse.html] A regex e os valores de formato acima são recomendação derivada das decisões D-05–D-09, não uma citação externa.

### Pattern 2: Form submit idempotente na tela
**What:** validar; se `_salvando` já for true, não executar novamente; marcar ocupado; aguardar repositório; em sucesso retornar resultado; em erro manter controllers e exibir mensagem específica.
**When to use:** toda ação “Salvar veículo”, especialmente porque D-20 exige impedir submissões duplicadas.
**Example:**
```dart
if (_salvando || !(_formKey.currentState?.validate() ?? false)) return;
setState(() => _salvando = true);
try {
  await repositorio.registrar(...);
  if (mounted) Navigator.of(context).pop(true);
} finally {
  if (mounted) setState(() => _salvando = false);
}
```
O uso de `FormState.validate()` para submissão é padrão oficial Flutter. [CITED: https://github.com/flutter/website/blob/main/sites/docs/src/content/cookbook/forms/validation.md]

### Pattern 3: Retorno de navegação como evento de atualização
**What:** a garagem abre o cadastro e, se o resultado indicar sucesso, chama `carregar()`; não reinicializa o app nem instancia banco novo.
**When to use:** D-18 e D-19.
**Example:**
```dart
final salvo = await Navigator.of(context).push<bool>(...);
if (salvo == true && mounted) await controlador.carregar();
```
`Navigator.pop`/`showDialog` são APIs oficiais para retornar resultados de uma tela/diálogo. [CITED: https://github.com/flutter/website/blob/main/examples/cookbook/effects/nested_nav/lib/prompt_user.dart]

### Pattern 4: Migração incremental e constraint de placa

A tabela precisa evoluir da versão atual 1 para a versão da fase, com `onUpgrade` explícito e testes de fixture; o schemaVersion deve ser incrementado, não alterado silenciosamente. Drift documenta `schemaVersion`/`onUpgrade` e migrações incrementais com `stepByStep`. [CITED: https://drift.simonbinder.eu/migrations/] [CITED: https://drift.simonbinder.eu/migrations/step_by_step/]

A unicidade deve ser representada no schema (preferencialmente coluna `placaNormalizada` nullable + unique index/unique key que permita múltiplos nulos, conforme comportamento SQLite a ser testado) e traduzida para erro de domínio. Drift documenta `uniqueKeys` para combinações únicas. [CITED: https://drift.simonbinder.eu/dart_api/tables/] A semântica exata de nullable/unique e a compatibilidade com futura inativação devem ser confirmadas por teste de migração/insert no projeto, não assumidas.

### Anti-Patterns to Avoid

- Colocar `TextEditingController`, `BuildContext` ou Drift dentro das regras de placa/ano/odômetro.
- Gravar placa mascarada, pois D-09 exige armazenamento sem máscara e D-10 exige unicidade normalizada.
- Usar `double` para ano/odômetro ou aceitar `int.parse` sem tratar exceção; `int.tryParse` permite validação sem lançar. [CITED: https://api.dart.dev/dart-core/int/tryParse.html]
- Fazer a garagem depender diretamente de `BancoLocal`; o adaptador existente já isola tipos Drift. [VERIFIED: `src/mobile/lib/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart:7-10`; quote: `Os tipos gerados pelo Drift ficam restritos a este arquivo; o contrato devolve apenas entidades de dominio.`]
- Exibir a placa ausente como “—” ou placeholder, contrariando D-13 e D-17.
- Confiar apenas na ordenação de inserção (`criadoEm`); D-14 requer apelido case-insensitive e critério secundário determinístico.

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---|---|---|---|
| Form lifecycle/field errors | sistema próprio de foco/erro | `Form`, `TextFormField.validator`, `FormState.validate` | API oficial cobre validação e mensagens junto aos campos. [CITED: https://github.com/flutter/website/blob/main/sites/docs/src/content/cookbook/forms/validation.md] |
| Modal de descarte | overlay manual | `showDialog<bool>` + `AlertDialog` + `Navigator.pop` | API oficial retorna decisão e integra com Navigator. [CITED: https://github.com/flutter/website/blob/main/examples/cookbook/effects/nested_nav/lib/prompt_user.dart] |
| Unicidade persistida | busca-antes-de-inserir como única proteção | constraint/index Drift/SQLite + tratamento de conflito | A constraint protege o armazenamento contra duplicidade concorrente. [CITED: https://drift.simonbinder.eu/dart_api/tables/] |
| Parsing inteiro | regex/`parse` espalhado em widgets | `int.tryParse` em regra compartilhada | Retorna `null` em vez de lançar para entrada inválida. [CITED: https://api.dart.dev/dart-core/int/tryParse.html] |
| Formatação de milhar | formatador ad hoc em cada cartão | helper central de apresentação com locale/pt-BR | Evita divergência entre cartão, detalhe e formulário. [ASSUMED] Não adicionar pacote novo sem necessidade.

**Key insight:** o risco principal não é a tela, mas duplicar a regra entre formulário, domínio e SQLite. Um único valor canônico de placa, valores numéricos tipados e uma constraint persistente permitem que o fluxo offline continue correto quando Fases 3–4 acrescentarem edição/inativação.

## Common Pitfalls

### Pitfall 1: Migração incompleta da tabela existente
**What goes wrong:** código novo espera colunas que bancos criados na versão 1 não possuem.
**Why it happens:** alterar a classe Drift sem bump de schema/onUpgrade.
**How to avoid:** incrementar schemaVersion, implementar migração incremental e testar banco antigo → novo com fixture. [CITED: https://drift.simonbinder.eu/migrations/]
**Warning signs:** teste de migração falha ou app existente abre com erro de coluna.

### Pitfall 2: Placa validada mas não canônica
**What goes wrong:** `abc-1234`, `ABC1234` e ` ABC 1234 ` viram registros distintos.
**Why it happens:** máscara/normalização aplicada só na UI.
**How to avoid:** normalizar antes da validação e novamente na fronteira do domínio; persistir sem máscara; constraint na coluna canônica. [ASSUMED] A regra de normalização está travada no D-09; a implementação da constraint deve ser coberta por teste.

### Pitfall 3: Confundir ano inválido com odômetro inválido
**What goes wrong:** mensagem genérica ou aceitação de decimal/negativo.
**Why it happens:** um validador compartilhado não preserva a semântica de cada campo.
**How to avoid:** validadores separados: ano inteiro/faixa dinâmica; odômetro inteiro não negativo, zero permitido; mensagens específicas próximas aos campos.

### Pitfall 4: Formatação invade armazenamento
**What goes wrong:** `27.600` é interpretado como texto ou separador decimal.
**Why it happens:** persistir o texto apresentado ao usuário.
**How to avoid:** parsear para inteiro e salvar numericamente; formatar somente ao renderizar. [ASSUMED] A decisão D-08 é a fonte normativa.

### Pitfall 5: Perder entrada após falha
**What goes wrong:** usuário precisa preencher tudo novamente após constraint/falha local.
**Why it happens:** limpar controllers antes de o `await` terminar ou reconstruir a página.
**How to avoid:** só fazer pop/limpeza após sucesso; no erro, manter estado e habilitar nova tentativa.

### Pitfall 6: Testes frágeis de widget
**What goes wrong:** testes dependem de índice ou árvore interna e quebram com refatoração visual.
**Why it happens:** localizar apenas por tipo privado.
**How to avoid:** preferir `find.text`, `find.bySemanticsLabel`, `find.byIcon` e `find.byKey` somente para desambiguação; usar `enterText`, `tap`, `pump`/`pumpAndSettle`. [CITED: https://github.com/flutter/website/blob/main/packages/site_skills/skills/site-skills-write-flutter/references/testing.md]

## Validation Architecture

**Nyquist validation:** NOT REQUIRED — `.planning/config.json` define `workflow.nyquist_validation: false`. Ainda assim, a fase tem testes direcionados obrigatórios pela qualidade do projeto e pelos requisitos.

### Test Framework

| Property | Value |
|---|---|
| Framework | `flutter_test` / Flutter 3.47.5 |
| Config file | `src/mobile/pubspec.yaml`; `src/mobile/analysis_options.yaml` |
| Quick run command | `cd src/mobile && flutter test test/funcionalidades/veiculos` |
| Full suite command | `cd src/mobile && flutter test` |

### Phase Requirements → Test Map

| Req ID | Behavior | Test Type | Automated Command | File Exists? |
|---|---|---|---|---|
| VEIC-01 | Campos obrigatórios, ano dinâmico válido e cadastro persistido | unit + repository/widget | `flutter test test/funcionalidades/veiculos` | Parcial — testes existentes não cobrem cadastro completo |
| VEIC-02 | Placa antiga/Mercosul normalizada, exibida mascarada e persistida sem máscara | unit + repository | `flutter test test/funcionalidades/veiculos` | Não — Wave 0 |
| VEIC-03 | Ano/odômetro inválidos mostram mensagens PT-BR e não gravam | unit + widget | `flutter test test/funcionalidades/veiculos` | Parcial — infraestrutura existe |
| VEIC-04 | Estado vazio com textos e ação exatos | widget | `flutter test test/funcionalidades/veiculos/garagem_page_test.dart` | Sim, precisa evolução |
| VEIC-05 | Cards ativos, ordenação, detalhe e atualização pós-cadastro | repository + widget | `flutter test test/funcionalidades/veiculos` | Parcial — listagem mínima existe |

### Sampling Rate
- **Per task commit:** `cd src/mobile && flutter test test/funcionalidades/veiculos`
- **Per wave merge:** `cd src/mobile && flutter test test/funcionalidades/veiculos`
- **Phase gate:** `cd src/mobile && flutter test`

### Wave 0 Gaps
- [ ] Testes unitários para normalização/validação de texto, ano, odômetro e placa.
- [ ] Testes de migração da tabela v1 para a nova versão e de unicidade da placa.
- [ ] Testes de repository para `registrar`, listagem ordenada, mapeamento de todos os campos e conflito de placa.
- [ ] Testes de widget para formulário, descarte protegido, preservação após erro, submissão duplicada, Snackbar, detalhes e navegação.
- [ ] Fixture/fake de repositório capaz de simular sucesso e erro de gravação.

## Security Domain

A configuração mantém `security_enforcement: true` e ASVS level 1. [VERIFIED: `.planning/config.json:51-54`; quote: `"security_enforcement": true`, `"security_asvs_level": 1`] Embora não haja autenticação, a fase lida com dados pessoais do veículo e com entrada controlada pelo usuário.

### Applicable ASVS Categories

| ASVS Category | Applies | Standard Control |
|---|---|---|
| V2 Authentication | no | Fora do escopo; não adicionar login. |
| V3 Session Management | no | Fora do escopo; app local sem sessão. |
| V4 Access Control | limited | Isolamento do banco local existente e nenhum backend; não expor ID opaco na UI. [VERIFIED: `src/mobile/lib/funcionalidades/veiculos/dominio/veiculo.dart:1-4`; quote: `O [id] e opaco ... nao deve ser exibido nem interpretado pela interface.`] |
| V5 Input Validation | yes | Validadores de campos, normalização canônica, limites de ano/odômetro e rejeição de placa inválida. |
| V6 Cryptography | no | Não inventar criptografia; não há segredo/integração nesta fase. |

### Known Threat Patterns for Flutter/SQLite

| Pattern | STRIDE | Standard Mitigation |
|---|---|---|
| Entrada inválida ou inesperada | Tampering | Validar no domínio e no formulário; persistir tipos numéricos, não SQL concatenado. |
| Duplicidade de placa por corrida | Tampering | Constraint/index persistente e tratamento de erro. |
| Vazamento de detalhes de exceção local | Information disclosure | Mensagem de falha genérica na UI, seguindo padrão existente. [VERIFIED: `src/mobile/lib/funcionalidades/veiculos/apresentacao/estado_garagem.dart:6-9`; quote: `Não foi possível carregar sua garagem. Tente novamente.`] |
| ID interno exposto em cartão/detalhe | Information disclosure | Exibir apenas dados de negócio; manter ID opaco interno. |

## Environment Availability

| Dependency | Required By | Available | Version | Fallback |
|---|---|---|---|---|
| Flutter | build/test/widget APIs | ✓ | 3.47.5 | — |
| Dart | domínio e testes | ✓ | 3.13.4 | — |
| Drift/SQLite deps | persistência | ✓ declaradas | drift `^2.36.0`, drift_flutter `^0.3.1` | — |
| Android/Windows runtime | validação manual posterior | Não auditado nesta pesquisa | — | Planejar execução conforme ambiente disponível; fase 4 é a validação de plataforma |
| Context7 | docs atuais | ✓ consultado | Flutter, Drift, Dart docs | — |
| omniroute | pesquisa externa opcional | BLOCKED — falha de conexão `ECONNREFUSED` | — | Não necessário; Context7 e código local foram suficientes |

**Missing dependencies with no fallback:** nenhum bloqueador para planejamento identificado.

## Code Examples

### Widget test do formulário

```dart
await tester.enterText(find.bySemanticsLabel('Apelido'), 'Meu carro');
await tester.tap(find.text('Salvar veículo'));
await tester.pump();
expect(find.text('Informe o apelido.'), findsNothing);
```
A orientação oficial é interagir por `enterText`, `tap` e `pump`, e preferir finders perceptíveis ao usuário. [CITED: https://github.com/flutter/website/blob/main/sites/docs/src/content/cookbook/testing/widget/tap-drag.md] [CITED: https://github.com/flutter/website/blob/main/packages/site_skills/skills/site-skills-write-flutter/references/testing.md]

### Parsing inteiro seguro

```dart
final valor = int.tryParse(texto.trim());
if (valor == null || valor < 0) {
  return 'Informe um odômetro inteiro maior ou igual a zero.';
}
```
`int.tryParse` retorna `int?` e `null` para entrada que não pode ser interpretada como inteiro. [CITED: https://api.dart.dev/dart-core/int/tryParse.html]

## Runtime State Inventory

Não é uma fase de rename/refactor/migration de produto. O inventário de estado runtime não se aplica; a migração de schema é tratada na seção de arquitetura e deve ter fixture/teste próprio.

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|---|---|---|---|
| UI chama banco diretamente | UI → contrato de repositório → adaptador Drift | Já estabelecido na Fase 1 | Mantém testabilidade e separação de camadas. [VERIFIED: `src/mobile/lib/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart:7-10`; quote: `Os tipos gerados pelo Drift ficam restritos a este arquivo; o contrato devolve apenas entidades de dominio.`] |
| Persistir texto formatado | Persistir inteiro e formatar na apresentação | Decisão D-08 desta fase | Evita ambiguidade de separador e permite cálculos futuros. |
| Busca prévia como única unicidade | Constraint persistente + tradução do erro | Recomendação para esta fase | Protege integridade no armazenamento; validar por teste. [CITED: https://drift.simonbinder.eu/dart_api/tables/] |

**Deprecated/outdated:** não introduzir APIs externas de FIPE, catálogo ou placa; D-02/D-09 bloqueiam conectividade e serviços externos.

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|---|---|---|
| A1 | A camada de domínio local é o equivalente de autoridade à camada API na aplicação offline. | Architectural Responsibility Map | Plano pode colocar regra apenas na UI. |
| A2 | Um helper próprio de formatação é suficiente e não exige pacote de locale adicional. | Standard Stack / Don't Hand-Roll | Formatação pode divergir do locale pt-BR se não testada. |
| A3 | SQLite/Drift permitirá múltiplos `NULL` em uma restrição única de `placaNormalizada`; o comportamento será comprovado no teste da migração. | Architecture Pattern 4 | Falha no teste exige corrigir a estratégia sem alterar a decisão de produto. |
| A4 | Os formatos concretos foram definidos por decisão de produto (D-26), não por fonte externa; testes devem cobrir somente esses padrões ASCII. | Summary / Pitfalls | Implementação pode divergir da decisão se não for coberta por teste. |
| A5 | A disponibilidade de Android/Windows runtime não foi necessária para esta pesquisa e deve ser confirmada na validação correspondente. | Environment Availability | UAT pode ficar bloqueado. |

## Questões resolvidas

1. **Unicidade e ciclo de vida — RESOLVED.**
   - Decisão: coluna `placaNormalizada` nullable com restrição única simples para todos os registros, sem filtrar `ativo`; múltiplas ausências não conflitam porque `NULL` não participa da unicidade SQLite. Inativação futura não libera a placa e recuperação preserva a identidade original.
   - Verificação planejada: teste de schema/insert com múltiplos `NULL`, conflito normalizado e conflito contra veículo inativo.

2. **Caracteres e formatos — RESOLVED.**
   - Decisão: após a normalização de D-09, aceitar somente ASCII que corresponda a `^[A-Z]{3}[0-9]{4}$` ou `^[A-Z]{3}[0-9][A-Z][0-9]{2}$` (D-26). A placa permanece opcional.
   - Verificação planejada: testes das duas regex, entradas normalizadas equivalentes e caracteres fora de ASCII rejeitados.

3. **Formatação de quilometragem — RESOLVED.**
   - Decisão: helper de apresentação sem nova dependência, testado com zero e agrupamento brasileiro; persistência continua numérica.
   - Justificativa: D-22 evita dependência sem necessidade e o formato requerido é restrito a inteiros em quilômetros.

## Sources

### Primary (HIGH confidence)
- Código do projeto lido nesta sessão: `src/mobile/lib/funcionalidades/veiculos/*`, `src/mobile/lib/nucleo/armazenamento/banco_local.dart`, testes existentes, `pubspec.yaml`.
- Context7 `/flutter/website` — formulários, diálogos e interação de widget tests; fontes oficiais Flutter.
- Context7 `/websites/drift_simonbinder_eu` — migrações, schema, companions e unique keys; documentação Drift.
- Context7 `/websites/api_dart_dev` — `int.tryParse`; documentação Dart API.
- `flutter --version` / `dart --version` executados em 2026-12-15.

### Secondary (MEDIUM confidence)
- `docs/convencoes.md`, `docs/arquitetura.md`, `.planning/REQUIREMENTS.md`, `.planning/ROADMAP.md` e `02-CONTEXT.md` como fontes normativas internas lidas nesta sessão.

### Tertiary (LOW confidence)
- Nenhuma recomendação baseada somente em web search foi usada. As decisões de placa e formatação acima são decisões internas registradas; a execução dos testes continuará sendo necessária para provar a implementação.

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH — versões do SDK/dependências lidas e Flutter/Dart executados; APIs consultadas em documentação oficial.
- Architecture: HIGH — padrões e interfaces existentes lidos diretamente; decisões da fase são explícitas.
- Pitfalls: MEDIUM/HIGH — migração/API sustentadas por docs; detalhes de placa e índice nullable requerem testes.

**Research date:** 2026-12-15
**Valid until:** 2027-01-14 para stack estável; revisar antes de usar se Flutter/Drift forem atualizados.
