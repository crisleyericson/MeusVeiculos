# Design

## Context

Ver `proposal.md` para a motivação e as specs delta para o contrato comportamental. O diagnóstico observou que `src/mobile/lib/main.dart` compõe diretamente `BancoLocal` e `GaragemPage`, sem autenticação, rede ou sincronização; `pubspec.yaml` contém Flutter, Drift, Drift Flutter e `path_provider`, mas não contém cliente OIDC, armazenamento seguro ou HTTP. O `AndroidManifest.xml` registra apenas a Activity launcher, sem callback OIDC. O banco Drift está em diretório privado de aplicação e já possui migração de schema v1 para v2.

Restrições: API .NET 10/OIDC existente com Authorization Code + PKCE S256; produção bloqueada; Samsung SM-S938B disponível para UAT; não desabilitar TLS; sincronização permanece independente; alterações locais preexistentes devem ser preservadas.

## Goals / Non-Goals

**Goals:**

- Separar composição, estado de autenticação, cliente OIDC/HTTP e armazenamento seguro, mantendo uma fronteira simples para a futura sincronização.
- Dependências atualmente resolvidas: `flutter_appauth` 13.3.0 para OIDC em navegador externo, `flutter_secure_storage` 9.2.4 para armazenamento nativo e `http` 1.7.0 para transporte. O APK debug compilou após limpeza com as verificações AAR ativas; isso não comprova os fluxos OIDC, a segurança do callback ou a compatibilidade em todas as plataformas. A seleção e suas justificativas permanecem pendentes de revisão.
- Definir fluxo de navegador externo, callback Android, renovação/rotação e revogação com falhas seguras.
- Permitir boot offline local sem exigir login online a cada abertura.
- Definir isolamento e migração conservadora dos dados existentes antes de qualquer sincronização.
- Oferecer configuração verificável e independente para Development e Production.

**Non-Goals:**

- Implementar ou alterar endpoints da API, criar usuários, registrar cliente, bootstrap administrativo ou acessar VPS.
- Implementar sincronização, upload/download, conflitos, MFA, biometria ou backup.
- Liberar produção ou realizar testes reais no Samsung nesta etapa de planejamento.

## Decisions

### Redesign aprovado

Preservar a composição de boas-vindas, melhorar luminosidade e espaçamento, usar Manrope local e aplicar superfícies escuras e azul aos fluxos. Ajuda terá título e ícones; feedback diferenciará cancelamento, serviço e conectividade quando identificáveis. Formulários usarão a estrada fornecida, acesso ao código e requisitos da política real de senha. A garagem seguirá o mockup com conteúdo dinâmico e ações existentes, sem inserir o mockup como imagem nem contornar autenticação ou isolamento. Criar testes golden, responsividade e acessibilidade e revisar imagens reais no Samsung. Certificado e recuperação via Mailpit serão investigados sem instalar certificados ou alterar TLS, Production, domínio ou callback.

### Decisões aprovadas para esta execução

- Dados sem proprietário permanecem legados até confirmação explícita, que pode ser adiada; nenhum vínculo automático ou exclusão é permitido. A vinculação deve ser transacional e idempotente.
- Evoluir o schema Drift preservando IDs e relacionamentos. Identificar contas pelo par issuer e subject (`sub`), nunca por email, e isolar leituras, escritas, exclusões, contagens, principal e eventuais importações/exportações. Avaliar unicidade por conta e testar migração apenas em bancos descartáveis.
- Preservar acesso offline após autenticação válida, distinguir rede indisponível de revogação e bloquear dados da conta após logout ou troca. Não sincronizar nem migrar o dispositivo Samsung nesta execução.
- Persistir o conjunto de credenciais consistentemente e tratar corrupção; serializar refresh e sua concorrência com logout; reconhecer `invalid_grant`, revogar somente a sessão atual e limpar credenciais localmente mesmo offline. Não repetir escritas sem proteção contra duplicação.
- Usar exclusivamente HTTPS e Android App Links; o domínio e a verificação física permanecem pendentes, sem impedir as tarefas independentes.

### 1. Fluxo OAuth/OIDC por navegador externo

Usar um fluxo baseado em navegador externo com Authorization Code + PKCE S256, estado/nonce e redirect URI registrada. A implementação deverá preferir uma biblioteca OIDC madura compatível com Flutter e Android, avaliada contra `flutter_appauth`; não será construído um navegador embutido nem uma troca manual de credenciais.

**Alternativas consideradas:** WebView embutida (rejeitada por menor isolamento e pior alinhamento com OAuth para apps nativos); login direto com senha no Flutter (rejeitado porque desloca credenciais e políticas para o app); custom scheme sem associação de domínio (mantido apenas como fallback documentado se App Links não for viável e aprovado, nunca como decisão silenciosa).

### 2. Gerenciador de sessão centralizado

Criar uma fronteira de sessão que seja a única responsável por tokens, expiração, refresh rotativo, logout e estados `anônimo`, `autenticando`, `autenticado`, `offline` e `expirado`. O interceptor HTTP deverá aguardar uma única renovação concorrente e repetir no máximo a requisição original uma vez; falha remove a sessão, sem loop.

**Alternativas consideradas:** tokens espalhados pelas telas (rejeitado por vazamento e concorrência); refresh em cada chamada (rejeitado por complexidade e race conditions); exigir rede no boot (rejeitado por violar local-first).

### 3. Segredos no armazenamento nativo

Persistir tokens e metadados mínimos de sessão somente via armazenamento seguro nativo, encapsulado por uma interface testável. Nunca persistir access token em Drift, preferências comuns ou logs. A sessão local não será tratada como prova de validade online: offline permite uso local conforme a política, mas ações de rede exigem token válido.

**Alternativas consideradas:** SQLite/Drift para tokens (rejeitado); arquivo JSON privado (rejeitado); guardar apenas em memória (rejeitado porque quebra a retomada offline e exige login a cada abertura).

### 4. Callback e ambientes

#### HTTPS local Development (execução de 19/12/2026)

O build Android Development pode usar `lib/main_development.dart` como ponto de entrada explícito. Sua Activity e certificado público estão somente em `src/development`; o cliente Dart usa `SecurityContext` próprio, sem raízes gerais, restringe requisições a `https://localhost:7443` e não segue redirecionamentos. O ponto de entrada padrão e Release não recebem essa configuração. A confiança do cliente não altera a confiança do navegador externo; App Links e autenticação por navegador continuam pendentes. O certificado público é específico deste ambiente, expira e precisa ser substituído quando o servidor for renovado; nunca incluir PFX ou chave privada. Compilar esta variante com `./gradlew :app:assembleDevelopment -Ptarget=lib/main_development.dart`.

Definir dois conjuntos explícitos de configuração. Development deverá usar HTTPS válido no dispositivo; `adb reverse` pode viabilizar o encaminhamento local, mas não altera issuer, hostname, validação TLS ou redirect URI. Production terá domínio HTTPS e associação Android App Links publicada. O callback será validado pelo provedor/biblioteca, pelo estado/nonce/PKCE e pela correspondência de ambiente.

**Alternativas consideradas:** confiar em certificado inválido no cliente (rejeitado); `badCertificateCallback` global (rejeitado); um único endpoint para todos os ambientes (rejeitado por risco de cruzamento).

### 5. Isolamento local progressivo

Antes de sincronização, introduzir um escopo de identidade no modelo local e uma migração conservadora. Dados legados não receberão proprietário inventado: o estado de migração deverá ser explícito, e a troca de conta não poderá mostrar ou reatribuir dados silenciosamente. No primeiro login, o aplicativo detectará registros sem proprietário, solicitará confirmação explícita para vinculá-los, permitirá decidir posteriormente e não atribuirá dados automaticamente. A vinculação será transacional e idempotente; registros e operações pendentes permanecerão preservados.

**Alternativas consideradas:** apagar ou resetar a garagem no primeiro login (rejeitado); atribuir automaticamente ao primeiro usuário (rejeitado por risco de propriedade incorreta); implementar sincronização junto (rejeitado por escopo e risco).

### 6. Experiência de identidade

Adicionar uma camada de navegação/estado que preserve componentes visuais existentes e introduza telas/estados para entrada, login externo, recuperação e convite (delegados ao provedor quando aplicável), perfil, saída e erros de sessão. Textos e ações deverão ser pt-BR e não expor detalhes de tokens ou falhas internas.

## Risks / Trade-offs

- [Falha de configuração OIDC] → validar descoberta/issuer, cliente, redirect URI e ambiente em testes automatizados e UAT antes de habilitar o fluxo.
- [Certificado local não confiável no Samsung] → preparar certificado/cadeia confiável para Development e documentar a instalação/configuração suportada; nunca ignorar TLS.
- [App Links indisponível durante Development] → separar explicitamente o mecanismo de callback de Development e Production, com teste de colisão/captura.
- [Corrida de refresh] → serializar refresh por sessão e limitar repetição de requisição.
- [Dados legados sem proprietário] → manter estado de migração explícito e não destruir/reatribuir dados; decidir a UX antes da implementação.
- [Dependência escolhida sem compatibilidade] → validar versões, Android, desktop alvo e APIs reais no `pubspec` e em build limpo antes de incorporar.
- [Acoplamento prematuro à sincronização] → manter contrato de sessão independente e cobrir apenas preservação local nesta mudança.

## Migration Plan

1. Confirmar pré-requisitos da API: issuer de Development, discovery OIDC, revocation endpoint, cliente público mobile, redirect URIs e política de recuperação/convite.
2. Confirmar estratégia de callback e certificados para Development no Samsung; publicar/validar associação App Links apenas no ambiente correspondente.
3. Implementar primeiro a fronteira de sessão e testes sem alterar o significado dos registros locais; depois integrar composição/UI.
4. Executar testes de migração com banco legado, troca de conta, logout, refresh, falhas TLS/callback e modo offline.
5. Fazer UAT no Samsung com ambiente Development; Production permanece bloqueada até aprovação e pré-requisitos próprios.
6. Rollback: retirar a entrada de autenticação da composição e preservar o banco local; não apagar tokens/dados automaticamente além da limpeza de uma sessão inválida solicitada.

## Open Questions

### Estado parcial da infraestrutura

- O esquema de callback customizado e o receptor genérico do AppAuth foram removidos do manifesto Android. Não há receptor App Links configurado: domínio, caminho, associação digital e comprovação em dispositivo permanecem pendentes. A configuração padrão não permite iniciar autenticação.
- O fluxo de autenticação não está integrado à aplicação. A garagem abre diretamente no escopo legado; portanto, não há garantia de isolamento de ponta a ponta após logout ou troca de conta. O schema 3 e o repositório possuem escopo issuer/sub e vínculo explícito, mas a origem autenticada da identidade e sua integração permanecem pendentes nas tarefas 5.1–5.3.
- Tokens usam um registro serializado único, sem garantia comprovada de atomicidade da plataforma. Há tratamento inicial de `invalid_grant`, concorrência com logout e revogação individual, mas faltam testes de falha de gravação, reinício, falhas de limpeza e integração real. Não utilizar a implementação atual como infraestrutura de sessão segura.

- Confirmar diretamente nos DTOs e contratos atuais da API as validações, autorização, respostas de erro e prevenção de enumeração para recuperação, redefinição, convites, confirmação e alteração de senha.
- Confirmar a publicação de `GET /v1/conta/perfil`, com Bearer obrigatório e resposta limitada a `id`, `email` e `emailConfirmado`, antes do desenvolvimento mobile.
- Confirmar issuer, discovery OIDC, cliente público, redirect URIs, revogação e certificado HTTPS de Development para o UAT no Samsung.

## Reconciliação normativa aprovada: API e mobile

| Obrigação original | Destino e estado |
|---|---|
| Autenticação, emissão/renovação/revogação de tokens, autorização, reautenticação e acesso por proprietário | `api-fundacao-segura-identidade`: responsabilidades do servidor, preservadas no contrato e nas tarefas concluídas. |
| `identity-sessions`: armazenamento seguro de tokens no cliente | `mobile-autenticacao-segura`, `mobile-authentication`, requisito Armazenamento e renovação de sessão; tarefas 3.1–3.5 e 5.5 pendentes conforme evidências. |
| `owner-isolation`: isolamento local entre contas e recuperação de pendências após troca | `mobile-autenticacao-segura`, `mobile-identity-data-isolation`, requisito Isolamento por identidade; tarefas 5.3–5.5 pendentes. |
| Uso offline, proteção após logout e preservação das pendências | `mobile-autenticacao-segura`, `mobile-authentication` e `mobile-identity-data-isolation`; tarefas 4.1 e 5.3–5.5 pendentes. |
| Vinculação explícita dos dados legados | `mobile-autenticacao-segura`, `mobile-identity-data-isolation`, Migração conservadora dos dados legados; tarefas 5.1–5.2 e 5.5 pendentes. |
| Compatibilidade da API e identificadores offline já suportados | `api-foundation` e contratos remotos da API; mapeamento legado não suportado pertence à sincronização futura. |
| Sincronização, preservação ponta a ponta durante sincronização e resolução de conflitos | Futura mudança de sincronização: obrigações rastreáveis, não implementadas nem consideradas concluídas aqui. |

O cenário original de troca de conta e os requisitos de proteção no dispositivo permanecem obrigatórios no destino mobile; nenhuma garantia local é declarada atendida por esta reconciliação. A validação integrada da futura sincronização permanece adicional à validação do mobile sem sincronização.
