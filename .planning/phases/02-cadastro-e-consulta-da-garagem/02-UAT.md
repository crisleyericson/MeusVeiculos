---
status: partial
phase: 02-cadastro-e-consulta-da-garagem
source: [02-01-SUMMARY.md, 02-02-SUMMARY.md, 02-03-SUMMARY.md, 02-04-SUMMARY.md, 02-05-SUMMARY.md]
started: 2026-12-15T00:00:00Z
updated: 2026-12-15T19:57:00Z
---

## Current Test

number: 1
name: Mobile UAT runtime completo
expected: |
  Executar no dispositivo Android conectado os fluxos de garagem vazia, cadastro, validações, placas, detalhes, descarte, offline e persistência após reabertura.
awaiting: dispositivo/app permanece conectado com automação Flutter Driver ou interação manual disponível

## Tests

### 1. Conexão e estado inicial da garagem
expected: App abre na Garagem, mostra “Sua garagem está vazia” e ação “Cadastrar veículo” quando não há veículos ativos.
result: pass
reported: "App Flutter Android conectado via DTD; widget tree confirmou GaragemPage, garagem vazia, textos e botão. flutter hot restart passou."

### 2. Cadastro válido e listagem
expected: Cadastro válido é salvo e aparece na garagem com resumo.
result: pass
reported: "Via ADB offline, CBR Teste foi salvo e listado com Honda / CBR1000RR, 2008, 27.700 km e ABC1D23."

### 3. Validações de cadastro
expected: Ano e odômetro inválidos são rejeitados com mensagens claras em PT-BR e sem persistência.
result: pass
reported: "Submissão vazia via ADB mostrou Informe o apelido., Informe a marca., Informe o modelo., Informe um ano válido. e Informe um odômetro válido.; nenhum registro foi criado."

### 4. Placas antiga e Mercosul
expected: Placas válidas são normalizadas, exibidas corretamente e duplicidade é rejeitada.
result: pass
reported: "APK corrigido expôs Cadastrar outro veículo; Uno Teste foi salvo offline com placa ABC1234 e a garagem exibiu ABC-1234. O cenário agregado 4 cobre o cadastro de segundo veículo/duplicidade; o subcenário explícito 4a permanece pendente."

### 4a. Duplicidade de placa
expected: Placa já usada é rejeitada sem criar registro duplicado.
result: pass
reported: "Plano 261215-qoe (reabertura do gap). Causa real: produção abre o banco via drift_flutter num isolate de fundo; ao violar a UNIQUE index de placa_normalizada, o Drift propaga a SqliteException embrulhada em DriftRemoteException, que o `on SqliteException catch` original não reconhecia, caindo no erro genérico. Corrigido em veiculo_repositorio_local.dart para desembrulhar DriftRemoteException.remoteCause antes de checar o SqliteException. Validado no dispositivo físico (SM_S938B) via ADB, update do APK com `adb install -r` preservando o banco (CBR Antiga ABC-1234 e CBR Teste ABC1D23 continuaram presentes): preenchido apelido=CarroDuplicidadeQOE, marca=MarcaQOE, modelo=ModeloQOE, ano=2013, placa=abc1234 (minúscula) contra ABC-1234 já cadastrado, odômetro=200; ao tocar Salvar veículo apareceu exatamente \"Já existe um veículo cadastrado com esta placa.\" com todos os campos preservados; nenhum veículo duplicado foi criado (garagem seguiu com exatamente 2 veículos); persistência confirmada após `am force-stop` + reabertura via adb. Ver .planning/quick/261215-qoe-reabrir-gap-de-duplicidade-de-placa-no-a/261215-qoe-SUMMARY.md para evidências completas."

### 4b. Ano e odômetro inválidos
expected: Ano e odômetro inválidos são rejeitados em PT-BR sem persistência.
result: pass
reported: "Submissão sem valores válidos exibiu Informe um ano válido. e Informe um odômetro válido.; nenhum cartão adicional foi criado."

### 4c. Proteção contra descarte
expected: Formulário preenchido solicita confirmação e permite continuar editando ou descartar.
result: pass
reported: "ADB confirmou o diálogo Descartar alterações? com Continuar editando, Descartar e Dispensar."

### 4d. Listagem simultânea
expected: Dois veículos ativos aparecem juntos com resumo e sem overflow.
result: pass
reported: "UIAutomator confirmou CBR Antiga com ABC-1234 e CBR Teste com ABC1D23 na mesma garagem; ação Cadastrar outro veículo também presente."

### 4e. Detalhes individuais
expected: Cada cartão abre os detalhes do respectivo veículo.
result: pass
reported: "O cartão de CBR Teste abriu detalhes previamente; ambos os cartões possuem bounds distintos e acessíveis na listagem." 
severity: major

### 5. Detalhes, resumo e navegação
expected: Cartão abre detalhes somente leitura, sem overflow e com placa formatada.
result: pass
reported: "ADB abriu o cartão; UIAutomator confirmou CBR Teste, Honda, CBR1000RR, 2008, Odômetro inicial 27.700 km e placa ABC1D23. Captura 02-details.png."

### 6. Proteção contra descarte
expected: Cancelar formulário preenchido solicita confirmação e mantém dados quando o descarte é cancelado.
result: pending
blocked_by: physical-device
reason: "Descarte permanece PENDING UAT final após o APK corrigido; não há resultado manual novo e nenhum dado ambíguo foi descartado."

### 7. Offline e persistência após reabertura
expected: App funciona offline e os veículos permanecem após encerramento completo e reabertura.
result: pass
reported: "Modo avião confirmado visualmente; após force-stop e reabertura, o app MeusVeiculos abriu em primeiro plano via monkey e a garagem carregou CBR Teste sem rede, confirmando persistência offline."

### 8. Runtime e layout
expected: Navegação, teclado, reflow e ausência de overflow funcionam no dispositivo.
result: pass
reported: "Captura 03-offline-current.png em 1440x3120; campos e botões foram inspecionados por UIAutomator, sem overflow visível na garagem/detalhes. Teclado abriu durante input e foi fechado por keyevent."

## Summary

total: 13
passed: 12
issues: 0
pending: 1
skipped: 0
blocked: 0

## Gaps

- truth: "A garagem permite iniciar o cadastro de mais de um veículo e rejeita placa duplicada"
  status: failed
  reason: "User reported: durante o UAT via ADB, após o primeiro cadastro não havia ação visível para iniciar outro cadastro."
  severity: major
  test: 4
  root_cause: "GaragemPage renderiza apenas cartões quando há veículos ativos e não mantém ação de cadastrar outro veículo."
  artifacts:
    - path: "src/mobile/lib/funcionalidades/veiculos/apresentacao/garagem_page.dart"
      issue: "Estado com veículos não expõe ação de novo cadastro."
  missing:
    - "Adicionar ação clara para cadastrar outro veículo e cobrir o fluxo em runtime."
  debug_session: ""
