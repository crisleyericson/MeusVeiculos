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
- [ ] 1.3 Especificar e aprovar `GET /v1/conta/perfil`, com Bearer obrigatório, resposta somente com `id`, `email` e `emailConfirmado`, identidade obtida exclusivamente do servidor e contrato OpenAPI validado.
- [ ] 1.4 Registrar issuer, discovery OIDC, cliente público mobile, redirect URIs, revogação e dependências de ambiente; comprovar com checklist de pré-requisitos sem acessar produção.

## 2. Conectividade segura e dependências mobile

- [ ] 2.1 Definir configuração separada de Development e Production para issuer, API HTTPS, redirect URI e cliente; comprovar com testes de rejeição de configuração incompleta ou cruzada.
- [ ] 2.2 Preparar a estratégia de HTTPS local para o Samsung, incluindo encaminhamento permitido por `adb reverse` e certificado confiável; comprovar conexão HTTPS sem bypass de TLS.
- [ ] 2.3 Selecionar dependências Flutter para OIDC/PKCE, armazenamento seguro e HTTP; comprovar compatibilidade em build limpo e registrar versões e justificativas no design.
- [ ] 2.4 Definir callback Android com App Links ou alternativa aprovada por ambiente; comprovar rejeição de callback não associado ou capturável por outro aplicativo.

## 3. Sessão e autenticação externa

- [ ] 3.1 Implementar a fronteira central de sessão com estados anônimo, autenticando, autenticado, offline e expirado; comprovar transições com testes unitários.
- [ ] 3.2 Implementar Authorization Code + PKCE S256 em navegador externo, com estado, nonce e redirect validados; comprovar login concluído e rejeição de callback inválido.
- [ ] 3.3 Encapsular tokens em armazenamento seguro nativo, sem persistência em Drift, preferências comuns ou logs; comprovar por testes e inspeção de armazenamento/logs.
- [ ] 3.4 Implementar refresh rotativo serializado, persistência atômica e repetição única da requisição original; comprovar concorrência, expiração e refresh rejeitado com testes.
- [ ] 3.5 Implementar logout, revogação quando suportada e limpeza segura da sessão sem apagar dados locais; comprovar com teste de saída explícita e sessão expirada.

## 4. Fluxos de conta e experiência mobile

- [ ] 4.1 Integrar a sessão à inicialização Flutter preservando o boot offline e impedindo exigência de rede a cada abertura; comprovar abertura sem API com dados locais disponíveis.
- [ ] 4.2 Implementar as telas e estados de entrada, autenticação externa, recuperação, redefinição, convite e confirmação usando os contratos aprovados; comprovar com testes de widget e integração dos fluxos de sucesso e erro.
- [ ] 4.3 Implementar alteração de senha autenticada usando `senhaAtual` e `novaSenha`; comprovar autorização, validação e tratamento de erros sem enumeração.
- [ ] 4.4 Implementar perfil autenticado sem aceitar identificador de proprietário do cliente; comprovar resposta limitada ao contrato e isolamento por identidade.

## 5. Dados locais e isolamento por identidade

- [ ] 5.1 Modelar escopo de identidade e estado de registros locais sem proprietário sem apagar dados existentes; comprovar migração conservadora com banco legado.
- [ ] 5.2 Implementar confirmação explícita no primeiro login, opção de decidir posteriormente e vinculação transacional e idempotente; comprovar repetição, cancelamento e falha parcial com testes.
- [ ] 5.3 Impedir visualização ou alteração cruzada após logout, troca de conta ou sessão expirada; comprovar testes negativos entre duas identidades.
- [ ] 5.4 Preservar operações pendentes e uso offline após autenticação inicial, sem sincronização remota nesta mudança; comprovar indisponibilidade da API sem perda, envio ou reatribuição silenciosa.

- [ ] 5.5 Comprovar ponta a ponta no dispositivo armazenamento seguro de tokens, proteção após logout, expiração remota, troca e retorno à conta original, preservação e isolamento das pendências e vinculação explícita dos dados legados; não alegar sincronização ou resolução de conflitos nesta tarefa.

## 6. Verificação integrada e UAT

- [ ] 6.1 Executar testes unitários, widget e integração da mudança e registrar comandos e resultados; corrigir falhas antes do UAT.
- [ ] 6.2 Executar UAT no Samsung com Development HTTPS, cobrindo login, callback, refresh, logout, recuperação, convite, perfil, troca de conta e offline; registrar evidências e bloqueios.
- [ ] 6.3 Executar análise e build aplicáveis do Flutter, além da revisão de código e segurança; registrar resultados reproduzíveis.
- [x] 6.4 Executar `openspec validate --change "mobile-autenticacao-segura" --strict` e corrigir qualquer erro de artefato na verificação final.
- [ ] 6.5 Revisar dependências, contratos, riscos, critérios de aceite e ausência de sincronização; produzir checklist final de aprovação da mudança.

## Reconciliação da execução parcial

- 1.3–1.4: contrato de perfil e pré-requisitos de ambiente ainda dependem de comprovação e aprovação específicas.
- 2.1–2.4: configuração e dependências estão parcialmente avaliadas; falta configurar e comprovar HTTPS e App Links por ambiente, inclusive no dispositivo.
- 3.1–3.5: há implementação e testes parciais de sessão, armazenamento, refresh e logout; identidade validada, atomicidade nativa, falhas de gravação, reinício e integração real ainda não estão comprovados.
- 4.1–4.4: inicialização e fluxos de conta permanecem pendentes; nenhuma interface foi implementada nesta execução.
- 5.1: schema 3 e teste de migração v2 existem, mas faltam comprovações adicionais de rollback, reinício e integração da identidade.
- 5.2: vínculo explícito e repetível existe na camada de repositório, mas faltam comprovações de falha parcial e integração ao fluxo de confirmação.
- 5.3: consultas e operações do repositório foram escopadas, mas o aplicativo e os acessos diretos ao banco ainda não estão ligados ao ciclo de vida autenticado; isolamento completo não foi comprovado.
- 5.4: preservação offline e operações pendentes ainda exigem verificação integrada.
- 6.1–6.5: testes Flutter, análise, build Android e validação strict passaram nesta execução. A suíte .NET, que havia falhado por serviço indisponível e depois por 2 falhas em `AccountsTests` (fixture de bootstrap compartilhada — ver `evidencias-https-development.md`, entrada 19/12/2026), foi corrigida: `dotnet build` limpo e `dotnet test --no-build` com 75 aprovados / 0 falhas em 3 execuções consecutivas contra PostgreSQL e Mailpit descartáveis. UAT, revisão integrada e checklist final continuam pendentes (não executados nesta sessão).
