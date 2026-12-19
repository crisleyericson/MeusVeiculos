# Modelagem de ameaças e revisão de segurança

## Escopo e método

Revisão estática da fundação de API, identidade, sessões, convites, auditoria, persistência e isolamento de veículos, considerando os artefatos desta mudança. Evidências são caminhos relativos à raiz do repositório e apontam para a implementação observada, não para uma garantia de comportamento em produção. A gravidade abaixo é uma priorização qualitativa condicionada ao cenário descrito. Não houve exploração ativa, inspeção de bancos existentes, execução de testes, análise de dependências vulneráveis, avaliação de infraestrutura implantada ou validação de conformidade legal. O código pode mudar após esta revisão.

## Ativos, atores e fronteiras

- Ativos: credenciais e tokens, contas e papéis, sessões e autorizações, e-mails, placas e demais dados de veículos, trilha de auditoria, banco e chaves criptográficas.
- Atores: usuário legítimo, administrador, usuário autenticado malicioso, atacante remoto anônimo, operador de desenvolvimento e agente com acesso ao banco, correio ou sistema de arquivos.
- Fronteiras: navegador/cliente público → HTTPS/API; API → PostgreSQL; API → SMTP/Mailpit; processo → certificados e key ring; usuário autenticado → recursos de outro proprietário. Comprometimento de banco, host, dispositivo ou caixa postal exige controles próprios e não é neutralizado somente pela autorização da API.
- Fluxos principais: bootstrap local → administrador → convite por e-mail → aceite e confirmação; navegador → autorização e PKCE → código → tokens → sessão; recuperação por e-mail → redefinição → revogação de sessões; Bearer → validação de sessão → veículos próprios.
- Pressupostos: ambiente de desenvolvimento e testes isolado e inacessível a terceiros; banco, correio e chaves protegidos; cliente nativo valida state e nonce e protege tokens. Esses pressupostos não foram verificados nesta revisão.

## Ameaças e controles observados

| Ameaça | Controle observado | Limite ou validação necessária |
| --- | --- | --- |
| Falsificação de identidade e interceptação do código | Authorization Code, PKCE S256, state e nonce exigidos, redirect registrado e cookie vinculado à URL do fluxo (`Program.cs`, `Authorization/AuthorizationHandler.cs`, `Pages/Account/Login.cshtml.cs`) | A validação de state/nonce pelo cliente e proteção contra comprometimento do navegador não foram examinadas. |
| Roubo e reuso de refresh | Expiração configurada, validação de sessão e autorização, transação e bloqueios; reuso de token resgatado revoga a sessão (`Program.cs`, `Security.cs`, `Authorization/AuthorizationHandler.cs`, `SessionStore.cs`) | Concorrência, persistência e comportamento em falhas devem ser testados contra PostgreSQL real; não se infere invulnerabilidade a roubo de dispositivo. |
| Acesso entre proprietários | Filtro por proprietário antes de materializar veículos e sessões; proprietário obtido da identidade validada; respostas 404 para objetos alheios (`Garage.cs`, `Routes.cs`, `Security.cs`) | Controle na aplicação, não RLS; novos acessos ao banco precisam repetir o filtro. `testes/GarageTests.cs` cobre vários casos negativos, mas seus resultados não foram executados aqui. |
| Alteração indevida e corrida | Versão de veículo, índices por proprietário e transações (`Garage.cs`, `MeusVeiculosDbContext.cs`); aceite de convite com atualização condicional (`Accounts.cs`) | Testar corridas reais e falhas de armazenamento, incluindo efeitos colaterais externos. |
| Força bruta, enumeração e indisponibilidade | Limites por IP e identidade; recuperação enfileirada com resposta independente de existência; erro genérico de login (`Security.cs`, `Routes.cs`, `Pages/Account/Login.cshtml.cs`) | Ver achados F-02 e F-04; sem evidência de limitação distribuída ou proteção de infraestrutura. |
| Exposição de segredos em trânsito e repouso | HTTPS obrigatório na aplicação; certificados distintos de assinatura e criptografia; key ring protegido por certificado fora de testes (`Program.cs`) | Proteção do banco, arquivos, backups, rede e certificados depende do ambiente; não verificada. Ambiente publicado permanece bloqueado. |
| Repúdio e vazamento por logs | Auditoria registra tipo, resultado, instante, correlação e hash do identificador; retenção configurada para 90 dias (`Security.cs`) | F-03 descreve limitações de disponibilidade e detecção; hash de ID é pseudonimização, não anonimização. |
| Abuso de privilégios | Cadastro via convite, emissão/cancelamento verificados contra papel administrativo; operações sensíveis selecionadas exigem sessão recente (`Accounts.cs`, `Routes.cs`) | Comprometimento do administrador permite emitir convites. Confirmar política de reautenticação para administração e demais operações sensíveis. |

## Achados e recomendações

### F-01 — E-mail enviado antes do commit de convite e aceite — corrigido na implementação, verificação em andamento

**Evidência:** `src/api/MeusVeiculos.Api/Accounts.cs`, métodos `Invite` e `Accept`: envio SMTP ocorre dentro da transação antes de `CommitAsync`. Uma entrega bem-sucedida seguida de falha/rollback pode deixar destinatário com convite ou confirmação sem estado correspondente; o SMTP lento também prolonga transação e bloqueios. O inverso, falha antes do commit, impede a conclusão. Não se demonstrou comprometimento de conta.

**Recomendação:** definir entrega pós-commit confiável, por exemplo outbox transacional com tratamento de repetição e validade; testar falha após envio, falha de commit e SMTP indisponível. Não registrar tokens ou e-mails desnecessários no mecanismo.

### F-02 — Limitação depende de IP direto e memória da instância — médio, condicionado à exposição

**Evidência:** `src/api/MeusVeiculos.Api/Security.cs`, `Limit`, usa `RemoteIpAddress` e limitadores locais; `Program.cs` aplica limitação antes e depois da autenticação. Clientes atrás de proxy podem compartilhar o mesmo IP visto pela aplicação, afetando disponibilidade; múltiplas instâncias não compartilham orçamento. A configuração de proxy confiável e controle no perímetro não foi evidenciada nesta revisão.

**Recomendação:** antes de qualquer exposição, estabelecer topologia, redes/proxies confiáveis e limites no perímetro; avaliar limitação compartilhada se houver múltiplas instâncias. Testar abuso distribuído e impacto de NAT sem aceitar cabeçalhos de origem fornecidos por clientes não confiáveis.

### F-03 — Auditoria síncrona cria dependência de disponibilidade e visibilidade limitada — médio

**Evidência:** `Security.cs`, `Audit.Write` grava diretamente no banco; `Program.cs` grava após respostas 401/403/404 e limitação grava na rejeição. Se persistência falhar, uma operação de auditoria pode falhar e afetar a resposta; eventos negativos também podem aumentar carga de banco sob abuso. O filtro de log em `Program.cs` restringe categorias Microsoft/OpenIddict a Critical, reduzindo visibilidade operacional dessas categorias.

**Recomendação:** testar indisponibilidade e saturação do banco, definir política explícita para falha de auditoria, monitorar perdas e volume, e configurar telemetria segura sem registrar tokens, senhas ou dados pessoais. Preservar a integridade e a retenção da trilha.

### F-04 — Diferença de caminho de login permite hipótese de enumeração temporal — baixo, não comprovado dinamicamente

**Evidência:** `Pages/Account/Login.cshtml.cs`, `OnPostAsync`, busca por e-mail e só verifica a senha se a conta existir. A mensagem é genérica, mas os caminhos executam trabalho diferente; a explorabilidade depende de temporização, ruído e limites efetivos.

**Recomendação:** avaliar com testes controlados de distribuição temporal para contas existentes e inexistentes e, se pertinente, equalizar o trabalho sem enfraquecer lockout ou limites. Não tratar a hipótese como exploração comprovada.

### F-05 — Material legado de refresh permanece no banco — dívida técnica preservada

**Evidência:** `src/api/MeusVeiculos.Infraestrutura/Persistencia/Migrations/20261218001108_SessoesOpenIddictConvitesAuditoria.cs` renomeia a tabela histórica para `RefreshTokensLegado`; a busca no código atual encontrou referências de execução no teste `src/api/testes/HttpRefreshIntegrationTests.cs` e referências históricas em migrations, não uso no fluxo atual de emissão/validação. A existência, quantidade e conteúdo de dados reais não foram inspecionados. Dados históricos podem ter implicações de retenção e acesso.

**Recomendação:** não excluir tabela, dados ou migrations. Inventariar em ambiente autorizado com consulta agregada e sem revelar valores, verificar se algum consumidor externo depende dela, definir retenção e estratégia de preservação/backup e obter aprovação antes de qualquer alteração destrutiva. Tratar uma eventual migração e rollback separadamente.

## Resultado adicional da revisão

A varredura NuGet nesta sessão não relatou vulnerabilidades conhecidas nas fontes disponíveis, incluindo dependências transitivas. A suíte final passou com 57 testes em serviços locais isolados; isso não elimina os cenários de falha acima. Revisões independentes estáticas da API e da outbox não identificaram vulnerabilidades exploráveis de severidade média/alta no escopo revisado; não constituem teste de invasão. A restrição indevida de composição por caracteres distintos foi removida da política de senha, com teste de regressão. O teste de refresh legado foi corrigido para usar cliente registrado e verificar `invalid_grant`.

A outbox autorizada substitui o envio de convite e confirmação antes do commit e a fila de recuperação volátil por registros PostgreSQL protegidos. O worker usa bloqueio por linha, retentativas e expiração; sua entrega SMTP é pelo menos uma vez, pois uma queda entre aceitação SMTP e commit pode duplicar mensagem. Retenção e disponibilidade do key ring são indispensáveis; falhas de decifragem são retentadas até o limite configurado. A verificação final dos testes e do ambiente de produção deve ser registrada separadamente.

## Reconciliação de segurança P1/P2

A retenção da outbox foi implementada com expurgo limitado e bloqueio concorrente, preservando registros sem evidência de elegibilidade; testes PostgreSQL ainda não executados nesta retomada. Data Protection foi testado entre provedores independentes e diante da chave ausente, sem comprovar reinício integral ou proteção dos arquivos em produção. A suíte integrada atual não passou por falta da infraestrutura de banco descartável. Não interpretar resultados históricos como aprovação da versão modificada.

Production permanece bloqueada. A composição foi validada apenas estaticamente: proxy confiável e rejeição de cabeçalhos forjados, cadeia HTTPS, privilégios de banco, isolamento efetivo, certificados, secrets e proteção persistente das chaves não foram comprovados em execução. Não foi identificada configuração de Forwarded Headers confiáveis nem provisionamento completo dos papéis no Compose. A tarefa 5.4 continua pendente; nenhuma infraestrutura publicada foi acessada.

## Continuação de validação da outbox

Em PostgreSQL e Mailpit descartáveis foram exercitados expurgo concorrente e retenção, concorrência sincronizada de refresh, rollback de emissão e aceite de convite diante de falha seletiva de auditoria ou falha diferida no commit, falha no alerta de reuso e falhas no enfileiramento de recuperação. Dois processos reais sucessivos demonstraram recuperação com key ring persistente e falha terminal controlada com chave diferente; a mensagem inicial foi criada no processo de teste. Os testes não validam proteção de chaves ou infraestrutura em produção, e a entrega SMTP permanece pelo menos uma vez.

## Privacidade e operação

- Placas, e-mails, identificadores de sessão/dispositivo e eventos podem ser dados pessoais ou vinculáveis. O modelo de veículos e convites armazena esses dados (`MeusVeiculosDbContext.cs`, `Registros.cs`). Definir minimização, base e prazo de retenção, acesso administrativo, exclusão e resposta a incidentes; retenção de eventos de 90 dias não estabelece política para os demais dados.
- Mailpit e certificados/chaves de desenvolvimento são apropriados somente em rede e máquina controladas; o código impede perfis não Development/Testing (`Program.cs`), mas isso não impede configuração incorreta ou exposição do próprio ambiente de desenvolvimento. Nunca interpretar esse bloqueio como aprovação para produção.
- Backups de banco e chaves exigem acesso mínimo, criptografia, teste de restauração e plano de rotação. A revisão não comprovou esses controles nem altera dados.
- A segurança do armazenamento de tokens no cliente e a proteção das pendências offline dependem de implementação futura e do dispositivo, fora do escopo inspecionado.

## Evidências e verificações pendentes

Foram examinados especialmente `Program.cs`, `Security.cs`, `Accounts.cs`, `Routes.cs`, `Garage.cs`, `Authorization/AuthorizationHandler.cs`, `Pages/Account/Login.cshtml.cs`, `SessionStore.cs`, `MeusVeiculosDbContext.cs`, migrations e exemplos de testes `GarageTests.cs` e `ControlsTests.cs`. A revisão é estática e não comprova execução ou aprovação dos testes. Recomenda-se validar ponta a ponta PKCE e redirects, reuso/concorrência de refresh, negação entre usuários em todos os endpoints, falhas de SMTP e banco, limite sob proxy, retenção, logs, segredos, configuração de TLS e varredura de dependências. Avaliar também ameaças do cliente e implantação quando existirem. Nenhuma alteração de código, migration, tabela ou dado é proposta como já realizada por este documento.
