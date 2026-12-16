---
phase: 03-edicao-e-veiculo-principal
plan: 261216-lst
type: execute
wave: 1
depends_on: []
files_modified:
  - src/mobile/lib/funcionalidades/veiculos/apresentacao/detalhes_veiculo_page.dart
  - src/mobile/test/funcionalidades/veiculos/garagem_page_test.dart
autonomous: true
requirements: [VEIC-06, VEIC-08, VEIC-09]
estimate:
  tokens: 36000
  raw_tokens: 18000
  tasks: 3
  confidence: low
must_haves:
  truths:
    - "Enquanto definirPrincipal esta em andamento, o voltar do sistema e a seta da AppBar nao saem dos detalhes, com ou sem edicao previa (WR-05; D-20 preservado: sair apos edicao ainda devolve true e recarrega a garagem)."
    - "A estrela de definir principal fica desabilitada enquanto a operacao esta em andamento."
    - "A garagem so recarrega depois que a escrita concluiu: ao concluir, a rota sai com true e a garagem exibe o novo principal; a recarga nao se perde quando nao houve edicao previa."
    - "O teste de definir principal apos editar assere que o fake recebeu o id 'v1' e verifica o conteudo exibido (selo Principal), sem depender da contagem exata de leituras (WR-06)."
    - "Existe teste com principal: true provando que a estrela Definir como principal continua ausente apos editar, e uma mutacao temporaria de principal na copia do veiculo o faz falhar (WR-06)."
    - "Escopo restrito aos dois arquivos; pubspec.yaml, pubspec.lock e src/mobile/windows/flutter/generated_plugin* nao sao alterados nem commitados; IN-03 e IN-04 ficam apenas registrados."
  artifacts:
    - path: src/mobile/lib/funcionalidades/veiculos/apresentacao/detalhes_veiculo_page.dart
      provides: "Estado _processando que bloqueia o voltar e desabilita a estrela durante definirPrincipal"
    - path: src/mobile/test/funcionalidades/veiculos/garagem_page_test.dart
      provides: "Fake fiel com registro de id e escrita bloqueavel; testes WR-05 e WR-06"
    - path: .gsd/tdd-evidence/261216-lst/record.json
      provides: "Registro RED validado por check tdd-red-evidence (ignorado pelo git; resumo no SUMMARY)"
    - path: .planning/quick/261216-lst-fase-03-plano-03-04-corrigir-wr-05-e-wr-/261216-lst-SUMMARY.md
      provides: "Resumo com evidencia RED/GREEN, mutacao de sanidade e notas fora de escopo"
  key_links:
    - from: src/mobile/lib/funcionalidades/veiculos/apresentacao/detalhes_veiculo_page.dart
      to: src/mobile/lib/funcionalidades/veiculos/apresentacao/garagem_page.dart
      via: "Navigator.pop(context, true) somente apos definirPrincipal concluir; _abrirDetalhes recarrega quando o resultado e nao nulo"
    - from: src/mobile/test/funcionalidades/veiculos/garagem_page_test.dart
      to: src/mobile/lib/funcionalidades/veiculos/apresentacao/detalhes_veiculo_page.dart
      via: "fake RepositorioPersistente com Completer segura definirPrincipal; handlePopRoute e pageBack tentam sair durante a escrita"
---

<objective>
Corrigir os achados WR-05 e WR-06 do code review do plano 03-04 (`.planning/phases/03-edicao-e-veiculo-principal/03-CODE-REVIEW.md`, topo do arquivo), sem alterar UX alem do necessario.

- WR-05: `DetalhesVeiculoPage` deve ignorar o voltar (sistema e AppBar) e desabilitar a estrela enquanto `definirPrincipal` esta em andamento, no mesmo padrao do WR-02 do formulario (commit 0d6f94e, `canPop: !_alterado && !_salvando`). Efeito observavel: a garagem so recarrega depois da escrita concluida e a recarga nao se perde quando nao houve edicao previa.
- WR-06: fortalecer `garagem_page_test.dart` (fake registra o id recebido; teste com `principal: true` prova que a estrela continua ausente apos editar; contagem exata `leituras == 3` trocada por assercao de conteudo).

Purpose: fechar a janela de corrida entre voltar e a escrita do principal (mesma classe do WR-02) e blindar a regressao D-20/VEIC-06 (identidade e principal preservados) contra mutacoes silenciosas.
Output: correcao em `detalhes_veiculo_page.dart`, testes em `garagem_page_test.dart`, evidencia RED/GREEN em `.gsd/tdd-evidence/261216-lst/` e o SUMMARY do quick.

Cobertura de fontes (auditoria): GOAL (corrigir WR-05 e WR-06) -> Tasks 1 e 2; REQ VEIC-06 (identidade preservada apos editar), VEIC-08 e VEIC-09 (definir e exibir principal) -> Tasks 1 e 2; RESEARCH -> nao se aplica (sem pesquisa); CONTEXT D-05 e D-20 (permanecer nos detalhes apos editar; sair apos edicao recarrega) -> preservados e cobertos por regressao nas Tasks 1 e 3. Fora de escopo, apenas registrar no SUMMARY: IN-03 e IN-04.
</objective>

<execution_context>
@~/.claude/gsd-core/workflows/execute-plan.md
@~/.claude/gsd-core/templates/summary.md
</execution_context>

<context>
@.planning/phases/03-edicao-e-veiculo-principal/03-CODE-REVIEW.md
@.planning/phases/03-edicao-e-veiculo-principal/03-04-PLAN.md
@.planning/phases/03-edicao-e-veiculo-principal/03-04-SUMMARY.md
@src/mobile/lib/funcionalidades/veiculos/apresentacao/detalhes_veiculo_page.dart
@src/mobile/lib/funcionalidades/veiculos/apresentacao/garagem_page.dart
@src/mobile/test/funcionalidades/veiculos/garagem_page_test.dart

Estado observado no planejamento (fonte de verdade para escopo, nao historico): HEAD `785326e` em `main`; arquivos modificados no checkout principal: apenas `src/mobile/windows/flutter/generated_plugin_registrant.cc`, `generated_plugin_registrant.h` e `generated_plugins.cmake` (saida de `flutter pub get`; NAO fazem parte deste plano e NAO devem ser commitados). `.gsd/` inteiro e ignorado pelo git (`.gsd/.gitignore` com `*`), portanto um worktree novo NAO contem `.gsd/tdd-evidence/03-04/`.

Contrato de evidencia reutilizado de `03-04-PLAN.md` / `03-04-SUMMARY.md`: registro `record.json` com `command`, `exitCode`, `output` (XML JUnit integral), `targetTest`, `targetFile`, `expected`, `actual`, `reportPath`, `runStartedAt`, `reportModifiedAt`, `adapter`, `semanticAssessment`; adaptador `flutter-machine-to-junit.cjs <jsonl> <stderr> <exit-code> <xml>`; gate `check tdd-red-evidence ... --raw` deve responder `RED_EVIDENCE_OK`. SHA-256 de referencia: adaptador `17759e3cbda91354b406afe1a52ac67436006db18c02b91efa744243e9ae0850`, teste do adaptador `082736576d30a0235f3da8f88cd44bfea84a9bdcbe54da63306884aa3f973aa7`.

Ambiente Flutter (autorizado pelo usuario): em worktree novo, em `src/mobile`, rodar `flutter pub get --offline --enforce-lockfile`; se o cache for insuficiente, `flutter pub get --enforce-lockfile`. Confirmar `src/mobile/.dart_tool/package_config.json` e que `git diff --exit-code -- src/mobile/pubspec.yaml src/mobile/pubspec.lock` segue limpo.
</context>

<tasks>

<task type="tracer" tdd="true">
  <name>Task 1: WR-05 — bloquear voltar e estrela enquanto definirPrincipal esta em andamento (RED/GREEN)</name>
  <files>src/mobile/test/funcionalidades/veiculos/garagem_page_test.dart, src/mobile/lib/funcionalidades/veiculos/apresentacao/detalhes_veiculo_page.dart</files>
  <precondition>O adaptador `flutter-machine-to-junit.cjs` e seu teste existem no checkout principal em `.gsd/tdd-evidence/03-04/` (ignorados pelo git) e `src/mobile/.dart_tool/package_config.json` existe apos o pub get do worktree.</precondition>
  <behavior>
    - Sem edicao previa: abrir detalhes de veiculo nao principal, confirmar "Definir como principal" com a escrita segurada (Completer), acionar o voltar do sistema (`tester.binding.handlePopRoute()`): a tela permanece nos detalhes (tooltip `Editar` presente) e a estrela esta desabilitada (`onPressed` nulo). Ao liberar a escrita, a rota sai com `true`, a garagem fica visivel e exibe o selo `Principal` (recarga nao perdida). O fake registrou o id `v1` ao iniciar a escrita.
    - Com edicao previa (`_alterado == true`): editar o apelido, repetir o fluxo e acionar a seta da AppBar (`tester.pageBack()`) durante a escrita: permanece nos detalhes com o apelido novo; so apos liberar a escrita volta a garagem com o apelido novo e o selo `Principal`.
    - D-20 preservado: sem processamento em andamento, sair apos edicao ainda devolve `true` e recarrega (testes existentes seguem verdes); sair sem edicao devolve `null` sem recarga.
    - A falha RED do teste alvo ocorre na asseracao de permanencia nos detalhes (`Editar` ausente porque a rota foi popada), nunca por compilacao, setup ou descoberta.
  </behavior>
  <action>
    Passo 0 (ambiente e adaptador). Confirme a raiz de trabalho com `git rev-parse --show-toplevel`, branch e HEAD; registre-os antes da primeira edicao. Em `src/mobile` rode o pub get conforme a secao de ambiente do contexto e confirme `package_config.json`. Na raiz do worktree: `mkdir -p .gsd/tdd-evidence/261216-lst`; se `.gsd/tdd-evidence/.gitignore` nao existir, crie-o com o unico conteudo `*`; confirme `git check-ignore -q .gsd/tdd-evidence/261216-lst/record.json` e PARE se falhar. Descubra a raiz do checkout principal como o diretorio pai de `git rev-parse --path-format=absolute --git-common-dir` e COPIE (nao reescreva) `flutter-machine-to-junit.cjs` e `flutter-machine-to-junit.test.cjs` de `.gsd/tdd-evidence/03-04/` dessa raiz para `.gsd/tdd-evidence/261216-lst/`. Confira os dois SHA-256 contra os valores de referencia do contexto; se um arquivo faltar ou o hash divergir, PARE e reporte BLOCKED (ambiente) sem recriar o adaptador. Rode `node --test .gsd/tdd-evidence/261216-lst/flutter-machine-to-junit.test.cjs` na raiz do worktree; qualquer falha para a tarefa.

    Passo 1 (testes primeiro, somente `garagem_page_test.dart`). Estenda o fake `RepositorioPersistente` sem quebrar os testes existentes: um campo lista `principaisDefinidos` que registra cada id recebido por `definirPrincipal` no inicio da chamada; um campo opcional `Completer<void>? bloqueioDefinirPrincipal` cujo `future` e aguardado dentro de `definirPrincipal` depois do registro do id; e, apos o await, a atualizacao fiel da lista (o veiculo do id passa a `principal: true` preservando os demais campos e os outros veiculos passam a `principal: false`). Adicione dois `testWidgets` com nomes somente ASCII, ambos contendo o trecho `durante definir principal em andamento`: o teste alvo A, nomeado `voltar do sistema durante definir principal em andamento nao sai dos detalhes e a garagem recarrega ao concluir`, e o teste B, nomeado `voltar da AppBar durante definir principal em andamento apos editar nao sai dos detalhes`. Ambos usam `_repositorioUnico(principal: false)`, `_abrirDetalhes` e, no B, `_editarApelido(tester, 'Carro 2')`, definem `bloqueioDefinirPrincipal` antes de tocar a estrela (`find.byTooltip('Definir como principal')`), confirmam o dialogo com `find.widgetWithText(FilledButton, 'Definir como principal')` seguido de `pumpAndSettle`, e so entao tentam sair (A: `handlePopRoute`; B: `pageBack`). Ordem das asseracoes no A: primeiro `principaisDefinidos` igual a `['v1']` (prova que a escrita comecou, validando o setup), depois ainda nos detalhes (`find.byTooltip('Editar')` findsOneWidget e `find.widgetWithText(AppBar, 'Carro')`), depois estrela desabilitada via `tester.widget<IconButton>(find.widgetWithIcon(IconButton, Icons.star_border)).onPressed` nulo; so entao `complete()` no Completer, `pumpAndSettle`, e verificar `find.text('Minha garagem')` findsOneWidget, `find.text('Principal')` findsOneWidget, sem contar leituras; encerrar com `_encerrar`. O B segue a mesma ordem com `find.widgetWithText(AppBar, 'Carro 2')` durante a escrita e `find.text('Carro 2')` mais `find.text('Principal')` ao final. Rode os demais testes do arquivo uma vez para provar que a extensao do fake nao os quebrou (todos verdes, exceto os dois novos).

    Passo 2 (RED com evidencia, contrato do plano 03-04). Antes de tocar producao: grave `date -u +%Y-%m-%dT%H:%M:%SZ` em `.gsd/tdd-evidence/261216-lst/red-run-started-at.txt`; em `src/mobile` execute apenas o teste A pelo nome completo com `flutter test test/funcionalidades/veiculos/garagem_page_test.dart --plain-name "<nome completo do A>" --machine`, redirecionando stdout para `../../.gsd/tdd-evidence/261216-lst/red.jsonl` e stderr para `red.stderr` no mesmo diretorio, e grave o exit code original do Flutter (`$?` imediatamente apos o comando) em `red.exitcode` (esperado diferente de zero). Converta com `node .gsd/tdd-evidence/261216-lst/flutter-machine-to-junit.cjs <jsonl> <stderr> <exit-code> <xml>` na raiz, passando o valor numerico lido de `red.exitcode` e gerando `red.xml`; preserve todos os insumos e o XML sem edita-los. Monte `record.json` com um script Node temporario ou `node -e` usando `JSON.stringify` em UTF-8 (nao edite JSON a mao), com todos os campos do contrato: `command`, `exitCode` (o do Flutter), `output` (XML integral), `targetTest` (nome exatamente como emitido no XML), `targetFile`, `expected` (permanece nos detalhes com a estrela desabilitada ate a escrita concluir), `actual` (a observada na saida), `reportPath`, `runStartedAt`, `reportModifiedAt` (mtime do `red.xml` em ISO), `adapter`. Execute `node "$HOME/.claude/gsd-core/bin/gsd-tools.cjs" check tdd-red-evidence .gsd/tdd-evidence/261216-lst/record.json --raw` na raiz e exija `RED_EVIDENCE_OK`. Confirme semanticamente que o alvo executou e falhou na asseracao de permanencia nos detalhes (`Editar` ausente: rota popada pelo voltar durante a escrita), com as asseracoes anteriores aprovadas, e grave `semanticAssessment` no registro e no SUMMARY. Se o gate rejeitar, ou a falha for de compilacao, setup, descoberta ou outra asseracao, PARE, corrija o teste (nova tentativa `attempt2-*`) e nunca fabrique evidencia nem avance ao GREEN. Rode tambem o teste B no estado RED sem registro formal e anote que falha pela mesma classe de asseracao. Commit RED somente do arquivo de teste: `git add src/mobile/test/funcionalidades/veiculos/garagem_page_test.dart` e mensagem `test(03-04): RED - voltar durante definir principal em andamento nao deve sair dos detalhes (WR-05)` com a linha de coautoria exigida.

    Passo 3 (GREEN, somente `detalhes_veiculo_page.dart`, per WR-05 e D-20). Adicione o campo `bool _processando = false` junto de `_alterado`, com comentario curto referenciando WR-05 e o padrao do WR-02. No `PopScope`, passe `canPop` a `!_alterado && !_processando` e, em `onPopInvokedWithResult`, so chame `Navigator.pop(context, true)` quando `!didPop && !_processando` (voltar ignorado durante o processamento; D-20 mantido fora dele). No `IconButton` da estrela use `onPressed: _processando ? null : <o fluxo atual>`. Dentro do fluxo atual da estrela (inalterado em listarAtivos, dialogo, definirPrincipal, `Navigator.pop(context, true)` e SnackBar de erro do WR-01): marque `_processando = true` por `setState` no inicio (somente se `mounted`) e restaure `false` num bloco `finally` guardado por `mounted`. Nao altere o botao Editar, `_editar`, textos, rotas nem o contrato de resultado da rota (`true` ou `null`). Nao ha dependencia nova e nenhum import novo e necessario.

    Passo 4 (GREEN com evidencia). Reexecute o mesmo comando do A com `--machine`, gravando `green.jsonl`, `green.stderr`, `green.exitcode` (esperado 0) e convertendo para `green.xml` com o adaptador; confirme que o A e o B passam e que os demais testes de `garagem_page_test.dart` e `detalhes_veiculo_page_test.dart` seguem verdes. Commit GREEN somente do arquivo de producao: `git add src/mobile/lib/funcionalidades/veiculos/apresentacao/detalhes_veiculo_page.dart` e mensagem `fix(03-04): impedir voltar e estrela durante definir principal em andamento (WR-05)` com a linha de coautoria exigida. Nunca use `git add -A`; confirme com `git status --short` que `generated_plugin*`, `pubspec.yaml` e `pubspec.lock` nao entraram em commit algum. Nota para o SUMMARY, sem corrigir: o botao Editar continua habilitado durante a escrita (fora do escopo definido pelo usuario).
  </action>
  <verify>
    <automated>node --test .gsd/tdd-evidence/261216-lst/flutter-machine-to-junit.test.cjs</automated>
    <automated>node "$HOME/.claude/gsd-core/bin/gsd-tools.cjs" check tdd-red-evidence .gsd/tdd-evidence/261216-lst/record.json --raw</automated>
    <automated>cd src/mobile && flutter test test/funcionalidades/veiculos/garagem_page_test.dart test/funcionalidades/veiculos/detalhes_veiculo_page_test.dart</automated>
    <fails_when>O adaptador ou o gate RED rejeita a evidencia; o teste alvo A ou o B falha; qualquer teste existente de garagem ou detalhes regride; o voltar durante a escrita sai dos detalhes ou a estrela permanece habilitada.</fails_when>
  </verify>
  <done>Evidencia RED valida (`RED_EVIDENCE_OK`, falha na asseracao de permanencia nos detalhes) e GREEN dos testes A e B; o voltar do sistema e da AppBar e ignorado e a estrela fica desabilitada durante definirPrincipal; ao concluir, a garagem recarrega e mostra o principal; D-20 e testes existentes verdes; dois commits (RED e GREEN) sem arquivos alheios.</done>
</task>

<task type="auto" tdd="true">
  <name>Task 2: WR-06 — fortalecer testes de definir principal apos editar (id, principal true, conteudo)</name>
  <files>src/mobile/test/funcionalidades/veiculos/garagem_page_test.dart</files>
  <behavior>
    - O teste `definir principal após editar continua recarregando a garagem` assere `principaisDefinidos` igual a `['v1']` e o conteudo exibido (`Carro 2` e `Principal` na garagem), sem a contagem exata `leituras == 3` nem o comentario que a justificava.
    - Novo teste com `principal: true`: antes e depois de editar o apelido, `find.byTooltip('Definir como principal')` e `findsNothing`, `find.byTooltip('Editar')` segue presente, o AppBar mostra o apelido novo, o veiculo persistido mantem `id == 'v1'` e `principal == true`, e `principaisDefinidos` fica vazio.
    - Sanidade de mutacao: trocar temporariamente `principal: _veiculo.principal` por `principal: false` na copia do veiculo de `_editar` faz o novo teste falhar na asseracao da estrela; apos reverter, passa.
  </behavior>
  <action>
    Em `garagem_page_test.dart`, per WR-06: (1) no teste existente de definir principal apos editar (usa `_repositorioUnico(principal: false)`), troque o bloco `expect(repositorio.leituras, 3)` e seu comentario por asseracoes de conteudo: `expect(repositorio.principaisDefinidos, ['v1'])`, `find.text('Principal')` findsOneWidget (o fixture parte de `principal: false`, entao o selo so aparece se a garagem recarregou apos a escrita) e a manutencao de `find.text('Carro 2')` e `find.text('Minha garagem')`; nao use `greaterThan` nem contagem de leituras como prova. Nao altere as contagens `leituras` dos demais testes (elas provam recarga versus nao recarga). (2) Acrescente o teste `estrela de definir principal continua ausente apos editar veiculo principal` com `_repositorioUnico()` (padrao `principal: true`), `_abrirDetalhes` e `_editarApelido(tester, 'Carro 2')`, com as asseracoes do bloco behavior; encerre com `_encerrar`. Nao toque IN-04 (teardown e fixture duplicada) nem IN-03: apenas registre ambos no SUMMARY como fora de escopo. (3) Mutacao de sanidade, depois que os commits da Task 1 estiverem feitos: edite temporariamente `detalhes_veiculo_page.dart` trocando `principal: _veiculo.principal` por `principal: false` na reconstrucao de `_veiculo` dentro de `_editar`, rode apenas o novo teste (`--plain-name "estrela de definir principal continua ausente apos editar veiculo principal"`) e confirme que FALHA na asseracao da estrela; reverta a edicao por `Edit`, rode o teste de novo (passa) e prove a reversao com `git diff --exit-code -- src/mobile/lib/funcionalidades/veiculos/apresentacao/detalhes_veiculo_page.dart`. Registre os dois resultados no SUMMARY. Commit somente do arquivo de teste: `git add src/mobile/test/funcionalidades/veiculos/garagem_page_test.dart` e mensagem `test(03-04): fortalecer teste de definir principal apos editar (WR-06)` com a linha de coautoria exigida.
  </action>
  <verify>
    <automated>cd src/mobile && flutter test test/funcionalidades/veiculos/garagem_page_test.dart</automated>
    <automated>git diff --exit-code -- src/mobile/lib/funcionalidades/veiculos/apresentacao/detalhes_veiculo_page.dart</automated>
    <fails_when>O teste existente ainda depende de `leituras == 3`; o novo teste com principal true falha no codigo correto ou passa com a mutacao temporaria; o arquivo de producao termina com a mutacao aplicada.</fails_when>
  </verify>
  <done>Fake registra e o teste assere o id `v1`; teste com principal true protege a estrela ausente (mutacao detectada e revertida, producao sem diff); contagem exata de leituras substituida por conteudo; commit unico apenas do arquivo de teste.</done>
</task>

<task type="auto">
  <name>Task 3: Regressao completa, analise e resumo do quick</name>
  <files>.planning/quick/261216-lst-fase-03-plano-03-04-corrigir-wr-05-e-wr-/261216-lst-SUMMARY.md</files>
  <action>
    Em `src/mobile` execute `flutter test test/funcionalidades/veiculos`, depois a suite completa `flutter test` e `flutter analyze` (esperado `No issues found`). Falha de regressao ou analise dentro destes dois arquivos retorna ao executor para corrigir no escopo WR-05/WR-06; falha fora do escopo e registrada, nao corrigida. Confirme o escopo: `git diff --name-only 785326e..HEAD` (785326e e o HEAD observado no planejamento e ancestral da base do executor) lista, alem de artefatos `.planning/` do proprio quick, somente `detalhes_veiculo_page.dart`, `garagem_page_test.dart` e o SUMMARY; `git diff --exit-code 785326e..HEAD -- src/mobile/pubspec.yaml src/mobile/pubspec.lock` limpo. Em worktree isolado (git-dir diferente de git-common-dir), se `git status --short` mostrar `src/mobile/windows/flutter/generated_plugin_registrant.cc`, `generated_plugin_registrant.h` ou `generated_plugins.cmake` modificados pelo pub get, restaure-os ao HEAD com `git checkout --` apenas nesses tres caminhos; no checkout principal nao toque neles. Crie `261216-lst-SUMMARY.md` (Markdown obrigatorio, autorizado pelo usuario; se alguma ferramenta ou hook recusar a escrita, pare e reporte a operacao, o texto exato do erro e sua origem) com: commits RED, GREEN e do WR-06 e seus SHAs; comando RED, exit code original, `RED_EVIDENCE_OK`, `semanticAssessment`, SHA-256 dos arquivos de `.gsd/tdd-evidence/261216-lst/` (evidencia ignorada pelo git e removida com o worktree: o SUMMARY e o registro duravel); resultados GREEN, da mutacao de sanidade, dos testes da pasta veiculos, da suite completa e do analyze; mapeamento WR-05 e WR-06 para as correcoes; notas fora de escopo (IN-03, IN-04 e o botao Editar habilitado durante a escrita); e a pendencia explicita de que Code Review independente do novo estado material, revalidacao de Mobile UAT afetado e verificacao final sao da coordenacao. Nao altere VERIFICATION, UAT, 03-REVIEW nem 03-CODE-REVIEW.
  </action>
  <verify>
    <automated>cd src/mobile && flutter test</automated>
    <automated>cd src/mobile && flutter analyze</automated>
    <automated>git diff --exit-code 785326e..HEAD -- src/mobile/pubspec.yaml src/mobile/pubspec.lock</automated>
    <fails_when>Qualquer teste da suite falha, o analyze reporta issues, pubspec muda ou o diff inclui arquivos fora dos dois arquivos de codigo e do SUMMARY.</fails_when>
  </verify>
  <done>`flutter test` completo verde, `flutter analyze` sem issues, escopo de arquivos confirmado, SUMMARY criado e commitado com evidencias e notas fora de escopo; Fase 03 nao e declarada concluida por este quick.</done>
</task>

</tasks>

<threat_model>
## Trust Boundaries

| Boundary | Description |
|----------|-------------|
| Detalhes -> repositorio (escrita de principal) | Operacao assincrona de escrita atravessa a navegacao; sair da rota durante a escrita separa o resultado da UI. |
| Detalhes -> garagem (resultado da rota) | O resultado `true` dispara a recarga da lista exibida ao usuario. |

## STRIDE Threat Register

Os IDs continuam apos o maior existente na fase (T-03-08 no plano 03-04).

| Threat ID | Category | Component | Severity | Disposition | Mitigation Plan |
|-----------|----------|-----------|----------|-------------|-----------------|
| T-03-09 | Tampering | `DetalhesVeiculoPage` PopScope durante `definirPrincipal` | medium | mitigate | `_processando` com `canPop: !_alterado && !_processando` e voltar ignorado em `onPopInvokedWithResult`; testes A e B reproduzem voltar do sistema e da AppBar com escrita segurada e exigem recarga so apos a conclusao. |
| T-03-10 | Tampering | Estrela de definir principal (toque repetido durante a escrita) | low | mitigate | `onPressed` nulo enquanto `_processando`; asseracao `onPressed` nulo no teste A. |
| T-03-SC | Tampering | Dependencias Flutter / adaptador local | high | mitigate | Nenhuma dependencia nova: `flutter pub get --offline --enforce-lockfile` (ou `--enforce-lockfile`), `pubspec.yaml` e `pubspec.lock` verificados sem diff; adaptador copiado e conferido por SHA-256, nao reescrito. |
</threat_model>

<verification>
Executar o RED nomeado com gate `RED_EVIDENCE_OK` e o GREEN (Task 1), os testes do arquivo e a mutacao de sanidade (Task 2), `flutter test` da pasta veiculos, suite completa e `flutter analyze` (Task 3). Gates de coordenacao fora deste plano: Code Review independente do novo estado material, Mobile UAT afetado, verificacao final e atualizacao de STATE/ROADMAP/REQUIREMENTS.
</verification>

<success_criteria>
WR-05: voltar (sistema e AppBar) ignorado e estrela desabilitada durante `definirPrincipal`, recarga da garagem apos a conclusao, D-20 intacto. WR-06: id `v1` assertado, estrela ausente com `principal: true` protegida por mutacao, contagem exata trocada por conteudo. Escopo limitado a dois arquivos de codigo; evidencia RED/GREEN verificavel; `flutter test` completo e `flutter analyze` limpos; nenhum avanco para a Fase 04.
</success_criteria>

<output>
Create `.planning/quick/261216-lst-fase-03-plano-03-04-corrigir-wr-05-e-wr-/261216-lst-SUMMARY.md` when done.
</output>
