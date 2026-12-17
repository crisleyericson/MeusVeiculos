# Phase 04 Context

## Domain
Inativação, consulta e recuperação de veículos locais, com validação final offline no AVD Pixel8 confirmado.

## Decisions
- A garagem terá ação clara “Ver inativos” para acessar a lista.
- A lista de inativos exibirá resumo dos dados e ação clara de recuperação por veículo.
- A ação de inativar ficará nos detalhes do veículo.
- Inativação exige diálogo explícito com impacto e ações “Cancelar” e “Inativar”; cancelar não altera dados.
- Após recuperar, o app confirma sucesso e retorna à garagem ativa, onde o mesmo veículo reaparece.
- Após inativar o principal, o app retorna à garagem sem principal; nenhum outro é promovido.
- Em falha de inativação/recuperação, a tela permanece, a representação não é alterada e uma mensagem em pt-BR permite nova tentativa.
- Preservar Drift/SQLite, repositório, identidade persistida, transações/rollback e funcionamento offline das fases anteriores.
- Validar em AVD Pixel8 por identidade ADB/perfil, cobrindo cold start, force-stop/reabertura e persistência offline.

## Boundaries
Não incluir autenticação, backend, sincronização, backup/exportação, busca, fotos, anexos ou módulos posteriores.

## Canonical refs
- `.planning/workstreams/default/ROADMAP.md`
- `.planning/workstreams/default/REQUIREMENTS.md`
- `.planning/PROJECT.md`
- `.planning/workstreams/default/STATE.md`
- `.planning/workstreams/default/phases/03-edicao-e-veiculo-principal/03-CONTEXT.md`
- `docs/arquitetura.md`
- `docs/modelo-de-dominio.md`
- `docs/convencoes.md`

## Code Context
Reutilizar o contrato de repositório e a tabela Drift/SQLite existentes; manter operações transacionais e testes com fakes/Completers. Reutilizar padrões de detalhes, garagem, estados de carregamento/erro e navegação da Fase 03.

## Deferred Ideas
Nenhuma nova ideia funcional foi adicionada.
