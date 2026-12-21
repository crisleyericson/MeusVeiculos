# Tasks

## 7. Redesign aprovado

- [ ] 7.1 Incorporar Manrope local e refinar boas-vindas, imagem, ajuda e feedback acessível.
- [ ] 7.2 Aplicar estrada, acesso por código e requisitos reais de senha aos formulários e telas de identidade.
- [ ] 7.3 Aplicar o mockup à garagem dinâmica preservando ações, autenticação e isolamento.
- [ ] 7.4 Criar testes golden, responsividade e acessibilidade; revisar código e segurança.
- [ ] 7.5 Validar OpenSpec, analyze, test e assembleDevelopment; instalar somente o pacote Development e capturar evidências reais no Samsung.
- [ ] 7.6 Investigar separadamente TLS no Samsung e recuperação via Mailpit sem instalar certificados ou desabilitar TLS.

## 1. Contratos e pré-requisitos da API

- [x] 1.1 Verificar nos DTOs e validadores os contratos de recuperação, redefinição, aceite de convite, confirmação e alteração de senha; comprovar com testes ou documentação das entradas, respostas e erros.
- [x] 1.2 Verificar autorização, prevenção de enumeração e respostas dos fluxos de conta; comprovar com testes negativos para conta existente, inexistente e não autorizada.
- [x] 1.3 Especificar e aprovar `GET /v1/conta/perfil`, com Bearer obrigatório, resposta somente com `id`, `email` e `emailConfirmado`, identidade obtida exclusivamente do servidor e contrato OpenAPI validado.
- [x] 1.4 Registrar issuer, discovery OIDC, cliente público mobile, redirect URIs, revogação e dependências de ambiente; comprovar com checklist de pré-requisitos sem acessar produção.

## 2. Conectividade segura e dependências mobile

- [x] 2.1 Definir configuração separada de Development e Production para issuer, API HTTPS, redirect URI e cliente; comprovar com testes de rejeição de configuração incompleta ou cruzada.
- [x] 2.2 Preparar a estratégia de HTTPS local para o Samsung, incluindo encaminhamento permitido por `adb reverse` e certificado confiável; comprovar conexão HTTPS sem bypass de TLS.
- [x] 2.3 Selecionar dependências Flutter para OIDC/PKCE, armazenamento seguro e HTTP; comprovar compatibilidade em build limpo e registrar versões e justificativas no design.
- [ ] 2.4 Definir callback Android com App Links ou alternativa aprovada por ambiente; comprovar rejeição de callback não associado ou capturável por outro aplicativo.

## 3. Sessão e autenticação externa

- [x] 3.1 Implementar a fronteira central de sessão com estados anônimo, autenticando, autenticado, offline e expirado; comprovar transições com testes unitários.
- [x] 3.2 Implementar Authorization Code + PKCE S256 em navegador externo, com estado, nonce e redirect validados; comprovar login concluído e rejeição de callback inválido.
- [x] 3.3 Encapsular tokens em armazenamento seguro nativo, sem persistência em Drift, preferências comuns ou logs; comprovar por testes e inspeção de armazenamento/logs.
- [x] 3.4 Implementar refresh rotativo serializado, persistência atômica e repetição única da requisição original; comprovar concorrência, expiração e refresh rejeitado com testes.
- [x] 3.5 Implementar logout, revogação quando suportada e limpeza segura da sessão sem apagar dados locais; comprovar com teste de saída explícita e sessão expirada.

## 4. Fluxos de conta e experiência mobile

- [x] 4.1 Integrar a sessão à inicialização Flutter preservando o boot offline e impedindo exigência de rede a cada abertura; comprovar abertura sem API com dados locais disponíveis.
- [x] 4.2 Implementar as telas e estados de entrada, autenticação externa, recuperação, redefinição, convite e confirmação usando os contratos aprovados; comprovar com testes de widget e integração dos fluxos de sucesso e erro.
- [x] 4.3 Implementar alteração de senha autenticada usando `senhaAtual` e `novaSenha`; comprovar autorização, validação e tratamento de erros sem enumeração.
- [x] 4.4 Implementar perfil autenticado sem aceitar identificador de proprietário do cliente; comprovar resposta limitada ao contrato e isolamento por identidade.

## 5. Dados locais e isolamento por identidade

- [x] 5.1 Modelar escopo de identidade e estado de registros locais sem proprietário sem apagar dados existentes; comprovar migração conservadora com banco legado.
- [x] 5.2 Implementar confirmação explícita no primeiro login, opção de decidir posteriormente e vinculação transacional e idempotente; comprovar repetição, cancelamento e falha parcial com testes.
- [x] 5.3 Impedir visualização ou alteração cruzada após logout, troca de conta ou sessão expirada; comprovar testes negativos entre duas identidades.
- [x] 5.4 Preservar operações pendentes e uso offline após autenticação inicial, sem sincronização remota nesta mudança; comprovar indisponibilidade da API sem perda, envio ou reatribuição silenciosa.

- [x] 5.5 Comprovar ponta a ponta no dispositivo armazenamento seguro de tokens, proteção após logout, expiração remota, troca e retorno à conta original, preservação e isolamento das pendências e vinculação explícita dos dados legados; não alegar sincronização ou resolução de conflitos nesta tarefa.

## 6. Verificação integrada e UAT

- [x] 6.1 Executar testes unitários, widget e integração da mudança e registrar comandos e resultados; corrigir falhas antes do UAT.
- [x] 6.2 Executar UAT no Samsung com Development HTTPS, cobrindo login, callback, refresh, logout, recuperação, convite, perfil, troca de conta e offline; registrar evidências e bloqueios.
- [x] 6.3 Executar análise e build aplicáveis do Flutter, além da revisão de código e segurança; registrar resultados reproduzíveis.
- [x] 6.4 Executar `openspec validate --change "mobile-autenticacao-segura" --strict` e corrigir qualquer erro de artefato na verificação final.
- [ ] 6.5 Revisar dependências, contratos, riscos, critérios de aceite e ausência de sincronização; produzir checklist final de aprovação da mudança.

## Reconciliação da execução parcial

(Registro histórico; o estado atual está nas evidências de Staging abaixo.)

- 1.3–1.4: contrato de perfil e pré-requisitos de ambiente ainda dependem de comprovação e aprovação específicas.
- 2.1–2.4: configuração e dependências estão parcialmente avaliadas; falta configurar e comprovar HTTPS e App Links por ambiente, inclusive no dispositivo.
- 3.1–3.5: há implementação e testes parciais de sessão, armazenamento, refresh e logout; identidade validada, atomicidade nativa, falhas de gravação, reinício e integração real ainda não estão comprovados.
- 4.1–4.4: inicialização e fluxos de conta permanecem pendentes; nenhuma interface foi implementada nesta execução.
- 5.1: schema 3 e teste de migração v2 existem, mas faltam comprovações adicionais de rollback, reinício e integração da identidade.
- 5.2: vínculo explícito e repetível existe na camada de repositório, mas faltam comprovações de falha parcial e integração ao fluxo de confirmação.
- 5.3: consultas e operações do repositório foram escopadas, mas o aplicativo e os acessos diretos ao banco ainda não estão ligados ao ciclo de vida autenticado; isolamento completo não foi comprovado.
- 5.4: preservação offline e operações pendentes ainda exigem verificação integrada.
- 6.1–6.5: testes Flutter, análise, build Android e validação strict passaram nesta execução. A suíte .NET, que havia falhado por serviço indisponível e depois por 2 falhas em `AccountsTests` (fixture de bootstrap compartilhada — ver `evidencias-https-development.md`, entrada 19/12/2026), foi corrigida: `dotnet build` limpo e `dotnet test --no-build` com 75 aprovados / 0 falhas em 3 execuções consecutivas contra PostgreSQL e Mailpit descartáveis. UAT, revisão integrada e checklist final continuam pendentes (não executados nesta sessão).

## Evidências da integração com Staging (21/12/2026)

- Pré-requisitos (1.4): issuer e discovery `https://meusveiculos-api.srv1921690.hstgr.cloud/` consultados (authorization_code, refresh_token, PKCE S256); cliente público `meusveiculos-mobile-dev`; redirect `https://meusveiculos-auth.srv1921690.hstgr.cloud/mobile/callback`; scopes `openid offline_access`; `assetlinks.json` com o pacote `.dev` e a assinatura `51:B1:…:23:80`. O discovery não publica `revocation_endpoint` nem `end_session_endpoint`: a saída revoga a sessão atual por `DELETE /v1/sessoes/{id}`. Produção não foi acessada.
- `flutter analyze` sem apontamentos; `flutter test` com 112 aprovados (inclui `sessao_staging_test.dart`: ID token, estados, restauração offline, troca de conta, expiração, legado e falha parcial de vinculação). `integration_test` não executado.
- Build: `./gradlew :app:assembleDevelopment -Ptarget=lib/main_staging.dart`; applicationId `com.meusveiculos.meus_veiculos.dev`; manifesto mesclado com receptor AppAuth, `autoVerify` e caminho exato.
- Samsung RXCY603D0CB: `adb install -r` somente no `.dev`; domínio `verified` e callback resolvido para `RedirectUriReceiverActivity`; página de login do Staging aberta no navegador externo. O aplicativo original não foi atualizado.
- UAT no Samsung RXCY603D0CB (21/12/2026, pacote `.dev`, conta e veículos sintéticos): retorno do Samsung Internet ao `RedirectUriReceiverActivity` pelo App Link e login OIDC concluídos; perfil carregado; veículos gravados com o issuer do Staging e `subject` igual ao `id` do perfil.
- Sessão preservada após `force-stop`; sem rede e com o access token expirado o app exibiu o aviso offline e permitiu cadastrar; ao religar a rede a sessão foi regravada (renovação) e o perfil carregou.
- Logout: Voltar, reinício e callback forjado (sem login em andamento) mantiveram a tela de entrada; armazenamento seguro sem entradas e veículos preservados. Novo login da mesma conta exibiu os mesmos veículos.
- Armazenamento/logs (3.3): banco só com a tabela de veículos, sem JWT em claro nas preferências e nenhum token no logcat. O `WindowManager` do Android registra a URL de callback com `code=` (uso único, protegido por PKCE).
- Defeito corrigido: campos do cadastro de veículo sobrepostos; `flutter analyze` sem apontamentos, `flutter test` com 112 aprovados, APK Staging reinstalado no `.dev` e tela conferida no aparelho.
- Callback (3.2): com login pendente, callback com `state` divergente chegou ao `RedirectUriReceiverActivity`, o AppAuth o descartou e nada foi gravado no armazenamento seguro.
- Logout: a sessão do aparelho passou a revogada em `GET /v1/sessoes` logo após a saída.
- Refresh recusado (3.4): sessão revogada no servidor; após o access token expirar o app exibiu "Sessão expirada", apagou as credenciais e manteve os veículos. Concorrência, gravação parcial e repetição única do GET cobertas por testes.
- Contas (4.2, 4.3): conta sintética B sem privilégios criada por convite oficial; convite, confirmação de e-mail, recuperação, redefinição (senha antiga recusada) e alteração de senha concluídos pelo aparelho, com códigos do Mailpit privado.
- Isolamento (5.5): B começou com garagem vazia, cadastrou o próprio veículo e o restaurou offline; de volta à conta A, os dois veículos originais apareceram online e offline.
- Legado (5.1, 5.5): registro sintético sem dono inserido no banco do `.dev`; ficou invisível, "Decidir depois" persistiu após reinício e "Vincular" o atribuiu somente à conta A, sem alterar o de B. Recusa sem confirmação, conflito de placa e rollback cobertos por testes em banco descartável.
- Backup: `allowBackup=false`, `fullBackupContent` e `dataExtractionRules` excluem todos os domínios (nuvem e transferência entre aparelhos), confirmado no APK e no pacote instalado. Vale também para o aplicativo original na próxima versão: sem sincronização, a garagem local não é restaurada em outro aparelho.
- Logs: nenhum JWT, campo de token/senha, `code=` ou código de e-mail no logcat do processo do app durante os fluxos. A biblioteca AppAuth registra os valores de `state` ao descartar um callback divergente.
- Risco residual aceito: o `WindowManager` do Android registra a URL do callback; o app não controla esse log. Mitigado por código de uso único, PKCE S256 e App Link verificado.
- `flutter analyze` sem apontamentos; `flutter test` com 118 aprovados; build Staging Development concluído.
- Pendente de definição: configuração e callback de Production (2.1 e 2.4).

## Execução de 21/12/2026 — contrato de perfil, HTTPS Development e Production

Detalhes em `evidencias-https-development.md`.

- 1.3 e 4.4: contrato aprovado pelo usuário (`id`, `email`, `emailConfirmado`), declarado no OpenAPI com Bearer e coberto por testes de API e Flutter.
- 2.1: Development, Staging e Production separados; Production só por `--dart-define` e falha fechada. Não há valores reais de Production nem build release.
- 2.2: conexão HTTPS do app no Samsung comprovada com a CA local e recusada sem ela. A confiança do navegador externo não foi comprovada (CA não instalada).
- 6.1: `flutter test` 126, `dotnet test` 78, `integration_test` 2/2 no Samsung.
- 6.3: `flutter analyze` sem apontamentos, builds Development e Staging, revisão de código e segurança registrada. Release não compilado (sem keystore).

Restam: 2.3 (revisão das dependências e build limpo), 2.4 (App Links de Production), 6.2 (bloqueada: o usuário optou por não instalar a CA; login, callback, refresh, logout, recuperação, convite, perfil, troca de conta e offline não foram executados em Development), 6.5 (checklist final) e 7.1–7.6 (redesign, adiado a pedido do usuário).

## Execução de 21/12/2026 — dependências e separação de ambientes

Substitui o "Restam" da seção anterior para 2.3. Detalhes em `evidencias-https-development.md`.

- 2.3: dependências revisadas e registradas no design; build limpo de Staging e Development concluído.
- 2.4: parcial. Development usa esquema privado aprovado e Staging mantém o App Link; faltam a comprovação em aparelho (Development e rejeição de callback) e o App Link de Production.
- 6.2: preparada (certificado verificado, cliente local registrado), ainda não executada; aguarda confirmação para instalar a CA.
- Verificação: `flutter analyze` sem apontamentos, `flutter test` 128, `dotnet test` 84. `integration_test` não reexecutado.

Restam: 2.4, 6.2, 6.5 e 7.1–7.6.

## Execução de 21/12/2026 — UAT 6.2 em Development

- 6.2: concluída no Samsung com o pacote `.local`; evidências em `evidencias-https-development.md`.
- `integration_test` 2/2 no pacote `.itest`.
- 2.4 segue parcial: callback por esquema privado comprovado em Development; falta o App Link de Production e a decisão sobre captura do esquema (6.5).

Restam: 2.4, 6.5 e 7.1–7.6.

## Execução de 21/12/2026 — exceção de Development, builds e revisão

- Exceção do esquema privado registrada na spec e no design.
- Debug `.debug` e Profile `.profile`; entrypoint incompatível falha na compilação; `main.dart` sempre Production.
- Revisão final de código e segurança da autenticação registrada no design.
- 6.5: checklist em `checklist-aprovacao.md`; a tarefa permanece aberta por haver itens não comprovados.
- 2.4: pendente até a definição do domínio de Production.

Restam: 2.4, 6.5 e 7.1–7.6.
