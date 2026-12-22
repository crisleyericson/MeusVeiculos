# lembretes Specification

## Purpose

Gerenciar lembretes e vencimentos por veículo (data, quilometragem ou ambos), com antecedência configurável, recorrência opcional, atualização automática por odômetro, integração opcional com manutenções e notificações locais offline no Android.

## ADDED Requirements

### Requirement: Cadastro, edição, consulta e exclusão reversível (RF-06, RF-09, RN-01, RN-06)
O aplicativo SHALL permitir cadastrar, editar, consultar e excluir com desfazer lembretes offline, vinculados a exatamente um veículo e isolados por conta (`issuer`/`subject`), exigindo título e ao menos um critério de vencimento (data ou odômetro).

#### Scenario: Cadastro por data e quilometragem offline
- **GIVEN** um veículo ativo no aparelho sem conexão de rede
- **WHEN** a pessoa cria um lembrete com título "Troca de óleo", data-alvo e odômetro-alvo válidos
- **THEN** o lembrete é persistido localmente e aparece imediatamente na lista de lembretes ativos do veículo

#### Scenario: Sem critério de vencimento
- **WHEN** a pessoa tenta salvar um lembrete sem data-alvo e sem odômetro-alvo, ou com título vazio ou odômetro negativo
- **THEN** o salvamento é recusado com mensagem clara e nada é gravado

#### Scenario: Exclusão reversível com desfazer
- **GIVEN** um lembrete ativo salvo
- **WHEN** a pessoa exclui o lembrete e aciona "Desfazer"
- **THEN** o lembrete sai da lista por exclusão lógica (`excluidoEm`) e retorna ao estado anterior ao desfazer, mantendo os demais dados intactos

#### Scenario: Isolamento por veículo e conta
- **WHEN** outra conta ou outro veículo é selecionado
- **THEN** lembretes alheios não são listados nem podem ser editados, concluídos ou excluídos

### Requirement: Avaliação de status e antecedência configurável (L1, RN-05)
O aplicativo SHALL calcular o status do lembrete (`concluido`, `vencido`, `proximo` ou `emDia`) usando antecedência padrão de 7 dias para data e 200 km para odômetro, editável ou desabilitável individualmente, prevalecendo o primeiro critério atingido quando ambos existirem.

#### Scenario: Primeiro critério atingido vence o lembrete
- **GIVEN** um lembrete com data-alvo daqui a 30 dias e odômetro-alvo 25.000 km
- **WHEN** o odômetro atual do veículo atinge 25.000 km
- **THEN** o status do lembrete passa para `vencido` mesmo com a data ainda no futuro

#### Scenario: Critério entra em antecedência configurada
- **GIVEN** um lembrete com data-alvo daqui a 5 dias, antecedência de 7 dias e odômetro-alvo 25.000 km (atual 23.000 km)
- **WHEN** o status é avaliado
- **THEN** o status é `proximo` pelo critério de data

#### Scenario: Antecedência desabilitada individualmente
- **GIVEN** um lembrete por data com antecedência desabilitada e data-alvo amanhã
- **WHEN** o status é avaliado hoje
- **THEN** o status permanece `emDia` até a data-alvo ser atingida, passando então diretamente para `vencido`

#### Scenario: Atualização automática por odômetro
- **GIVEN** um lembrete ativo por odômetro com alvo 30.000 km e antecedência de 200 km
- **WHEN** um novo abastecimento, manutenção ou leitura avulsa eleva o odômetro atual para 29.850 km
- **THEN** o status do lembrete é atualizado imediatamente para `proximo` sem edição manual

### Requirement: Conclusão e recorrência opcional (L2)
O aplicativo SHALL permitir concluir lembretes preservando o registro no histórico de concluídos e, quando recorrente (por dias, meses, quilometragem ou combinação), SHALL solicitar data e quilometragem reais da conclusão para gerar atomicamente o próximo lembrete sem duplicidade e sem sugerir intervalos de fabricante.

#### Scenario: Conclusão de lembrete não recorrente
- **GIVEN** um lembrete ativo sem recorrência
- **WHEN** a pessoa confirma a conclusão
- **THEN** o lembrete passa para `concluido` com data da conclusão registrada, permanece no histórico de concluídos e nenhum novo lembrete é criado

#### Scenario: Conclusão de lembrete recorrente por meses e quilometragem
- **GIVEN** um lembrete recorrente a cada 6 meses e 5.000 km
- **WHEN** a pessoa conclui informando data real 31/01/2027 e odômetro real 28.400 km
- **THEN** o lembrete original é marcado como `concluido` e, na mesma transação, é criado um único próximo lembrete com data-alvo 31/07/2027 e odômetro-alvo 33.400 km

#### Scenario: Virada de mês em recorrência por meses
- **GIVEN** um lembrete recorrente a cada 1 mês
- **WHEN** a pessoa conclui em 31/01/2027 (ano não bissexto)
- **THEN** o próximo vencimento por data é calculado para 28/02/2027 (e 29/02 em ano bissexto) sem transbordar para março

#### Scenario: Proteção contra geração duplicada
- **GIVEN** um lembrete recorrente já concluído que gerou o próximo lembrete
- **WHEN** ocorre tentativa repetida de conclusão do mesmo registro
- **THEN** nenhum lembrete adicional é criado e o vínculo de origem permanece único

#### Scenario: Atomicidade em falha na conclusão recorrente
- **WHEN** ocorre falha durante a criação do próximo lembrete recorrente
- **THEN** a transação é revertida e o lembrete original permanece ativo

### Requirement: Notificações locais no Android (L3)
O aplicativo SHALL agendar notificações locais inexatas via implementação nativa Android com autorização persistente de sessão, texto estritamente genérico, IDs positivos de 31 bits (`1..2147483647`), fuso IANA real e confirmação real de entrega (sem garantia *exactly-once*), bloqueando reagendamento no boot após logout e concluindo logout mesmo sob falhas externas.

#### Scenario: Notificação genérica com confirmação real de entrega e concorrência data × odômetro
- **GIVEN** um lembrete por data e odômetro com antecedência configurada e horário `08:00`
- **WHEN** o alarme inexato por data atrasa além de `08:00` sem entrega confirmada e o odômetro atinge o critério antes do disparo atrasado
- **THEN** o aplicativo não presume entrega pelo relógio, dispara imediatamente notificação estritamente genérica ("Você tem um lembrete. Abra o MeusVeiculos para consultar.") pelo critério de odômetro, persiste a emissão por lembrete e estágio, cancela o alarme atrasado e suprime eventual disparo tardio sem duplicar

#### Scenario: Reavaliação por odômetro dispara notificação imediata com consulta otimizada
- **GIVEN** um lembrete ativo por km com alvo 30.000 km e antecedência 200 km ainda não notificado
- **WHEN** um lançamento de odômetro eleva o veículo para 29.850 km
- **THEN** o aplicativo consulta apenas a leitura mais recente do veículo no escopo da conta (`LIMIT 1`), emite a notificação local genérica e registra o evento como emitido

#### Scenario: Permissão negada não bloqueia o aplicativo
- **GIVEN** que a pessoa negou a permissão `POST_NOTIFICATIONS` no Android
- **WHEN** ela cria, edita, consulta ou conclui lembretes
- **THEN** todas as operações na interface e a persistência local funcionam normalmente sem erro bloqueante

#### Scenario: Autorização persistente, logout, boot, fuso horário e limites de IDs
- **WHEN** um lembrete é editado, concluído, excluído, restaurado via backup, o fuso horário ou relógio muda, o dispositivo é reiniciado ou a pessoa faz logout, expiração ou troca de conta (inclusive sob falha simultânea de cancelamento individual e geral)
- **THEN** a autorização persistente na camada Android é revogada antes do cancelamento externo, o boot receiver não reagenda sessões encerradas, limpeza pendente persiste em disco para recuperação posterior, notificações entregues ainda pertinentes são preservadas, todos os IDs permanecem no intervalo positivo de 31 bits sem colisões e o logout conclui sem manter a sessão ativa

### Requirement: Integração opcional com manutenções (L4)
O lembrete SHALL aceitar categoria de manutenção e vínculo opcional com manutenção do mesmo veículo e da mesma conta, oferecendo a ação "Registrar manutenção" ao concluir lembrete relacionado sem concluir lembretes automaticamente nem inventar datas ou intervalos.

#### Scenario: Atalho para registrar manutenção ao concluir
- **GIVEN** um lembrete vinculado à categoria de manutenção "Óleo e lubrificantes"
- **WHEN** a pessoa conclui o lembrete e escolhe "Registrar manutenção"
- **THEN** a tela de manutenção abre pré-preenchida apenas com veículo, categoria e descrição/odômetro conhecidos, sem preencher custos ou intervalos inventados

#### Scenario: Validação de vínculo no mesmo veículo e conta
- **WHEN** um lembrete tenta referenciar uma manutenção de outro veículo ou de outra conta
- **THEN** a operação é recusada e nada é gravado

#### Scenario: Sem conclusão automática
- **GIVEN** um lembrete ativo de troca de óleo
- **WHEN** a pessoa registra uma nova manutenção da mesma categoria
- **THEN** o lembrete permanece ativo até que a pessoa o conclua explicitamente

### Requirement: Migração não destrutiva para schema 7
A migração do banco local do schema 6 para o schema 7 (e de versões anteriores até 7) SHALL apenas acrescentar as tabelas `lembretes` e `notificacoes_lembretes` com seus índices, preservando integralmente veículos, combustíveis, leituras de odômetro, abastecimentos, postos e manutenções.

#### Scenario: Atualização a partir da 1.4.0 (schema 6)
- **GIVEN** um banco no schema 6 populado com veículos, combustíveis, leituras, abastecimentos, postos e manutenções
- **WHEN** o aplicativo abre o banco na versão de schema 7
- **THEN** todos os registros preexistentes permanecem idênticos e as tabelas `lembretes` e `notificacoes_lembretes` são criadas vazias

### Requirement: Estimativa por média de uso fora de escopo (L5)
Esta versão SHALL avaliar vencimentos exclusivamente por datas civis e quilometragens reais registradas, sem estimar datas futuras por média de km/dia.

#### Scenario: Lembrete somente por quilometragem
- **GIVEN** um lembrete configurado apenas com odômetro-alvo
- **WHEN** é exibido na interface ou avaliado pelo domínio
- **THEN** exibe o alvo em km e a distância restante real em relação ao odômetro atual, sem data estimada

### Requirement: Toque na notificação abre o aplicativo pelo fluxo normal
O toque em uma notificação de lembrete SHALL abrir exclusivamente a `MainActivity` por intent explícita, sem ação, dados, categorias nem extras, de modo que o aplicativo respeite integralmente o estado atual da sessão, nunca restaure conta, rota ou registro a partir das informações do alarme e nunca contorne validações de acesso.

#### Scenario: Toque com sessão diferente da que originou o aviso
- **GIVEN** uma notificação genérica publicada por uma sessão anterior
- **WHEN** a pessoa toca na notificação
- **THEN** o aplicativo abre pelo fluxo normal de inicialização, exibindo o estado de sessão atual (garagem local ou conta vigente), sem navegar para registros da conta anterior e sem ativar nenhuma sessão

### Requirement: Risco residual aceito de notificação genérica obsoleta sob falha total de persistência
O sistema SHALL manter autorização persistente, lock compartilhado, revogação antes do cancelamento, verificação dos retornos de persistência e cancelamento, limpeza pendente com recuperação automática e identificadores locais opacos, aceitando exclusivamente o risco residual de notificações genéricas obsoletas descrito no cenário de falha extrema.

#### Scenario: Risco residual aceito e seus limites
- **WHEN** as gravações necessárias à revogação falham e o processo morre antes da recuperação
- **THEN** uma ou mais notificações genéricas obsoletas podem ser publicadas, e a existência e o horário do aviso podem revelar indiretamente a existência de um lembrete
- **AND** nenhum nome, placa, veículo, quilometragem, título do lembrete ou identificador real da conta é exposto, nenhum detalhe de lembrete de sessão anterior é acessível, nenhuma sessão é ativada pela notificação e nenhuma falha de persistência ou cancelamento é ignorada

#### Scenario: Operação normal mantém isolamento
- **WHEN** ocorre logout, expiração ou troca de conta com persistência e cancelamento funcionando
- **THEN** nenhum alarme da sessão encerrada publica notificação, nenhum reboot reagenda alarmes da sessão encerrada e a limpeza é concluída

#### Scenario: Falha parcial de persistência ou cancelamento
- **WHEN** o `commit()` da revogação ou o cancelamento de um alarme falha, mas o processo continua vivo ou a revogação mínima foi gravada
- **THEN** a entrega e o reagendamento ficam bloqueados (fail-closed), a limpeza permanece pendente, o resultado nunca é reportado como concluído e a recuperação automática conclui a limpeza quando o armazenamento ou o `AlarmManager` voltam a responder

#### Scenario: Funcionamento offline após morte do processo e reboot
- **GIVEN** uma sessão ativa com lembretes por data agendados
- **WHEN** o processo é encerrado e o dispositivo é reiniciado sem conexão de rede
- **THEN** a autorização persistente é preservada e os alarmes são reagendados sem abrir o aplicativo
