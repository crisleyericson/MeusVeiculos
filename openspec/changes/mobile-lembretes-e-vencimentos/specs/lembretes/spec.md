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
O aplicativo SHALL agendar notificações locais inexatas no Android com IDs persistentes únicos por `(conta, lembrete, critério, estágio)` e fuso IANA real, fazendo prevalecer o primeiro critério atingido (deduplicação *best-effort*, sem garantia *exactly-once* do Android), reconciliando individualmente sem `cancelAll` indiscriminado, limpando notificações da conta anterior em logout/troca de conta sem recriação concorrente e degradando com segurança sem manter sessão ativa em falhas.

#### Scenario: Notificação na antecedência e no vencimento sem duplicata entre critérios
- **GIVEN** um lembrete por data e odômetro com antecedência configurada e horário `08:00`
- **WHEN** o lembrete é salvo e, posteriormente, o odômetro atinge a antecedência ou o vencimento antes da data
- **THEN** o primeiro critério atingido prevalece para aquele estágio, cancelando o agendamento futuro equivalente do outro critério e usando IDs persistentes únicos por `(conta, lembrete, critério, estágio)`

#### Scenario: Reavaliação por odômetro dispara notificação imediata com consulta otimizada
- **GIVEN** um lembrete ativo por km com alvo 30.000 km e antecedência 200 km ainda não notificado
- **WHEN** um lançamento de odômetro eleva o veículo para 29.850 km
- **THEN** o aplicativo consulta apenas a leitura mais recente do veículo no escopo da conta (`LIMIT 1`), emite a notificação local de lembrete próximo e registra o evento como notificado

#### Scenario: Permissão negada não bloqueia o aplicativo
- **GIVEN** que a pessoa negou a permissão `POST_NOTIFICATIONS` no Android
- **WHEN** ela cria, edita, consulta ou conclui lembretes
- **THEN** todas as operações na interface e a persistência local funcionam normalmente sem erro bloqueante

#### Scenario: Ciclo de vida, fuso horário, logout e falha de agendamento
- **WHEN** um lembrete é editado, concluído, excluído, restaurado via backup, o fuso horário ou relógio muda, o dispositivo é reiniciado ou a pessoa faz logout ou troca de conta
- **THEN** agendamentos obsoletos são cancelados individualmente, notificações entregues ainda pertinentes são preservadas durante reconciliação, notificações agendadas e entregues da conta anterior são canceladas no logout/troca de conta sem recriação por operações concorrentes em andamento, e falhas do plugin acionam fallback seguro sem reverter dados persistidos nem manter a sessão autenticada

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
