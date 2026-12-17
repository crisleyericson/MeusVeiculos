# Atividade estrutural: reorganização do monorepo — Contexto pendente

**Registrado:** 2026-12-14
**Status:** DECIDED — pronto para plano executável

## Escopo solicitado

Reorganizar estruturalmente o repositório como atividade técnica independente, anterior à Fase 2, sem editar código de produto. A atividade deve preservar o comportamento existente e produzir somente mudanças estruturais/administrativas autorizadas.

## Fato observado

O roadmap atual possui quatro fases numeradas, com a Fase 1 concluída e a Fase 2 ainda não iniciada. O catálogo oficial também descreve uma etapa `0 Fundação técnica`, mas ela não está representada como fase no `.planning/ROADMAP.md`. A documentação existente menciona monorepo como decisão/bloqueio de fundação técnica, porém não define o layout-alvo, os pacotes que devem ser separados, nem os requisitos rastreáveis dessa atividade.

## Decisão registrada

- Identificador formal: `00-reorganizacao-monorepo`.
- Natureza: fase técnica independente, anterior à Fase 2 e fora da sequência funcional; a Fase 1 permanece concluída e seu histórico não será reescrito.
- Requisitos próprios: `MONO-01` a `MONO-05`, derivados para rastreabilidade estrutural.
- Atualizações administrativas de `ROADMAP.md` e `STATE.md` fazem parte da atividade.

## Layout-alvo

Criar `src/mobile/` contendo exatamente o projeto Flutter móvel atual: `android/`, `windows/`, `lib/`, `test/`, `integration_test/`, `.metadata`, `analysis_options.yaml`, `pubspec.yaml` e `pubspec.lock`. A raiz mantém `.claude/`, `.planning/`, `docs/`, `README.md` e `.gitignore`. Backend futuro permanece apenas como referência documental; não criar backend, serviços ou novos projetos.

## Critérios de preservação e validação

A reorganização deve preservar integralmente o comportamento existente, o schema e as migrations, a persistência local, a assinatura do app e a ausência de credenciais versionadas. A validação é pelos cinco comandos/checks definidos no plano, cobrindo estrutura, análise/testes, integração, build e inspeção de credenciais/assinatura.

## Restrições preservadas

- Não editar código de produto nesta atividade.
- Não iniciar a Fase 2.
- Não criar dependências, serviços, backend, autenticação ou capacidades funcionais.
- Não assumir decisões de arquitetura ou layout não registradas.
