# Phase 1 Discussion Log

**Phase:** Fundação local e experiência base
**Date:** 2026-12-14

## Decisions captured

| Area | Decision |
|------|----------|
| Persistência local | Drift sobre SQLite |
| Identidade | ID estável opaco |
| Estado | Estado simples por tela, com carregando/vazio/dados/erro explícitos |
| Abertura | Carregar e mostrar garagem; estado vazio ou garagem ativa conforme dados locais |
| Falhas | Erro explícito em PT-BR com tentar novamente; falha não é estado vazio |
| Migração | Schema versionado desde o início, com migração e teste de upgrade |
| Plataforma | Android é proposta inicial pendente de confirmação; não há compromisso definitivo com testes Android nesta fase |

## Deferred

- Autenticação, backend, PostgreSQL e sincronização.
- Confirmação da plataforma inicial.
- Funcionalidades detalhadas da Garagem das fases seguintes.
