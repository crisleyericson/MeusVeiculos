# Pendências adiadas — autenticação e Production

Registro de 21/12/2026, na mudança de prioridade para funcionalidades de uso diário. Nada aqui está concluído. A mudança OpenSpec `mobile-autenticacao-segura` segue **aberta e não arquivada**.

## Autenticação

| ID | Pendência | Origem |
|---|---|---|
| PA-01 | App Link, domínio e cliente de Production | tarefa 2.4 |
| PA-02 | Checklist final de aprovação da mudança | tarefa 6.5, `checklist-aprovacao.md` |
| PA-03 | Redesign das telas do app, testes golden e de acessibilidade | tarefas 7.1–7.6 |
| PA-04 | Persistência atômica do conjunto de tokens na plataforma | checklist |
| PA-05 | Resposta genérica para conta inexistente conferida no aparelho | checklist |
| PA-06 | App orientar a correção quando a associação do App Link está ausente | checklist |
| PA-07 | Debug e Profile instalados ao lado dos demais pacotes | checklist |
| PA-08 | `integration_test` no pacote `.itest` após a mudança em `main.dart` | checklist |

## Production

| ID | Pendência |
|---|---|
| PP-01 | Keystore de release, `--dart-define`, `assetlinks.json` e cliente próprios |
| PP-02 | Migrar o app instalado (assinatura debug) para release sem perder dados |
| PP-03 | Revisar os riscos residuais do design |
| PP-04 | Implantação, SMTP, backup externo e restauração da API de Production |

## Outras

| ID | Pendência |
|---|---|
| PO-01 | **Bloqueia o uso local:** `main.dart` só abre a garagem com sessão, e o ponto de entrada sem sufixo é Production, ainda sem configuração. Um build atual do pacote principal não dá acesso aos veículos. |
| PO-02 | `restore-staging.sh` falha com operador não-root |
| PO-03 | `redesign-login-api` tem todas as tarefas concluídas, mas não foi arquivada |
| PO-04 | `README.md` e `docs/README.md` ainda descrevem o projeto como sem código |
