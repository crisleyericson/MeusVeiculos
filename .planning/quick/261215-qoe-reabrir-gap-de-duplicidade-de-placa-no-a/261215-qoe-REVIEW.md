---
quick_id: 261215-qoe
plan: 01
status: pass
reviewed_commits:
  - 47b2a31
  - 061b4a2
---

# Code Review — 261215-qoe (reabertura do gap de duplicidade de placa)

## Escopo revisado

- `src/mobile/lib/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart` (commit `061b4a2`)
- `src/mobile/test/funcionalidades/veiculos/veiculo_repositorio_local_test.dart` (commit `47b2a31`)
- `src/mobile/test/funcionalidades/veiculos/cadastro_veiculo_page_test.dart` (commit `47b2a31`, novo)

## Achados

Nenhum achado bloqueante.

- **Correção mínima e localizada (Rule 1 - bug):** o `catch` foi generalizado de
  `on SqliteException` para `catch (e)` seguido de um desembrulho explícito de
  `DriftRemoteException.remoteCause`. O `rethrow` é preservado para qualquer causa que não seja a
  violação específica da UNIQUE index de `placa_normalizada`, portanto outros erros (reais ou
  simulados) continuam propagando normalmente e caem no fallback genérico da apresentação — não há
  regressão na distinção entre `PlacaDuplicada` e demais falhas.
- **Nenhuma dependência nova.** `DriftRemoteException` já é parte do pacote `drift` (mesmo pacote já
  usado pelo projeto); o import adicional é `package:drift/isolate.dart show DriftRemoteException`.
- **Nenhuma mudança de contrato/arquitetura.** A restrição de unicidade (`veiculos_placa_normalizada_unica`),
  a normalização de placa (`VeiculoRegras.normalizarPlaca`) e o isolate de fundo usado em produção
  (`drift_flutter`'s `driftDatabase`) permanecem inalterados — a correção apenas trata corretamente a
  forma como a exceção chega ao chamador quando atravessa esse isolate, preservando D-09/D-10/D-11/D-26.
- **Testes cobrem a causa real, não um sintoma.** O novo teste em
  `veiculo_repositorio_local_test.dart` usa `NativeDatabase.createInBackground` com um arquivo SQLite
  real em diretório temporário, replicando fielmente o isolate de fundo de produção — esse teste
  falhava de forma legítima (RED, `DriftRemoteException<SqliteException(2067)...>`) antes da correção.
  O arquivo de teste evitou adicionar `package:path` como nova dependência direta, usando apenas
  `dart:io`/`Platform.pathSeparator`.
- **Cobertura de formulário real.** `cadastro_veiculo_page_test.dart` (novo) usa o repositório real
  (`VeiculoRepositorioLocal` + `BancoLocal.comExecutor(NativeDatabase.memory())`), não mocks, cobrindo
  tanto a mensagem específica com preservação de campos quanto uma falha real não relacionada à
  duplicidade (banco fechado antes do salvar) mantendo a mensagem genérica.

## Segurança

Sem superfície nova: não há novo endpoint, autenticação, segredo, upload ou SQL cru. A mudança trata
apenas o tipo de exceção capturado localmente. `Security Review: NOT REQUIRED`.

## Veredito

**PASS** — 0 achados ativos. Correção mínima, testada com Drift/SQLite real (incluindo o isolate de
fundo real de produção) e validada fisicamente no dispositivo (ver `261215-qoe-VERIFICATION.md`).
