---
phase: 03-edicao-e-veiculo-principal
reviewed: 2026-12-16T00:00:00Z
depth: standard
files_reviewed: 4
files_reviewed_list:
  - src/mobile/lib/funcionalidades/veiculos/apresentacao/detalhes_veiculo_page.dart
  - src/mobile/lib/funcionalidades/veiculos/apresentacao/cadastro_veiculo_page.dart
  - src/mobile/lib/funcionalidades/veiculos/apresentacao/garagem_page.dart
  - src/mobile/test/funcionalidades/veiculos/garagem_page_test.dart
findings:
  critical: 0
  warning: 2
  info: 2
  total: 4
  necessity: 0
status: issues_found
---

# Phase 03: Code Review Report

Este arquivo contem DUAS revisoes, em ordem cronologica inversa:

1. **Revisao do plano 03-04 (gap D-20)** — estado material `4c09f23..a04b780` (esta secao; frontmatter acima refere-se a ela).
2. **Revisao original dos planos 03-01..03-03** — preservada integralmente mais abaixo, com sua "Resolução" (historico; nao alterado).

---

# Revisao do plano 03-04 (D-20)

**Reviewed:** 2026-12-16T00:00:00Z
**Depth:** standard
**Escopo:** commits 04f2464, 7a0bf88, d8f9b32, 62051e3 (intervalo `4c09f23..a04b780`); arquivos de codigo: `detalhes_veiculo_page.dart`, `garagem_page_test.dart`. Lidos para contexto: `cadastro_veiculo_page.dart`, `garagem_page.dart`, `estado_garagem.dart`, `veiculo.dart`, `veiculo_repositorio.dart`, `veiculo_repositorio_local.dart`, `detalhes_veiculo_page_test.dart`.
**Status:** issues_found (0 Critical, 2 Warning, 2 Info)

## Summary

A correcao de D-20 esta correta no que foi especificado. Verificado por leitura e por execucao (`flutter test test/funcionalidades/veiculos`: 50/50 aprovados):

- `DetalhesVeiculoPage` virou `StatefulWidget`; apos salvar edicao, `_editar` (linhas 29-54) so reage a `CadastroVeiculo` (cancelar/voltar do formulario devolve `null` e nao altera nada), checa `mounted` antes de `setState` e reconstrui `_veiculo` preservando `id`, `ativo` e `principal` do estado anterior. A segunda edicao usa `_veiculo` atualizado, entao `VeiculoRegras.odometroEdicao` compara contra o odometro mais recente (era a causa raiz do D-20: base stale permitia reduzir odometro).
- `PopScope(canPop: !_alterado)` + `Navigator.pop(context, true)` (linhas 60-64): sair sem edicao devolve `null` (sem recarga); sair apos edicao devolve `true` (recarga). Nenhum risco de pop duplicado: pops programaticos (estrela, `_salvar` do formulario) nao passam por `onPopInvokedWithResult` com `didPop == false`.
- Nao ha uso de `context` apos `await` sem guarda em codigo novo; o `GaragemPage._abrirDetalhes` apos `await` usa apenas `controlador`.
- O fluxo de salvamento em andamento do formulario (`canPop: !_alterado && !_salvando`, ja corrigido em WR-02 anterior) continua intacto; nenhuma regressao em 03-01..03-03 encontrada.
- Os 4 testes novos mais o RED->GREEN provam de fato o D-20: o repositorio fake e fiel (id estavel, `atualizar` persiste), asserta-se AppBar/ListTile atualizados, `atualizacoes`, contagem de `leituras` (recarga so quando houve alteracao) e a saida via `handlePopRoute` (voltar do sistema).

Restam dois pontos de robustez (um deles preexistente mas agora ao lado do `PopScope` alterado) e dois itens menores. Nenhum bloqueia o D-20.

## Warnings

### WR-05: Voltar durante `definirPrincipal` em andamento deixa a garagem stale (ou recarrega antes do commit)

**File:** `src/mobile/lib/funcionalidades/veiculos/apresentacao/detalhes_veiculo_page.dart:100-104` (interacao com `:60-64`)
**Issue:** Entre o fechamento do dialogo de confirmacao e o fim de `await repositorio.definirPrincipal(veiculo.id)` a tela continua interativa. Se o usuario acionar o voltar nesse intervalo:
- sem edicao previa (`_alterado == false`): `canPop` e `true`, a rota sai com `null`; ao terminar a escrita, `context.mounted` e `false` (linha 102) e a garagem nunca recarrega, ficando com o principal antigo apesar do sucesso da escrita (mesmo padrao do WR-02 original, agora na estrela);
- com edicao previa (`_alterado == true`): o `PopScope` devolve `true` imediatamente e a garagem inicia `carregar()` possivelmente antes de a transacao de `definirPrincipal` ser confirmada, podendo ler o estado antigo.
Nao foi introduzido pelo 03-04 (o fluxo da estrela vem de 03-02/03-03), mas o plano 03-04 passou a depender do `PopScope` desta mesma pagina, e a janela e a mesma classe de defeito ja corrigida no formulario. Nao ha teste cobrindo esse intervalo.
**Fix:** Marcar um `bool _processando` durante a operacao da estrela (`setState` antes/depois, com `mounted`) e usar `canPop: !_alterado && !_processando`, ignorando o voltar em `onPopInvokedWithResult` enquanto `_processando` (e desabilitando o `IconButton`). Exemplo:
```dart
canPop: !_alterado && !_processando,
onPopInvokedWithResult: (didPop, _) {
  if (!didPop && !_processando) Navigator.pop(context, true);
},
```
e `onPressed: _processando ? null : () async { ... }` com `_processando = true/false` em `try/finally`.

### WR-06: Teste "definir principal apos editar" nao prova identidade/principal preservados e acopla-se a contagem interna de leituras

**File:** `src/mobile/test/funcionalidades/veiculos/garagem_page_test.dart:56-57, 69-82, 256-278`
**Issue:** O requisito do D-20 inclui preservar `id`/`ativo`/`principal` apos editar. Na cobertura atual:
- `RepositorioPersistente.definirPrincipal` e um no-op (linhas 56-57) e nao registra o `id` recebido; o teste da linha 256 nao verifica que o id chamado e `'v1'` nem que o principal mudou, so que a garagem recarregou (`leituras == 3`). Uma regressao que passasse id errado ao repositorio passaria despercebida.
- Para `principal: true` (fixture padrao, linha 69-82), nenhuma asserção verifica que a estrela "Definir como principal" continua ausente apos editar. Trocar `principal: _veiculo.principal` por `false` na copia (linha 45 de `detalhes_veiculo_page.dart`) nao quebra nenhum teste novo com `principal: true`.
- `expect(repositorio.leituras, 3) // inicial + checagem de principal + recarga` depende de a pagina chamar `listarAtivos()` para decidir o titulo do dialogo; mudar essa implementacao interna quebra o teste sem mudar o comportamento observavel.
**Fix:** Fazer o fake registrar `ultimoPrincipalDefinido = id` (e, idealmente, atualizar a lista) e assertar `expect(repositorio.ultimoPrincipalDefinido, 'v1')`; no teste de edicao com `principal: true`, adicionar `expect(find.byTooltip('Definir como principal'), findsNothing)` apos salvar; trocar a contagem exata de `leituras` por `greaterThan`/assercao do conteudo exibido na garagem.

## Info

### IN-03: Resultado de rota polimorfico e sem tipo (`true` | `CadastroVeiculo` | `null`)

**File:** `src/mobile/lib/funcionalidades/veiculos/apresentacao/detalhes_veiculo_page.dart:30,39`; `cadastro_veiculo_page.dart:123`; `garagem_page.dart:31-38`
**Issue:** Tres telas trocam resultados via `Navigator.push<Object?>` com contrato implicito (`bool` no cadastro novo, `CadastroVeiculo` na edicao, `true` nos detalhes), e cada consumidor faz `is!`/`!= null`. Funciona hoje, mas e fragil: um novo tipo de resultado passara silenciosamente pelos filtros. Nao propor mudanca de UX.
**Fix:** (opcional) Documentar o contrato em doc-comments de `CadastroVeiculoPage`/`DetalhesVeiculoPage` ou introduzir um tipo selado de resultado em uma proxima fase.

### IN-04: Limpeza dos testes depende de chegar ao fim e fixture inline duplicada

**File:** `src/mobile/test/funcionalidades/veiculos/garagem_page_test.dart:109-115, 118-174`
**Issue:** `_encerrar` (pumpWidget vazio + `controlador.dispose()`) so roda se todas as `expect` anteriores passarem; numa falha, o controlador vaza e pode gerar ruido secundario. O primeiro teste (118-174) repete inline a fixture/abertura que `_repositorioUnico`/`_abrirDetalhes` ja encapsulam (dois estilos coexistem no mesmo arquivo).
**Fix:** Usar `addTearDown(controlador.dispose)` dentro de `_abrirDetalhes` e reaproveitar os helpers no primeiro teste.

---

_Reviewed (03-04): 2026-12-16T00:00:00Z_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_

---

# Revisao original (planos 03-01..03-03) — historico preservado (frontmatter original: files_reviewed 11, critical 0, warning 0, info 2, total 2, status clean pos-correcao)

# Phase 03: Code Review Report

**Reviewed:** 2026-12-16T00:00:00Z
**Depth:** standard
**Files Reviewed:** 11
**Status:** clean (pós-correção — ver "Resolução" ao final; achados Critical/Warning originais corrigidos e revalidados)

## Summary

Reviewed the combined state of plans 03-01, 03-02, 03-03 (dirty-state gap closure) and the subsequent lint-fix commit, covering vehicle cadastro/edit, vehicle details, "definir veículo principal", the local Drift repository, domain validation rules, and their tests.

Most of the implementation is sound: `CadastroVeiculo`'s constructor correctly trims/normalizes and validates fields, the "duplicate plate" detection correctly unwraps `DriftRemoteException.remoteCause` to reach the real `SqliteException` (with a helpful comment on *why*), `definirPrincipal` is properly transactional (unset-then-set, with rollback on not-found), and there is an existing, passing test guarding against leaking raw SQL/file-path details to the user.

However, the one feature this phase is named for — marking a vehicle as the "veículo principal" — is broken end to end in the UI: after confirming "Definir como principal", the garagem list never reloads, so the user does not see the change reflected (CR-01). This was not caught by the test suite because the only test that exercises this path cannot observe the symptom (the widget under test has no parent route to receive the popped value). Three further issues weaken robustness and maintainability: missing error handling around the "definir principal" repository calls (WR-01), a race between the back button and an in-flight save that can silently drop a successful save from the UI (WR-02), and a test-only hook leaking into a production class's public constructor (WR-03). Two minor duplication/style items round out the findings.

Necessity review (per `necessity-review.md`) was performed; no impossible-state guards, already-defended-elsewhere checks, cargo-culted patterns, phantom requirements, or generality-without-instantiation were found in the reviewed diff. The single-implementation `VeiculoRepositorio` interface is a legitimate DI/test seam and is explicitly out of scope for a necessity finding per the taxonomy's negative-space rule.

## Critical Issues

### CR-01: "Definir como principal" never refreshes the garagem list — core phase feature is broken

**File:** `src/mobile/lib/funcionalidades/veiculos/apresentacao/detalhes_veiculo_page.dart:53-57`
**File (consumer):** `src/mobile/lib/funcionalidades/veiculos/apresentacao/garagem_page.dart:93-105` and `garagem_page.dart:123-135` (duplicated)

**Issue:** `DetalhesVeiculoPage` pops with a plain `bool` after setting a vehicle as principal:

```dart
if (confirmar == true) {
  await repositorio!.definirPrincipal(veiculo.id);
  if (!context.mounted) return;
  Navigator.pop(context, true);   // <-- bool, not CadastroVeiculo
}
```

`GaragemPage`, which pushed this route, only reloads the list when the popped value is a `CadastroVeiculo` (this is correct for the "edit" flow, since `CadastroVeiculoPage` pops `cadastro` when editing — see `cadastro_veiculo_page.dart:123`):

```dart
final atualizado = await Navigator.push<Object?>(
  context,
  MaterialPageRoute(builder: (_) => DetalhesVeiculoPage(...)),
);
if (atualizado is CadastroVeiculo) {   // bool `true` never satisfies this
  await controlador.carregar();
}
```

Because `true` is a `bool`, not a `CadastroVeiculo`, this check is always `false` for the "definir principal" flow, so `controlador.carregar()` is never invoked. The garagem list (both the "Principal" section header and the vehicle grouping) keeps showing stale principal status after the user explicitly changed it, with no other trigger to refresh it. This is the headline behavior of this phase ("edição e veículo principal") and is not a cosmetic issue — the write succeeds in the database but the UI lies about it until some unrelated reload happens (e.g., app restart).

This exact bug is duplicated in two places in `garagem_page.dart` (the "Principal" section list, lines 93-105, and the "Outros veículos" section list, lines 123-135), since the push+refresh block was copy-pasted (see IN-01).

**Why tests did not catch this:** `detalhes_veiculo_page_test.dart`'s "confirma substituição do principal e permite cancelar" test (lines 68-96) only asserts `repositorio.definicoes == 1`; it never inspects the value `Navigator.pop` was called with, and in that test `DetalhesVeiculoPage` is the `MaterialApp.home` (no parent route), so the `pop` call is a no-op there and the symptom can't surface. `garagem_page_test.dart` has no test that navigates into `DetalhesVeiculoPage`, sets a vehicle as principal, returns, and asserts a reload occurred (confirmed via search: no combination of `definirPrincipal`/`is CadastroVeiculo`/`controlador.carregar` appears together in that file).

**Fix:** Make the refresh condition reflect "something changed", not "the result happens to be a `CadastroVeiculo`". Since the only non-null pop values from `DetalhesVeiculoPage` are `true` (principal changed) or a `CadastroVeiculo` (edited), checking non-null is sufficient and correct for both call sites:

```dart
// garagem_page.dart, both onTap callbacks:
if (atualizado != null) {
  await controlador.carregar();
}
```

(Extracting the duplicated callback into one shared method, per IN-01, means this fix only needs to be written once.)

## Warnings

### WR-01: No error handling around "definir principal" repository calls

**File:** `src/mobile/lib/funcionalidades/veiculos/apresentacao/detalhes_veiculo_page.dart:28-58`
**Issue:** The star-icon `onPressed` callback calls `repositorio!.listarAtivos()` (line 29) and `repositorio!.definirPrincipal(veiculo.id)` (line 54) with no `try`/`catch`. `definirPrincipal` can throw `StateError('Veículo ativo não encontrado.')` (`veiculo_repositorio_local.dart`, inside the transaction) if the vehicle became inactive/was removed concurrently, or propagate a `SqliteException`/`DriftRemoteException` on any I/O failure. Unlike `cadastro_veiculo_page.dart`'s `_salvar()` (lines 108-135), which wraps repository calls in a full `try`/`on ...`/`catch`/`finally` with a user-facing `_erro` message, this flow has none: an exception here becomes an unhandled Future error, and the user gets no feedback — just an icon that appeared to do nothing.
**Fix:** Wrap the body in `try`/`catch`, surface a `SnackBar` (or similar) with a message like "Não foi possível definir o veículo como principal.", mirroring the established pattern in `cadastro_veiculo_page.dart`.

### WR-02: Back navigation during an in-flight save can silently drop a successful save

**File:** `src/mobile/lib/funcionalidades/veiculos/apresentacao/cadastro_veiculo_page.dart:139-147`
**Issue:**
```dart
child: PopScope(
  canPop: !_alterado || _salvando,
  onPopInvokedWithResult: (didPop, _) async {
    if (!didPop && !_salvando) { ... }
  },
```
When `_salvando == true`, `canPop` evaluates to `true`, so the OS back gesture pops the route immediately, bypassing the save flow entirely — even though the on-screen Cancel/Save buttons are correctly disabled during saving. If the user triggers the back gesture while `_salvar()`'s `await` is still in flight, the page is popped with `null` before the save completes. When `_salvar()` later finishes, `mounted` is now `false` (widget disposed by the pop), so its own `Navigator.pop(context, ...)` call is skipped by the `if (mounted)` guard. Net effect: the write can succeed in the database, but the caller (e.g. `GaragemPage`) received `null` instead of `true`/the `cadastro`, so it never calls `controlador.carregar()` — the UI stays stale despite a successful write, with no exception and no visible symptom to debug by.
**Fix:** Keep `canPop` `false` whenever a save is in flight, regardless of `_alterado`, so the back gesture is intercepted (and can simply be ignored, or queued, while saving) instead of allowed through:
```dart
canPop: !_alterado && !_salvando,
```
(then the existing `onPopInvokedWithResult` guard, which already checks `!_salvando`, will correctly intercept and no-op the back press while saving).

### WR-03: Test-only hook exposed on a production class's public constructor

**File:** `src/mobile/lib/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart:14,17`
**Issue:**
```dart
VeiculoRepositorioLocal(this._banco, {this.antesDeMarcarPrincipal});
...
final void Function()? antesDeMarcarPrincipal;
```
This public constructor parameter's sole purpose, confirmed in `veiculo_repositorio_local_test.dart` ("rollback preserva principal quando a marcação falha", around lines 157-170), is to inject a mid-transaction failure to test rollback behavior of `definirPrincipal`. Unlike the `VeiculoRepositorio` interface (a legitimate DI/test seam), this is a raw, white-box timing hook into one specific method's internal transaction, reachable by any production code that constructs `VeiculoRepositorioLocal` — it widens the production API purely to support one test.
**Fix:** Annotate with `@visibleForTesting` (package:meta), or move the hook behind a `VeiculoRepositorioLocal.paraTeste(...)`-style constructor / test-only subclass, so the default production constructor does not expose it.

### WR-04: Duplicated push+refresh block in `garagem_page.dart`

**File:** `src/mobile/lib/funcionalidades/veiculos/apresentacao/garagem_page.dart:92-105` and `:122-135`
**Issue:** The `onTap` callback that pushes `DetalhesVeiculoPage` and conditionally reloads is copy-pasted verbatim between the "Principal" list section and the "Outros veículos" list section. This duplication is exactly why CR-01 exists in two places at once — a future fix applied to only one copy would silently leave the bug in the other.
**Fix:** Extract a single shared method, e.g.:
```dart
Future<void> _abrirDetalhes(BuildContext context, Veiculo veiculo) async {
  final atualizado = await Navigator.push<Object?>(
    context,
    MaterialPageRoute(
      builder: (_) => DetalhesVeiculoPage(veiculo: veiculo, repositorio: repositorio),
    ),
  );
  if (atualizado != null) await controlador.carregar();
}
```
and call it from both `ListTile.onTap` sites.

## Info

### IN-01: Repeated null-assertion pattern for `repositorio` in `detalhes_veiculo_page.dart`

**File:** `src/mobile/lib/funcionalidades/veiculos/apresentacao/detalhes_veiculo_page.dart:29,54,69`
**Issue:** `repositorio!` is dereferenced three separate times inside callbacks already guarded by an enclosing `if (repositorio != null ...)`. Not a bug (each use is correctly guarded), but repeated non-null assertions across a widget are a readability smell.
**Fix:** Bind a local, e.g. `final repo = repositorio!;` once near the top of each callback, and use `repo` thereafter.

### IN-02: `VeiculoRepositorioLocal.atualizar` does not restrict updates to active vehicles

**File:** `src/mobile/lib/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart:51-63`
**Issue:** The `where` clause filters only on `t.id.equals(id)`, so an inactive (soft-deleted) vehicle's fields can still be updated through this method, unlike `definirPrincipal`, which explicitly requires `t.ativo.equals(true)`. There is currently no UI path that reaches this (the garagem list only ever offers edit on vehicles from `listarAtivos()`), so this is not exploitable today, but it is an inconsistency with the sibling method's intent that could become a real gap if another caller is added later.
**Fix:** Add `..and(t.ativo.equals(true))` (or equivalent) to the `where` clause for consistency with `definirPrincipal`, or document why `atualizar` is intentionally allowed on inactive rows.

---

## Resolução (pós-correção)

Todos os achados Critical e Warning confirmados nesta revisão foram corrigidos via `gsd-executor`, em worktree isolado, e integrados à `main` por fast-forward. Os dois achados Info (IN-01, IN-02) foram deixados como estão, por decisão consistente com a política do GSD: achados Info não bloqueiam gate e não exigem correção automática.

- **CR-01 (RESOLVIDO)**: extraído método único `_abrirDetalhes(context, veiculo)` em `garagem_page.dart`, eliminando os dois blocos duplicados e trocando a condição de recarga de `atualizado is CadastroVeiculo` para `atualizado != null`. Isso também resolve WR-04 (duplicação). Adicionado teste de regressão `definir principal nos detalhes recarrega a lista da garagem` em `garagem_page_test.dart`, com evidência RED (falha reproduzida ao reverter temporariamente para a condição original) e GREEN (passa com o fix). Commit: `42cca70` — `fix(03): corrigir reload apos definir principal na garagem`.
- **WR-01 (RESOLVIDO)**: `onPressed` da estrela em `detalhes_veiculo_page.dart` envolvido em `try/catch`, exibindo `SnackBar` com "Não foi possível definir o veículo como principal." em caso de exceção. Commit: `2fab097` — `fix(03): tratar erro ao definir veiculo principal`.
- **WR-02 (RESOLVIDO)**: `canPop` em `cadastro_veiculo_page.dart` corrigido de `!_alterado || _salvando` para `!_alterado && !_salvando`, impedindo que o back do SO descarte um save em andamento. Commit: `0d6f94e` — `fix(03): impedir pop durante salvamento em andamento`.
- **WR-03 (RESOLVIDO)**: parâmetro `antesDeMarcarPrincipal` em `veiculo_repositorio_local.dart` anotado com `@visibleForTesting` (via `package:flutter/foundation.dart`). Commit: `5959316` — `fix(03): restringir hook de teste a visibleForTesting`.
- **WR-04 (RESOLVIDO)**: coberto pelo mesmo refactor do CR-01 (extração de `_abrirDetalhes`).
- **IN-01 / IN-02**: não corrigidos — nits de estilo/consistência sem exploração possível hoje, não bloqueiam o gate de Code Review.

**Revalidação:** suíte de testes direcionada reexecutada após o merge na `main` (`flutter test` sobre `cadastro_veiculo_page_test.dart`, `detalhes_veiculo_page_test.dart`, `garagem_page_test.dart`, `veiculo_repositorio_local_test.dart`, `estado_garagem_test.dart`): **37/37 testes passando**, incluindo o novo teste de regressão do CR-01.

`03-REVIEW.md` (Plan-Check desta fase) não foi tocado em nenhum momento deste processo.

---

_Reviewed: 2026-12-16T00:00:00Z_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
_Resolution applied: 2026-12-16T00:00:00Z (gsd-executor + revalidação orquestrador)_
