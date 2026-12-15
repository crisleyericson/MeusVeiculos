---
phase: quick-261215-qoe
plan: 01
type: execute
wave: 1
depends_on: []
autonomous: false
requirements: [VEIC-02]
files_modified:
  - src/mobile/lib/funcionalidades/veiculos/apresentacao/cadastro_veiculo_page.dart
  - src/mobile/lib/funcionalidades/veiculos/dominio/veiculo_repositorio.dart
  - src/mobile/lib/funcionalidades/veiculos/dominio/veiculo_regras.dart
  - src/mobile/lib/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart
  - src/mobile/test/funcionalidades/veiculos/veiculo_repositorio_local_test.dart
  - src/mobile/test/funcionalidades/veiculos/cadastro_veiculo_page_test.dart
must_haves:
  truths:
    - Uma placa duplicada normalizada é rejeitada entre registros ativos ou inativos, preservando os dados digitados e mostrando a mensagem específica.
    - Erros inesperados continuam mostrando a mensagem genérica sem serem classificados como duplicidade.
    - A identificação do APK, a reprodução e a causa raiz são comprovadas antes da correção; a validação física posterior usa o banco existente e é gate independente bloqueável.
  artifacts:
    - path: src/mobile/test/funcionalidades/veiculos/veiculo_repositorio_local_test.dart
      provides: Regressões com repositório real e Drift/SQLite.
    - path: src/mobile/test/funcionalidades/veiculos/cadastro_veiculo_page_test.dart
      provides: Cobertura do formulário para duplicidade e falha inesperada.
  key_links:
    - from: src/mobile/lib/funcionalidades/veiculos/apresentacao/cadastro_veiculo_page.dart
      to: src/mobile/lib/funcionalidades/veiculos/dominio/veiculo_repositorio.dart
      via: CadastroVeiculo e tratamento de PlacaDuplicada
    - from: src/mobile/lib/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart
      to: src/mobile/lib/nucleo/armazenamento/banco_local.dart
      via: inserção real e tratamento seletivo de falhas SQLite
---

<objective>
Reabrir o gap de duplicidade da Fase 02, diagnosticar o APK corrigido no dispositivo antes de alterar produção, corrigir a causa demonstrada e validar a regressão automatizada e física. Preservar D-09, D-10, D-11 e D-26. Não iniciar Fase 03 nem executar push.
</objective>

<context>
@.planning/STATE.md
@.planning/ROADMAP.md
@.planning/phases/02-cadastro-e-consulta-da-garagem/02-CONTEXT.md
@.planning/phases/02-cadastro-e-consulta-da-garagem/02-uat-gap-new-vehicle-SUMMARY.md
@.planning/phases/02-cadastro-e-consulta-da-garagem/02-CODE-REVIEW.md
@.planning/phases/02-cadastro-e-consulta-da-garagem/02-UAT.md
@.planning/phases/02-cadastro-e-consulta-da-garagem/02-VERIFICATION.md
@src/mobile/lib/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart
@src/mobile/test/funcionalidades/veiculos/veiculo_repositorio_local_test.dart
</context>

<tasks>
<task type="tracer">
  <name>Diagnosticar a reprodução real ponta a ponta antes da correção</name>
  <files>src/mobile/lib/funcionalidades/veiculos/apresentacao/cadastro_veiculo_page.dart, src/mobile/lib/funcionalidades/veiculos/dominio/veiculo_repositorio.dart, src/mobile/lib/funcionalidades/veiculos/dominio/veiculo_regras.dart, src/mobile/lib/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart, src/mobile/lib/nucleo/armazenamento/banco_local.dart</files>
  <action>Sem modificar código de produção, identifique o dispositivo, applicationId, versão, caminho e horário do pacote instalado e compare com o APK corrigido e seus metadados/hash quando possível; registre o grau de certeza e não presuma que o pacote instalado corresponde ao artefato. Reproduza no formulário a entrada abc1234 contra o registro ABC1234 existente, observando mensagem, permanência do formulário e quantidade de registros; não apague dados nem limpe storage. Capture exceção e stack trace com ADB logcat filtrado pelo processo ou instrumentação temporária segura, sem coletar dados pessoais desnecessários nem publicar logs sensíveis; se a instrumentação exigir reinstalação, preserve o banco e registre como ela afeta a correspondência com o APK original. Percorra formulário → construção/normalização no domínio → repositório → inserção Drift/SQLite; registre tipo real, código, mensagem sanitizada e ponto de propagação. Diferencie fato, inferência e hipótese e identifique a causa comprovada, sem assumir que o catch de SqliteException é o defeito. Se dispositivo, APK identificável, reprodução ou stack não forem obtidos, registre BLOCKED e pare antes de corrigir; reporte a ação necessária ao usuário. Não considere testes automatizados como prova da reprodução física.</action>
  <verify><automated>adb devices -l</automated><fails_when>Falha se o comando retornar código diferente de 0 ou não listar um dispositivo em estado device; isso somente valida a pré-condição ADB, não a reprodução física.</fails_when><record>[VALIDATED: adb disponível como pré-condição; identidade do APK, reprodução, stack sanitizada e causa permanecem no human-check obrigatório]</record><human-check>Confirmar APK instalado, executar a tentativa no dispositivo físico e conferir registro sanitizado de exceção, stack, resultado e percurso completo.</human-check></verify>
  <done>Reprodução e identidade do artefato têm evidência rastreável e a causa está demonstrada; caso contrário, execução permanece BLOCKED, sem alegar diagnóstico concluído.</done>
</task>

<task type="auto" tdd="true">
  <name>Reproduzir em testes reais e corrigir somente a causa demonstrada</name>
  <files>src/mobile/test/funcionalidades/veiculos/veiculo_repositorio_local_test.dart, src/mobile/test/funcionalidades/veiculos/cadastro_veiculo_page_test.dart, src/mobile/lib/funcionalidades/veiculos/apresentacao/cadastro_veiculo_page.dart, src/mobile/lib/funcionalidades/veiculos/dominio/veiculo_repositorio.dart, src/mobile/lib/funcionalidades/veiculos/dominio/veiculo_regras.dart, src/mobile/lib/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart</files>
  <behavior>Para D-09, D-10 e D-26, inserir ABC1234 e tentar ABC1234, abc1234, ABC-1234, abc-1234 e variantes com espaços; inserir ABC1D23 e tentar abc1d23 e variantes com espaços. Cada tentativa equivalente deve lançar PlacaDuplicada e não inserir outro registro; testar também conflito com registro inativo e placas ausentes sem conflito. No formulário com repositório real, confirmar mensagem exata “Já existe um veículo cadastrado com esta placa.” e preservação dos campos. Uma falha inesperada distinta deve conservar “Não foi possível salvar o veículo. Tente novamente.”, sem ser confundida com duplicidade.</behavior>
  <action>Antes da correção, acrescente casos executáveis ao teste de repositório existente usando BancoLocal.comExecutor e NativeDatabase.memory, com inserção real e asserção do estado armazenado; adicione teste do formulário com o mesmo repositório real e teste de falha inesperada controlada. Inclua teste específico que reproduza o tipo/caminho observado na tarefa anterior. Execute RED e registre comando, saída, código de saída e confirmação de que a asserção alvo falhou pelo motivo diagnosticado; falha de infraestrutura ou compilação não é RED válido. Se não conseguir reproduzir o defeito em teste, pare e reporte a discrepância em vez de inventar causa. Corrija apenas os arquivos necessários ao caminho observado, preservando D-09, D-10, D-11 e D-26, a restrição de unicidade e a distinção de outros erros; não classifique toda falha de persistência como placa duplicada. Remova instrumentação temporária e evite dependências novas. Execute GREEN e os testes relacionados. Após alterações Dart/Flutter, tente hot reload ou hot restart quando houver app conectado; registre indisponibilidade sem substituir o gate físico.</action>
  <verify><automated>cd src/mobile && flutter test test/funcionalidades/veiculos/veiculo_repositorio_local_test.dart test/funcionalidades/veiculos/cadastro_veiculo_page_test.dart</automated><fails_when>Falha se o comando retornar código diferente de 0, se os testes não forem descobertos ou se qualquer asserção de regressão falhar.</fails_when><record>[VALIDATED: testes direcionados devem passar após a correção; RED legítimo e GREEN ficam registrados na evidência do plano]</record></verify>
  <done>RED legítimo e GREEN registrados; todas as variantes e falhas inesperadas têm cobertura; não há duplicata nem perda dos dados preenchidos; solução corresponde à causa observada.</done>
</task>

<task type="checkpoint:human-verify" gate="blocking-human">
  <name>Validar APK final no dispositivo físico preservando o banco</name>
  <files>.planning/phases/02-cadastro-e-consulta-da-garagem/02-UAT.md, .planning/phases/02-cadastro-e-consulta-da-garagem/02-VERIFICATION.md</files>
  <action>Após os testes direcionados, execute flutter analyze, suíte completa e build Android aplicável em src/mobile; registre comandos, saídas e estado avaliado. Instale o APK final como atualização preservando dados, sem uninstall, clear data ou migração destrutiva; se assinatura, identidade do pacote ou instalação impedir preservação, pare e solicite orientação, sem contornar. Identifique o artefato final instalado e confirme que os veículos anteriores continuam visíveis. No dispositivo físico, tente abc1234 contra ABC1234 existente: verificar mensagem específica literal, formulário e campos preservados, ausência de novo veículo e persistência após reabertura; registre evidência sanitizada, dispositivo, APK e resultado. Não altere registros existentes para preparar cenário sem autorização específica. Registre o resultado do subcenário 4a em .planning/phases/02-cadastro-e-consulta-da-garagem/02-UAT.md e atualize .planning/phases/02-cadastro-e-consulta-da-garagem/02-VERIFICATION.md somente conforme evidências reais, preservando outras pendências inclusive descarte e sem declarar Fase 02 integralmente concluída. Se aparelho, interação humana, instalação segura ou confirmação visual faltar, registre Mobile UAT: BLOCKED — human_needed com motivo e ação de retomada; não atribua PASS por testes. Aplicar Code Review consolidado ao estado material final, registrando o resultado em `.planning/quick/261215-qoe-reabrir-gap-de-duplicidade-de-placa-no-a/261215-qoe-REVIEW.md`; para esta alteração Flutter/local, gates aplicáveis são Code Review, suíte/build e Mobile UAT, enquanto UI Review web é NOT REQUIRED — Flutter nativo; Security Review é NOT REQUIRED — sem nova superfície de autenticação, autorização, segredo, rede, upload, SQL raw ou trust boundary. Registrar esses estados e evidências em `.planning/quick/261215-qoe-reabrir-gap-de-duplicidade-de-placa-no-a/261215-qoe-VERIFICATION.md` e preservar as pendências da Fase 02. Nenhum push, publicação ou Fase 03.</action>
  <verify><automated>cd src/mobile && flutter analyze && flutter test && flutter build apk --debug</automated><fails_when>Falha se analyze, qualquer teste ou build retornar código diferente de 0, houver erro de compilação/análise, ou o APK não for produzido no caminho esperado.</fails_when><record>[VALIDATED: análise, suíte e build são checks automatizados; não substituem o Mobile UAT físico]</record><human-check>No dispositivo físico com banco existente, confirmar mensagem específica, ausência de duplicação e preservação após reabertura; conferir identidade do APK final e registrar resultado.</human-check></verify>
  <done>Mobile UAT recebe PASS somente com prova física completa; caso contrário fica BLOCKED e o gap permanece aberto. Testes, build, review e pendências são registrados sem promover a fase.</done>
</task>
</tasks>

<threat_model>
## Limites de confiança
Entrada do usuário atravessa formulário, domínio e banco local; diagnóstico e atualização do APK podem expor ou afetar dados existentes.

| ID | Categoria | Severidade | Disposição | Mitigação |
|---|---|---|---|---|
| T-QOE-01 | Integridade | média | mitigate | Restrições de unicidade e regressões reais comprovam ausência de registros duplicados. |
| T-QOE-02 | Divulgação | média | mitigate | Sanitizar logcat e não registrar dados pessoais ou conteúdo integral do banco. |
| T-QOE-03 | Perda de dados | alta | mitigate | Atualização preserva banco; parar se assinatura ou instalação exigir limpeza. |
</threat_model>

<verification>
Executar os testes direcionados, análise, suíte e build especificados; verificar independentemente evidência física e Code Review no estado final. Não declarar o gap resolvido quando qualquer gate obrigatório estiver BLOCKED.
</verification>

<success_criteria>
A causa real foi registrada, as regressões SQLite reais passam, os erros continuam diferenciados e o APK final foi validado em dispositivo físico com dados preservados. A execução não inclui Fase 03 nem push.
</success_criteria>

<output>
Registrar evidências e resumo de execução conforme o workflow quick-full/validate em .planning/quick/261215-qoe-reabrir-gap-de-duplicidade-de-placa-no-a/; preservar o estado e reportar bloqueios ao orquestrador.
</output>
