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

### Requirement: Revisão persistente dos critérios e protocolo de edição sem corrida com publicações
O aplicativo SHALL manter uma revisão persistente monotônica por lembrete e SHALL aplicar o protocolo N1 (fechamento durável da autorização nativa) → D (Drift com compare-and-set) → N2 (autorização da revisão persistida) a toda alteração de critérios ou vigência. Revisão nula, ausente ou diferente da vigente SHALL ser tratada como obsoleta.

#### Scenario: Voltar aos critérios originais não revalida a entrega antiga (A→B→A)
- **GIVEN** um lembrete por odômetro com aviso publicado na revisão 1
- **WHEN** a pessoa edita para outro alvo (revisão 2) e depois restaura o alvo original (revisão 3)
- **THEN** a entrega da revisão 1 não é reconhecida como entrega da revisão 3, a emissão antiga não suprime o novo aviso e `notificado*` só é marcado pela publicação da revisão vigente

#### Scenario: Falha ao fechar a autorização nativa aborta a edição
- **WHEN** a camada nativa não consegue persistir o fechamento da autorização (N1)
- **THEN** a edição é recusada com falha de protocolo e nenhuma coluna do Drift é alterada

#### Scenario: Coordenador sem sessão ativável não executa a mutação
- **WHEN** a resolução do escopo, a ativação da sessão nativa ou a validade da sessão falha (ou a sessão é invalidada durante N1) ao concluir, excluir, desfazer a exclusão ou editar critérios
- **THEN** a operação é abortada com falha recuperável explícita, nenhum dado, critério, revisão ou marcação é alterado, nada é publicado nem reconciliado como confirmado, a pessoa recebe aviso e não existe caminho alternativo que grave direto no Drift

#### Scenario: Compare-and-set em toda alteração de vigência
- **WHEN** a revisão esperada diverge da persistida (leitura ou UPDATE) em edição de critérios, conclusão, exclusão ou desfazer exclusão
- **THEN** nada é sobrescrito nem confirmado, nenhum sucessor recorrente é criado, a alteração concorrente é preservada e a autorização nativa volta à revisão real do Drift (ou fica fechada se isso falhar, sem publicar revisão obsoleta)

#### Scenario: Revisão alterada entre a leitura e a gravação de `notificado*`
- **WHEN** a revisão, a exclusão, a conclusão ou o escopo do lembrete mudam depois que a publicação foi lida e antes da gravação de `notificado*`
- **THEN** a gravação condicional não altera nenhuma linha e a sincronização é considerada incompleta

#### Scenario: Interrupção entre N1, D e N2
- **WHEN** o processo é encerrado após N1 (com ou sem D concluído)
- **THEN** a reconciliação autoriza a revisão persistida no Drift (ou revoga se o lembrete ficou inativo), sem nunca autorizar revisão à frente do Drift

#### Scenario: Alarme disparado durante a transição
- **WHEN** um alarme chega com a autorização do lembrete fechada em transição, inclusive se o processo morrer ou o aparelho reiniciar em seguida
- **THEN** o registro permanece marcado como retido de forma durável, nada é cancelado, consumido nem publicado, e ao autorizar a revisão vigente o alarme é rearmado (novo alarme); de revisão superada, é descartado sem publicar notificação obsoleta

### Requirement: Publicação confirmada de forma durável, retentativas e recuperação
Uma notificação SHALL ser considerada publicada somente após o commit durável da entrega, no caminho imediato e no receiver; falha desse commit SHALL ser tratada como falha, preservando a intenção para recuperação, sem prometer exactly-once.

#### Scenario: Falha de commit da confirmação
- **WHEN** a notificação é aceita pelo Android mas o commit da confirmação falha (caminho imediato ou receiver)
- **THEN** o resultado nunca é "publicada", `notificado*` não é marcado, a geração reconciliada não é confirmada e a intenção durável é preservada

#### Scenario: Retentativas e esgotamento
- **WHEN** a confirmação falha no receiver
- **THEN** uma nova tentativa é agendada em 5 minutos, no máximo 3 vezes, e ao esgotar a referência recuperável é preservada sem marcar entrega nem confirmar reconciliação, sendo retomada na próxima autorização, sincronização ou boot

#### Scenario: Recuperação de intenção
- **WHEN** existe intenção sem confirmação após reinício
- **THEN** a recuperação revalida sessão, autorização, revisão e estado do lembrete: promove se a notificação ainda estiver ativa, tenta republicar se estiver ausente (melhor esforço, sujeito a permissão, sessão e armazenamento; sem garantia absoluta de entrega nem exactly-once; uma notificação dispensada antes da confirmação durável pode ser republicada) e descarta, cancelando a notificação, se a revisão foi invalidada ou o lembrete deixou de ser pertinente

### Requirement: Cancelamento geral sem perda de referências
`cancelarTodas` SHALL informar sucesso apenas quando todos os cancelamentos foram concluídos; falhas individuais SHALL manter o registro nativo e registrar o id como pendente de limpeza, e a falha em persistir essa pendência SHALL resultar em falha da operação. O Dart SHALL apagar as linhas de `notificacoes_lembretes` somente após confirmação total.

#### Scenario: Cancelamento parcial
- **WHEN** o cancelamento de um alarme falha durante o logout ou o cancelamento geral
- **THEN** o resultado é falha pendente, as linhas do Drift e o registro nativo são preservados e a operação é repetida de forma idempotente na recuperação

### Requirement: Backup formato 4 sem revisão e reparo restrito de bases intermediárias
O formato 4 SHALL NOT conter a revisão dos critérios. Lembretes restaurados novos SHALL nascer com revisão 1; lembrete local já existente SHALL manter sua revisão (incremento apenas se a vigência mudar em `substituir`). O reparo da coluna `revisao_criterios` em bases v7 intermediárias SHALL ocorrer somente em builds de desenvolvimento, de forma idempotente e transacional, e qualquer outra divergência de schema SHALL falhar fechada.

#### Scenario: Restauração sobre lembrete local existente
- **GIVEN** um lembrete local editado após a exportação do backup
- **WHEN** o backup é restaurado sem substituir
- **THEN** o lembrete local e sua revisão são preservados

#### Scenario: Schema inesperado em produção
- **WHEN** o app de produção abre um banco com `user_version = 7` sem `revisao_criterios`
- **THEN** a abertura falha de forma explícita e nenhuma coluna é adicionada silenciosamente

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

### Requirement: Restauração de backup protegida por bloqueio nativo persistente
O sistema SHALL persistir, por escopo de conta e ANTES de alterar o Drift, um registro de restauração na camada nativa que retém publicações, promoção e republicação de intenções, rearme e reagendamento autônomos enquanto a restauração não estiver preparada, e SHALL resolvê-lo a partir do contador `geracao_restauracao` do Drift (fonte de verdade) de forma recuperável após logout, morte do processo e reinicialização, sem TTL e sem alterar o schema 7 nem o backup formato 4.

#### Scenario: Alarme antigo após o commit da restauração
- **GIVEN** uma restauração cujo commit no Drift já ocorreu e cujas autorizações nativas anteriores ainda não foram revogadas
- **WHEN** um alarme antigo dispara
- **THEN** nenhuma notificação é publicada, o alarme é retido de forma durável (sem cancelar nem consumir) e o registro permanece

#### Scenario: Falha ao persistir o bloqueio
- **WHEN** o bloqueio nativo não pode ser persistido
- **THEN** a restauração aborta antes de qualquer alteração no Drift e a falha é distinguível de sucesso

#### Scenario: Restauração não confirmada ou cancelada
- **WHEN** a transação Drift falha ou o processo morre antes do commit (Drift igual à geração lida antes do bloqueio)
- **THEN** o bloqueio é removido e os alarmes legítimos retidos são rearmados uma única vez e publicados normalmente, sem supressão

#### Scenario: Preparação não é entrega
- **GIVEN** lembretes por data e por odômetro já vencidos no momento da restauração
- **WHEN** a restauração é preparada e liberada
- **THEN** nenhuma entrega é registrada e `geracao_reconciliada` não avança até a publicação confirmada; o lembrete por odômetro é publicado uma única vez depois da liberação e só então a geração reconciliada avança

#### Scenario: Logout e novo login durante a restauração
- **WHEN** ocorre logout antes ou depois do commit do Drift e há novo login no mesmo escopo
- **THEN** a referência durável permanece, nenhuma autorização antiga é habilitada, callbacks de sessão anterior, tokens ausentes/inválidos e operações de outro escopo nunca são tratados como sucesso, outro escopo não herda o bloqueio e a restauração confirmada é concluída na recuperação

#### Scenario: Contador inesperado, falha de reconstrução ou de liberação
- **WHEN** o contador do Drift não é `g` nem `g + 1`, a reconstrução falha ou a liberação não persiste
- **THEN** o estado permanece bloqueado (fail-closed) e recuperável, nada é publicado e nenhum dado antigo é reativado; se a fase já é `PUBLICANDO`, a publicação continua liberada, o registro é preservado, nova restauração é recusada e o diagnóstico `contadorInesperado` é registrado (risco residual, inalcançável por operações normais)

#### Scenario: Registro nativo malformado
- **GIVEN** o registro de restauração do escopo é nulo, texto, lista, objeto vazio ou tem token vazio/ausente/não texto, geração inválida ou fase desconhecida (ou o JSON é ilegível)
- **WHEN** chega um alarme ou ocorre qualquer operação do protocolo
- **THEN** nada é publicado, as operações respondem `estadoIncerto` (token vazio/inválido, `tokenInvalido`), o registro é preservado sem alteração e o diagnóstico (`entradaMalformada`/`registroIlegivel`) é exposto; entrada inválida de outro escopo não bloqueia este escopo; limpar os dados do aplicativo não é a recuperação

#### Scenario: Aviso por data com vigência preservada que vence durante o bloqueio
- **GIVEN** um lembrete por data cuja vigência a restauração não alterou e cujo alarme dispara com o bloqueio ativo
- **WHEN** a restauração é preparada e liberada
- **THEN** o alarme (mesma identidade) é mantido, rearmado uma única vez e publicado, sem duplicar

#### Scenario: Data já vencida antes da restauração não gera notificação retroativa
- **GIVEN** um lembrete por data importado ou com vigência substituída cuja data já havia vencido antes da restauração
- **WHEN** a restauração é concluída
- **THEN** nenhuma notificação retroativa é gerada automaticamente (o lembrete segue visível como vencido no aplicativo)
