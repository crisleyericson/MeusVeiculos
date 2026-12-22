# Proposal

## Why

Após a consolidação da gestão de manutenções (versão 1.4.0+6, schema 6), o usuário já registra o histórico de abastecimentos, leituras de odômetro e serviços realizados, mas ainda não consegue acompanhar vencimentos futuros (revisões, troca de óleo, documentos, seguro ou inspeções) por data e/ou quilometragem nem receber avisos locais antes e no momento do vencimento. Entregar o módulo de lembretes e vencimentos offline-first (RF-06, RF-09) completa o ciclo preventivo do uso pessoal diário sem depender de servidor ou conectividade.

## What Changes

- **Novo módulo `lib/funcionalidades/lembretes/`** (domínio, dados e apresentação): cadastro, edição, consulta (ativos e histórico de concluídos), conclusão, exclusão reversível (`excluidoEm` + desfazer) e cálculo puro de status (`emDia`, `proximo`, `vencido`, `concluido`).
- **Critérios de vencimento e antecedência (L1):** suporte a vencimento por data, por quilometragem ou ambos; quando ambos existem, prevalece o primeiro critério atingido (RN-05). Antecedência padrão de **7 dias** (data) e **200 km** (odômetro), editável ou desabilitável individualmente por lembrete.
- **Recorrência opcional (L2):** repetição por dias, meses, quilometragem ou combinação dos critérios aplicáveis; ao concluir, o app solicita data e quilometragem reais da conclusão e gera o próximo lembrete de forma atômica, preservando o lembrete concluído no histórico e prevenindo geração duplicada; sem sugerir intervalos de fabricante.
- **Notificações locais no Android (L3):** aviso na antecedência configurada e no vencimento, sem duplicação para o mesmo evento; horário padrão `08:00` editável por lembrete (critérios por data); agendamento inexato (sem `SCHEDULE_EXACT_ALARM`); reavaliação de lembretes por km a cada atualização de odômetro; funcionamento completo da UI mesmo se `POST_NOTIFICATIONS` for negada; reagendamento/cancelamento após edição, conclusão, exclusão, restauração de backup e reinicialização do dispositivo; falhas de agendamento não impedem nem perdem a persistência; operação 100% offline.
- **Integração com odômetro e manutenções (L4):** status por km derivado dinamicamente do odômetro atual do veículo; categoria de manutenção (`CategoriaManutencao`) e vínculo opcional com manutenção validados no mesmo veículo e conta; atalho opcional "Registrar manutenção" ao concluir lembrete relacionado e atalho opcional "Criar lembrete para a próxima manutenção" ao registrar serviço, pré-preenchendo apenas dados conhecidos, sem inventar datas/intervalos e sem concluir lembretes automaticamente.
- **Tela inicial e detalhes do veículo (L6):** bloco compacto com até **3 lembretes ativos prioritários** do veículo selecionado na `InicioPage` (vencidos → próximos → demais por urgência) com ação "Ver todos"; acesso à lista e cadastro também em `DetalhesVeiculoPage`; concluídos permanecem no histórico próprio de lembretes, sem duplicar manutenções na linha do tempo.
- **Persistência local (schema 7):** nova tabela `lembretes` com migração não destrutiva `6 → 7` (e `1 → 7`), preservando integralmente todos os dados e tabelas existentes.
- **Backup local (formato 4):** exportação incluindo `lembretes` e restauração retrocompatível com formatos `1`, `2`, `3` e `4`, aplicando integralmente a política **D-R1** (validação completa antes de gravar, sem descarte silencioso, isolamento por conta e veículo).

### Fora de escopo (explicitamente preservado)

- **L5 — Estimativa de data por média de km/dia (`PrevisorDeVencimento`):** adiada para versão futura; esta mudança usa apenas datas e quilometragens reais.
- **Notificações push remotas, API .NET ou fila de sincronização:** fora desta mudança (escopo 100% local-first).
- **Relatórios e indicadores:** escopo da branch do Claude (`lib/funcionalidades/relatorios/`), preservado intacto.
- **Despesas financeiras (RF-04):** fora desta mudança.
- **Alteração de versão no `pubspec.yaml`:** conforme `docs/coordenacao.md`, a versão (`1.5.0+7`) só é incrementada na integração.

## Capabilities

### New Capabilities
- `lembretes`: Gestão completa de lembretes e vencimentos por veículo (data, odômetro ou ambos), antecedência configurável, recorrência opcional, atualização automática por odômetro, integração opcional com manutenções, notificações locais no Android e migração não destrutiva para o schema 7.

### Modified Capabilities
- `backup-local`: Evolução para o formato 4 incluindo `lembretes`, leitura retrocompatível dos formatos 1, 2 e 3, e aplicação integral da política D-R1 para integridade e isolamento de lembretes na restauração.
- `tela-principal`: Exibição de bloco resumido com até 3 lembretes ativos prioritários do veículo selecionado (vencidos primeiro, próximos depois e demais por urgência) e ação "Ver todos", sem duplicar manutenções nem misturar lembretes concluídos na linha do tempo.
- `manutencoes`: Adição de ação opcional "Criar lembrete para a próxima manutenção" após registrar serviço (sem criação automática e sem inventar datas/intervalos), atualizando a cláusula de fora de escopo que anteriormente vedava qualquer fluxo para lembretes.

## Impact

- **Código novo (dono: Antigravity):** `src/mobile/lib/funcionalidades/lembretes/` (`dominio/`, `dados/`, `apresentacao/`) e testes correspondentes em `src/mobile/test/funcionalidades/lembretes/`.
- **Arquivos compartilhados (dono único nesta etapa conforme `docs/coordenacao.md`):**
  - `src/mobile/lib/nucleo/armazenamento/banco_local.dart` e `banco_local.g.dart` (schema `6 → 7`).
  - `src/mobile/lib/funcionalidades/veiculos/dados/tabelas/registros.dart` (ou tabela dedicada `lembretes.dart` registrada em `BancoLocal`).
  - `src/mobile/lib/funcionalidades/backup/dados/backup_local.dart` (formato `4` e regras D-R1).
- **Pontos de entrada mínimos em UI existente:** `inicio_page.dart`, `detalhes_veiculo_page.dart`, `manutencao_page.dart` e `main.dart` (inicialização do serviço de notificações locais e listener de atualização de odômetro).
- **Android e dependências (`pubspec.yaml` / Gradle / Manifest — requer coordenação conforme `docs/coordenacao.md`):**
  - Dependências indispensáveis para notificações locais offline no Android: `flutter_local_notifications` e `timezone` (a serem aprovadas junto ao planejamento; versão do app em `pubspec.yaml` permanece inalterada até a integração).
  - `android/app/build.gradle.kts`: habilitar `isCoreLibraryDesugaringEnabled = true` e dependência `desugar_jdk_libs` (requisito do `flutter_local_notifications`).
  - `android/app/src/main/AndroidManifest.xml`: permissões `POST_NOTIFICATIONS` (runtime Android 13+) e `RECEIVE_BOOT_COMPLETED` + receivers de reagendamento após reinicialização; **sem** `SCHEDULE_EXACT_ALARM`.
- **Riscos principais e mitigação:**
  - *Virada de mês em recorrência por meses* (ex.: 31/01 + 1 mês → 28/02 ou 29/02 em ano bissexto): regra determinística de ajuste para o último dia válido do mês de destino, coberta por testes unitários.
  - *Notificações duplicadas ou órfãs após edição/exclusão/restauração*: controle explícito de chaves/estados notificados (`notificadoProximoEm`, `notificadoVencidoEm`) e cancelamento/reagendamento determinístico por ID.
  - *Falha de plugin de notificação em runtime ou permissão negada*: captura isolada no adaptador de notificações para nunca abortar gravação no SQLite nem bloquear a UI.

## Decisão arquitetural aprovada: Alternativa B (notificações locais Android)

Reconhecimento: quando todas as gravações persistentes necessárias à revogação falham e o processo morre antes da recuperação, nenhuma flag em memória, nova tentativa de `commit()`/`apply()`, arquivo auxiliar ou flag estática consegue garantir a revogação na execução seguinte. Em vez de restringir a entrega (Alternativa A, que inviabilizaria lembretes offline após reboot com sessão ativa), foi **aprovada a Alternativa B**.

**Mantido:** implementação nativa Kotlin; autorização persistente; lock compartilhado; revogação antes do cancelamento; verificação dos retornos de persistência; limpeza pendente com recuperação automática; identificadores locais opacos (`escopo_opaco`); notificações estritamente genéricas; funcionamento offline (inclusive após morte do processo e reboot); ausência de `INTERNET` e `SCHEDULE_EXACT_ALARM` no APK pessoal.

**Risco residual aceito (exclusivo):** em caso extremo de falha das gravações necessárias à revogação, seguida de morte do processo antes da recuperação, uma ou mais notificações genéricas obsoletas podem ser publicadas. A existência e o horário de um aviso genérico ainda podem revelar indiretamente a existência de um lembrete.

**Não autorizado por essa aceitação:** exposição de nome, placa, veículo, quilometragem, título do lembrete ou identificadores reais da conta; acesso direto a detalhes de lembretes de sessão anterior; ativação automática de sessão por notificação; ignorar falhas de persistência ou cancelamento; falhas de isolamento em condições normais.

**Autenticação (fora da aceitação):** o toque na notificação abre o aplicativo pelo fluxo normal, respeita o estado atual da sessão e não restaura conta nem navega para registros a partir do alarme. Não se declara garantia de impossibilidade de acesso à conta anterior quando a própria exclusão persistente das credenciais (`ArmazenamentoTokens.limpar()`) também falha; essa limitação pertence ao módulo de autenticação, **não foi alterado nesta mudança** e está registrada separadamente em `revisoes.md`.

A aprovação para integração depende de revisão independente do Codex considerando esta decisão, sem exigir garantias impossíveis sob falha total de armazenamento.
