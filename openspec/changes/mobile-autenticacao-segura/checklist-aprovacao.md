# Checklist de aprovação (tarefa 6.5) — 21/12/2026

`[x]` comprovado com evidência registrada; `[ ]` não comprovado. A mudança **não está aprovada**.

## Dependências e contratos

- [x] Dependências e versões revisadas; build limpo (design, tarefa 2.3).
- [x] `GET /v1/conta/perfil`: três campos, Bearer no OpenAPI, testes.
- [x] Contratos de conta sem alteração de entradas ou respostas; testes .NET e Flutter.
- [x] Redirect privado aceito somente em Development (testes .NET).
- [x] Proposta reconciliada com as alterações pontuais na API.

## Conectividade

- [x] Configurações separadas; combinação cruzada ou incompleta rejeitada (testes).
- [x] TLS confiável aceito e não confiável recusado no Samsung (cliente Dart e navegador).
- [x] App Link verificado em Staging; esquema privado em Development (UAT).
- [x] Builds isolados e entrypoint incompatível recusado (compilação de todas as variantes).
- [ ] Debug e Profile instalados no aparelho ao lado dos demais pacotes (só o APK foi inspecionado).
- [ ] Cenário "Associação ausente": falta comprovar que o app orienta a correção.
- [ ] App Link, domínio e cliente de Production (tarefa 2.4).

## Autenticação e sessão

- [x] Login OIDC com PKCE, callback, refresh, logout e perfil (UAT Development e Staging).
- [x] Recuperação, redefinição, convite e confirmação no aparelho.
- [x] Alteração de senha no aparelho (Staging; não repetida em Development).
- [x] Callback forjado sem login em andamento ignorado.
- [x] Callback com `state` divergente durante login pendente (Staging).
- [x] Refresh rejeitado expira a sessão e preserva dados (Staging e testes).
- [x] Concorrência de refresh, logout durante refresh e POST 401 sem repetição (testes).
- [ ] Persistência atômica do conjunto de tokens na plataforma.
- [ ] Respostas genéricas para conta inexistente comprovadas no aparelho (há testes).

## Dados e isolamento

- [x] Migração v2 preservando o legado; placa única por conta; rollback da vinculação (testes).
- [x] Troca de conta A → B → A e offline sem dados cruzados (UAT).
- [x] Vinculação explícita do legado e "Decidir depois" (Staging).
- [x] Sessão expirada offline preserva os dados.
- [x] Sem sincronização: o app só chama conta, perfil e sessões.

## Verificações automatizadas desta revisão

- [x] `flutter analyze` sem apontamentos; `flutter test` 128.
- [x] `dotnet test` 84.
- [x] `openspec validate --strict`.
- [ ] `integration_test` no pacote `.itest` após a mudança em `main.dart` (Samsung desconectado; a execução anterior, 2/2, é de antes dela).

## Interface

- [ ] Requisitos "Identidade visual e acessibilidade" e "Garagem visual dinâmica" (tarefas 7.1–7.6, não iniciadas).

## Antes de Production

- [ ] Migração do aplicativo instalado (assinatura de debug) para o release sem perder dados.
- [ ] Keystore, `--dart-define`, `assetlinks.json` e cliente próprios.
- [ ] Riscos residuais do design revistos.
