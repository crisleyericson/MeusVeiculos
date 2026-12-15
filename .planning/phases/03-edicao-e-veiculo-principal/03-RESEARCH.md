# Phase 03: Edição e veículo principal - Research

**Researched:** 2026-12-15
**Domain:** Flutter/Dart, Drift/SQLite offline e gerenciamento de veículos
**Confidence:** HIGH

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions
- **D-01:** A edição começa na tela de detalhes por uma ação explícita “Editar”, usando uma tela dedicada que reutiliza o formulário de cadastro.
- **D-02:** O formulário de edição deve ser preenchido automaticamente com os dados existentes e permitir alteração de todos os campos cadastrais editáveis.
- **D-03:** O salvamento só fica habilitado quando houver alterações; sem alterações, não há operação de persistência.
- **D-04:** Alterações não salvas exigem confirmação ao cancelar ou voltar. Cancelar não modifica o registro original.
- **D-05:** Após salvar com sucesso, retornar aos detalhes atualizados e atualizar automaticamente a garagem.
- **D-06:** Preservar o identificador persistido, o histórico e os relacionamentos do veículo durante a edição.
- **D-07:** O odômetro não pode ser reduzido; a edição aplica a mesma regra de validação em português brasileiro e mantém o valor original quando a validação falhar.
- **D-08:** A placa editada deve ser normalizada e validada com as mesmas regras do cadastro; a unicidade desconsidera o próprio veículo, mas continua considerando os demais veículos cadastrados.
- **D-09:** O salvamento valida e persiste todos os campos como uma única operação atômica. Se algum campo falhar, o registro original permanece intacto, os dados permanecem no formulário e uma nova tentativa é possível.
- **D-10:** Registros legados incompletos continuam consultáveis normalmente e preservam todos os dados existentes.
- **D-11:** Campos obrigatórios ausentes são destacados visualmente no formulário; o preenchimento é exigido somente ao salvar a edição. A placa permanece opcional.
- **D-12:** Campos ausentes não recebem valores fictícios ou preenchimento automático. A complementação usa as mesmas validações do cadastro e não permite regressão de odômetro.
- **D-13:** Definir um veículo como principal é uma ação explícita com confirmação.
- **D-14:** Se já houver outro principal, a confirmação informa a substituição e a operação troca imediatamente o principal de forma atômica.
- **D-15:** A garagem usa as seções “Principal” e “Outros veículos” quando existe principal. A lista completa permanece na mesma tela, com os demais veículos visíveis abaixo; sem principal, abre na visão geral da garagem.
- **D-16:** O veículo principal fica claramente identificado e priorizado, sem promover outro automaticamente por regras não solicitadas.
- **D-17:** Todas as operações da fase — edição, complementação e definição de principal — funcionam integralmente offline, por meio do contrato de repositório e persistência local existentes.
- **D-18 [informational]:** Preservar Drift/SQLite, identificador opaco, estados explícitos, organização por funcionalidade, idioma PT-BR e ausência de novas bibliotecas sem necessidade comprovada.

### Claude's Discretion
- A pesquisa e o planejamento podem escolher a composição concreta dos widgets, o mecanismo interno de detecção de alterações, as mensagens adicionais, a forma de modelar a operação atômica no repositório/Drift e o detalhe visual do destaque, desde que cubram as decisões acima e não introduzam capacidades fora da fase.

### Deferred Ideas (OUT OF SCOPE)
- Inativação, recuperação e remoção da condição de principal ao inativar — Phase 4.
- Backend, autenticação, sincronização, busca, fotografias, catálogos externos e demais módulos — fora da fase/primeira entrega.
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| VEIC-06 | Editar dados preservando identidade, inclusive completar legados | Repositório precisa de atualização por `id`; formulário compartilhado deve distinguir cadastro/edição e manter valores nulos até salvar. |
| VEIC-07 | Não permitir odômetro menor que o atual | Regra de domínio recebe valor atual; teste cobre rejeição e preservação do estado original. |
| VEIC-08 | No máximo um veículo ativo como principal | Operação transacional deve limpar principal anterior e definir o novo, limitada a ativos. |
| VEIC-09 | Principal claramente identificado e priorizado | Garagem deve separar visualmente `Principal` e `Outros veículos`, mantendo todos na mesma tela. |
| VEIC-13 | Sem principal, abrir na visão geral | Estado da garagem deve preservar visão geral quando nenhum ativo possui `principal == true`. |
</phase_requirements>

## Summary

O código atual já tem a fronteira correta para a fase: `Veiculo` preserva `id`, `ativo`, `principal` e campos cadastrais nulos; `VeiculoRepositorio` é a porta da UI; e `VeiculoRepositorioLocal` encapsula Drift/SQLite. Porém, o contrato só expõe `listarAtivos()` e `cadastrar()`, portanto edição e principal exigem novas operações de domínio/infraestrutura antes da UI. [VERIFIED: src/mobile/lib/funcionalidades/veiculos/dominio/veiculo.dart:2-23 — quote: `final String id;`, `final bool ativo;`, `final bool principal;`, `final String? apelido;`, `final int? odometroInicialKm;`]

A edição deve atualizar a linha existente por identificador, nunca apagar e recriar o veículo: isso preserva a identidade opaca e evita quebrar relacionamentos futuros. A troca de principal deve ser uma transação local única que desmarca o principal atual e marca o novo, com todas as queries aguardadas. A documentação oficial do Drift confirma que `transaction(() async { ... })` agrupa múltiplas escritas atomicamente e que todas as chamadas devem ser `await`ed. [CITED: https://drift.simonbinder.eu/dart_api/transactions/]

A tela de detalhes atual é somente leitura e a garagem navega para ela passando a entidade completa; o ponto de entrada de edição é, portanto, o detalhe. O formulário existente já possui proteção de descarte, validação e retorno booleano, mas ainda é cadastro-only e compara texto inicial vazio. A implementação deve extrair o modelo comum do formulário sem duplicar regras, inicializar os controles com `null` como vazio, marcar pendências de campos legados e não habilitar salvar quando o estado normalizado não mudou. [VERIFIED: src/mobile/lib/funcionalidades/veiculos/apresentacao/garagem_page.dart:55-64 — quote: `onTap: () => Navigator.push<void>(context, MaterialPageRoute(builder: (_) => DetalhesVeiculoPage(veiculo: veiculos[i])))`]

**Primary recommendation:** ampliar o contrato do repositório com atualização por `id` e uma operação `definirPrincipal`, implementar ambas atomicamente no adaptador Drift, reutilizar o formulário em modo edição e cobrir domínio, persistência e widgets com testes de regressão.

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|---|---|---|---|
| Editar/complementar campos | Browser / Client (Flutter UI) | API / Backend — | A UI coleta e valida; persistência local fica atrás do contrato existente. Não criar backend nesta fase. |
| Validar odômetro e placa | API / Backend (domínio local) | Browser / Client | Regras reutilizáveis já vivem em `VeiculoRegras`; o formulário pode exibir erros, mas o contrato de domínio deve ser a autoridade. |
| Atualizar veículo sem trocar identidade | Database / Storage | API / Backend | O adaptador Drift executa `UPDATE` por `id`; a entidade e relacionamentos não devem ser recriados. |
| Definir principal único | Database / Storage | API / Backend, Flutter UI | A exclusividade e a atomicidade dependem da operação local; confirmação e indicação pertencem à UI. |
| Priorizar principal na garagem | Browser / Client | Database / Storage | Ordenação/seções e destaque são apresentação sobre `Veiculo.principal`. |

## Standard Stack

### Core

| Library | Version | Purpose | Why Standard |
|---|---|---|---|
| Flutter | 3.47.5 instalado | UI, navegação, formulários e testes de widget | Framework já usado pelo projeto. [VERIFIED: ambiente local — `Flutter 3.47.5`] |
| Dart | 3.13.4 / constraint `^3.13.4` | Linguagem e testes | Constraint do projeto e SDK instalado. [VERIFIED: src/mobile/pubspec.yaml:21-22 — quote: `sdk: ^3.13.4`] |
| Drift | `^2.36.0` | SQLite type-safe, updates e transações | Dependência existente e camada de persistência aprovada. [VERIFIED: src/mobile/pubspec.yaml:39-40 — quote: `drift: ^2.36.0`] |
| Flutter Material | SDK Flutter | Formulários, `AlertDialog`, `PopScope`, seções e indicadores | Já usado pela UI; não adicionar biblioteca. [VERIFIED: src/mobile/lib/funcionalidades/veiculos/apresentacao/cadastro_veiculo_page.dart:1 — quote: `import 'package:flutter/material.dart';`] |

### Supporting

| Library | Version | Purpose | When to Use |
|---|---|---|---|
| `flutter_test` | SDK | Testes unitários/widget | Regras, repositório e fluxos de edição/principal. [VERIFIED: src/mobile/pubspec.yaml:43-47 — quote: `flutter_test:`] |
| `drift_dev` / `build_runner` | `^2.36.0` / `^2.17.1` | Regenerar código Drift após alterações de tabela/queries | Só se o plano alterar schema ou código gerado. [VERIFIED: src/mobile/pubspec.yaml:54-56 — quote: `drift_dev: ^2.36.0`, `build_runner: ^2.17.1`] |

**Installation:** Nenhuma instalação necessária; todas as dependências recomendadas já estão no `pubspec.yaml`. Não adicionar pacote externo.

## Package Legitimacy Audit

Não aplicável: a fase não recomenda instalar pacotes externos; usa somente dependências já existentes no projeto.

## Architecture Patterns

### System Architecture Diagram

```text
DetalhesVeiculoPage
  ├─ ação Editar
  v
Formulário compartilhado (modo edição)
  ├─ normaliza/valida campos + compara estado
  └─ salva somente se alterado
       v
VeiculoRepositorio (contrato)
  ├─ atualizar(id, dados) ──> VeiculoRepositorioLocal ──> UPDATE veiculos por id
  └─ definirPrincipal(id) ──> transaction: desmarca principal ativo -> marca id
       v
SQLite/Drift (offline)
       v
retorno atualizado -> detalhes atualizados -> ControladorGaragem.carregar()
       v
GaragemPage: Principal + Outros veículos | sem principal: visão geral
```

### Recommended Project Structure

```text
src/mobile/lib/funcionalidades/veiculos/
├── dominio/
│   ├── veiculo.dart
│   ├── veiculo_regras.dart
│   └── veiculo_repositorio.dart       # atualizar + definirPrincipal
├── dados/
│   ├── veiculo_repositorio_local.dart # UPDATE e transação Drift
│   └── tabelas/veiculos.dart           # manter schema nullable/legado
└── apresentacao/
    ├── cadastro_veiculo_page.dart     # extrair/reutilizar modo edição
    ├── detalhes_veiculo_page.dart     # ação Editar + principal
    ├── garagem_page.dart              # seções/priorização
    └── estado_garagem.dart             # recarga e estados
```

### Pattern 1: atualização por identidade

**What:** transformar os campos do formulário em um comando de atualização que carrega o `id` original e não gera novo id.

**When to use:** toda edição de veículo, inclusive complementação de legado.

**Example:**

```dart
await widget.repositorio.atualizar(veiculo.id, dadosValidados);
```

A assinatura exata é decisão de implementação; o requisito é que o `id` persistido seja argumento imutável da operação. [ASSUMED]

### Pattern 2: transação Drift para principal único

**What:** executar desmarcação e marcação dentro de `database.transaction`, aguardando cada escrita.

**When to use:** definir ou substituir o principal.

```dart
await _banco.transaction(() async {
  await (_banco.update(_banco.veiculos)
        ..where((t) => t.ativo.equals(true)))
      .write(const VeiculosCompanion(principal: Value(false)));
  await (_banco.update(_banco.veiculos)
        ..where((t) => t.id.equals(id) & t.ativo.equals(true)))
      .write(const VeiculosCompanion(principal: Value(true)));
});
```

Esse esqueleto é orientação de estrutura, não contrato final; confirmar nomes gerados e semântica de retorno ao implementar. A atomicidade e a exigência de `await` são documentadas pelo Drift. [CITED: https://drift.simonbinder.eu/dart_api/transactions/]

### Pattern 3: confirmação e retorno de rota

Usar `showDialog<bool>` para confirmação, `Navigator.pop(true)` para retornar sucesso e `PopScope` para interceptar voltar quando houver alterações não salvas. [CITED: https://docs.flutter.dev/cookbook/effects/nested-nav]

### Anti-Patterns to Avoid

- Recriar o veículo no salvamento: troca identidade e pode quebrar histórico/relacionamentos.
- Limpar todos os principais e depois marcar fora de transação: deixa estado intermediário e pode falhar deixando zero ou múltiplos principais.
- Converter `null` de legado em `0`, string vazia significativa ou placa fictícia: viola a representação legada aprovada.
- Validar somente na UI: a operação do repositório precisa proteger a invariável mesmo se chamada por outro fluxo.
- Promover automaticamente o primeiro veículo quando não houver principal: explicitamente fora das decisões D-13–D-16.

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---|---|---|---|
| Transação local | Flags/rollback manual em Dart | `Drift.transaction` | O banco garante atomicidade entre as escritas. [CITED: https://drift.simonbinder.eu/dart_api/transactions/] |
| Validação de placa | Nova regex na tela de edição | `VeiculoRegras.normalizarPlaca` e `placa` | Evita divergência entre cadastro e edição. [VERIFIED: src/mobile/lib/funcionalidades/veiculos/dominio/veiculo_regras.dart:24-37 — quote: `static String? placa(String valor)` e `static String? normalizarPlaca(String valor)`]
| Confirmação de saída | Interceptação manual específica de Android | `showDialog` + `PopScope` | APIs oficiais cobrem botão voltar e back preditivo. [CITED: https://docs.flutter.dev/cookbook/effects/nested-nav] |
| Identificador | Novo id no update | `Veiculo.id` existente | A tabela define `id` como primary key textual. [VERIFIED: src/mobile/lib/funcionalidades/veiculos/dados/tabelas/veiculos.dart:15-16,39-40 — quote: `TextColumn get id => text()();` e `primaryKey => {id}`] |

## Runtime State Inventory

Esta é uma fase de evolução/migração de comportamento; foi feita a pergunta canônica sobre estado fora do código.

| Category | Items Found | Action Required |
|---|---|---|
| Stored data | Registros SQLite locais podem conter campos cadastrais `NULL` por migração v1→v2. [VERIFIED: src/mobile/lib/funcionalidades/veiculos/dados/tabelas/veiculos.dart:27-37 — quote: `TextColumn get apelido => text().nullable()();`, `IntColumn get ano => integer().nullable()();`] | Nenhuma migração destrutiva; ler `NULL`, editar por `id` e gravar apenas o preenchimento confirmado. Testar legado. |
| Live service config | Nenhum serviço remoto no escopo offline. [VERIFIED: .planning/PROJECT.md:5-7 — quote: `A primeira entrega será totalmente funcional offline ... sem ... backend ... sincronização`] | Nenhuma. |
| OS-registered state | Nenhum registro OS identificado no escopo; a fase altera dados locais e UI, não tarefas/serviços. [ASSUMED] | Confirmar apenas se o plano incluir execução instalada além de testes. |
| Secrets/env vars | Nenhuma credencial ou segredo é usado pela garagem local. [VERIFIED: .planning/PROJECT.md:58-59 — quote: `não introduzir credenciais ou tokens na primeira entrega`] | Nenhuma. |
| Build artifacts / installed packages | Código gerado Drift (`banco_local.g.dart`) pode precisar ser regenerado se tabelas/consultas mudarem; não alterar manualmente. [VERIFIED: .planning/phases/02-cadastro-e-consulta-da-garagem/02-02-SUMMARY.md:15-19 — quote: `src/mobile/lib/nucleo/armazenamento/banco_local.g.dart`] | Rodar `dart run build_runner build --delete-conflicting-outputs` somente se schema/geração for alterado; validar diff. |

## Common Pitfalls

### Pitfall 1: unicidade da placa ao editar o próprio veículo

**What goes wrong:** consultar a placa sem excluir o `id` atual faz toda edição sem alteração ser rejeitada.

**Why it happens:** a criação usa índice único nullable, mas update precisa distinguir conflito de outro registro do próprio registro. [VERIFIED: src/mobile/lib/funcionalidades/veiculos/dados/tabelas/veiculos.dart:3 — quote: `@TableIndex(name: 'veiculos_placa_normalizada_unica', columns: {#placaNormalizada}, unique: true)`]

**How to avoid:** manter a restrição SQLite como última proteção e fazer o update do próprio id sem criar nova linha; mapear conflito de outro registro para `PlacaDuplicada`.

**Warning signs:** editar sem mudar placa retorna mensagem de duplicidade ou update captura erro genérico.

### Pitfall 2: regressão do odômetro por campo legado

**What goes wrong:** `null` é tratado como zero ou o valor digitado menor passa para persistência.

**Why it happens:** cadastro atual valida apenas não-negatividade; edição precisa comparar com o valor atual e preservar o original quando falhar. [VERIFIED: src/mobile/lib/funcionalidades/veiculos/dominio/veiculo_regras.dart:18-21 — quote: `if (numero == null || numero < 0) return 'Informe um odômetro válido.';`]

**How to avoid:** criar regra específica de edição que recebe o valor atual não nulo; para legado sem odômetro, exigir preenchimento válido sem inventar baseline.

### Pitfall 3: estado visual desatualizado após salvar/principal

**What goes wrong:** detalhes mostram a entidade antiga ou garagem não reordena após retorno.

**Why it happens:** `GaragemPage` recarrega somente quando a rota de cadastro retorna `true`; detalhes atualmente não tem retorno de edição/principal. [VERIFIED: src/mobile/lib/funcionalidades/veiculos/apresentacao/garagem_page.dart:47-50 — quote: `if (salvo == true) await controlador.carregar();`]

**How to avoid:** definir resultados de rota explícitos e chamar `controlador.carregar()` após sucesso; retornar detalhes atualizados, não a cópia antiga.

### Pitfall 4: múltiplas escritas sem `await`

**What goes wrong:** transação termina antes de query assíncrona ou ocorre falha de runtime.

**How to avoid:** `await` em toda escrita dentro da transação; cobrir rollback em teste. [CITED: https://drift.simonbinder.eu/dart_api/transactions/]

### Pitfall 5: back do Android ignora confirmação

**What goes wrong:** botão da AppBar protege descarte, mas botão físico/gestual perde alterações.

**How to avoid:** `PopScope(canPop: false, onPopInvokedWithResult: ...)` no modo edição. [CITED: https://docs.flutter.dev/cookbook/effects/nested-nav]

## Code Examples

### Form validation and save gating

O padrão oficial usa `GlobalKey<FormState>`, `TextFormField.validator` e `currentState!.validate()` antes do processamento. [CITED: https://docs.flutter.dev/cookbook/forms/validation]

```dart
if (!_formKey.currentState!.validate()) return;
if (!houveAlteracaoNormalizada) return;
await repositorio.atualizar(id, dados);
```

### Atomic principal replacement

```dart
await banco.transaction(() async {
  await desmarcarPrincipalAtivo();
  await marcarPrincipalAtivo(id);
});
```

A implementação concreta deve garantir que falha em qualquer etapa reverta a transação; não engolir a exceção. [CITED: https://drift.simonbinder.eu/dart_api/transactions/]

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|---|---|---|---|
| `WillPopScope` para back customizado | `PopScope` com `onPopInvokedWithResult` | Documentação Flutter atual consultada em 2026-12-15 | Planejar confirmação compatível com back preditivo. [CITED: https://docs.flutter.dev/cookbook/effects/nested-nav] |
| Duas escritas independentes para trocar principal | `Drift.transaction` | Padrão atual da API Drift | Evita estado intermediário e rollback manual. [CITED: https://drift.simonbinder.eu/dart_api/transactions/] |

**Deprecated/outdated:** Não adicionar pacote de formulário/estado; o projeto já usa Material, `StatefulWidget` e `ChangeNotifier`.

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|---|---|---|
| A1 | A assinatura exata de `atualizar` pode ser escolhida no planejamento mantendo `id` imutável. | Architecture Patterns | Planejamento pode precisar alinhar com casos de uso já existentes. |
| A2 | Não existem registros OS/serviços externos relevantes para esta fase. | Runtime State Inventory | Pode faltar validação em dispositivo instalado, mas não afeta o modelo local. |
| A3 | O odômetro nulo de legado não tem baseline comparável e deve exigir um primeiro valor válido. | Common Pitfalls | Requer decisão se produto quiser outra política para legado. |

## Open Questions

1. **Qual é a política exata para editar um legado com `odometroInicialKm == null`?**
   - What we know: D-12 exige preenchimento e proíbe valor fictício; VEIC-07 proíbe reduzir o valor atual.
   - What's unclear: sem valor atual, não há comparação numérica definida.
   - Recommendation: `DECISION NEEDED` no planejamento: aceitar qualquer inteiro não negativo como primeiro valor, ou exigir outro fluxo; não escolher silenciosamente.

2. **A confirmação de principal deve ser obrigatória também quando não existe outro principal?**
   - What we know: D-13 exige ação explícita com confirmação; D-14 define mensagem de substituição quando já existe outro.
   - What's unclear: texto/modal exato para o primeiro principal.
   - Recommendation: manter confirmação em ambos os casos; ajustar apenas a mensagem, sem criar regra automática.

3. **O estado de rota de detalhes deve retornar um `Veiculo` atualizado ou somente sinalizar recarga?**
   - What we know: D-05 exige detalhes atualizados e garagem recarregada; a tela atual recebe `Veiculo` por construtor.
   - What's unclear: contrato de navegação ainda não existe.
   - Recommendation: escolher um único resultado explícito no plano e testar que a garagem recarrega; evitar consulta direta da UI ao banco.

## Environment Availability

| Dependency | Required By | Available | Version | Fallback |
|---|---|---|---|---|
| Flutter | UI/testes | ✓ | 3.47.5 stable | — |
| Dart | domínio/geração | ✓ | 3.13.4 | — |
| Android device | validação mobile opcional desta fase | ✓ | SM S938B, Android 17/API 37 | Windows/Chrome para smoke, mas não substituem validação Android |
| Drift/build_runner | persistência/código gerado | ✓ via pubspec | Drift 2.36.0 / build_runner 2.17.1 declarados | — |

**Missing dependencies with no fallback:** Nenhuma observada.
**Missing dependencies with fallback:** Nenhuma observada; Android está conectado, embora a validação formal de plataforma esteja atribuída à Fase 4.

## Validation Architecture

A configuração desabilita explicitamente `workflow.nyquist_validation` (`false`), portanto esta seção é omitida conforme o contrato de pesquisa.

## Security Domain

A configuração mantém `security_enforcement: true`, mas a fase não introduz autenticação, rede, segredos ou dados remotos. Ainda assim, o limite de confiança UI → repositório local deve ser preservado.

### Applicable ASVS Categories

| ASVS Category | Applies | Standard Control |
|---|---|---|
| V2 Authentication | no | Fora do escopo; não adicionar autenticação. |
| V3 Session Management | no | Não há sessão. |
| V4 Access Control | no | Aplicativo local de usuário único nesta fase; não introduzir autorização fictícia. |
| V5 Input Validation | yes | Reutilizar `VeiculoRegras`; validar no domínio e tratar erros no adaptador. |
| V6 Cryptography | no | Nenhum segredo/criptografia novo. |

### Known Threat Patterns for Flutter + SQLite local

| Pattern | STRIDE | Standard Mitigation |
|---|---|---|
| Entrada cadastral inconsistente | Tampering | Validar e normalizar no domínio; não confiar somente em validação visual. |
| Escrita parcial na troca de principal | Tampering | Transação Drift e teste de rollback. [CITED: https://drift.simonbinder.eu/dart_api/transactions/] |
| Exposição do identificador opaco na UI | Information Disclosure | Continuar passando entidade internamente sem renderizar `id`; padrão atual não o exibe. [VERIFIED: src/mobile/lib/funcionalidades/veiculos/apresentacao/detalhes_veiculo_page.dart:13-29 — quote: campos renderizados são apelido, marca, modelo, ano, odômetro e placa] |

## Sources

### Primary (HIGH confidence)
- `src/mobile` source files — inspeção direta de domínio, repositório, Drift e UI.
- `.planning/REQUIREMENTS.md`, `ROADMAP.md`, `PROJECT.md` e `03-CONTEXT.md` — escopo e decisões do projeto.
- https://drift.simonbinder.eu/dart_api/transactions/ — transações, atomicidade e `await`.
- https://docs.flutter.dev/cookbook/forms/validation — validação oficial de formulário.
- https://docs.flutter.dev/cookbook/effects/nested-nav — confirmação e `PopScope`.

### Secondary (MEDIUM confidence)
- Nenhuma fonte secundária usada.

### Tertiary (LOW confidence)
- Nenhuma fonte terciária usada.

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH — dependências e versões foram lidas do `pubspec.yaml` e ambiente local.
- Architecture: HIGH — contrato, entidade, tabela, adaptador e telas foram abertos nesta sessão; decisões de assinatura futura estão marcadas `[ASSUMED]`.
- Pitfalls: HIGH — derivados de decisões da fase, código atual e documentação oficial Drift/Flutter.

**Research date:** 2026-12-15
**Valid until:** 2027-01-14 para stack estável; confirmar versões se o planejamento for executado depois.
