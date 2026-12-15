# Phase 03 Discussion Log

**Phase:** 03 — Edição e veículo principal
**Date:** 2026-12-15

## Areas Discussed

### Fluxo de edição
- **Question:** Como o usuário deve entrar e sair da edição?
- **Decision:** A edição começa em Detalhes por ação explícita “Editar”, abre tela dedicada reutilizando o formulário de cadastro, preenche os dados existentes, habilita salvar apenas com alterações, protege descarte, preserva identidade/histórico/relacionamentos e retorna aos detalhes atualizados após salvar.

### Veículo principal
- **Question:** Como definir o principal e trocar o principal existente?
- **Decision:** Ação explícita com confirmação; quando já existe principal, a confirmação informa a substituição e a troca é atômica.

### Visão da garagem
- **Question:** Como priorizar o principal?
- **Decision:** Seções “Principal” e “Outros veículos” na mesma tela, com a lista completa visível; sem principal, abrir na visão geral.

### Registros legados
- **Question:** Como complementar registros incompletos?
- **Decision:** Destacar obrigatórios ausentes, exigir preenchimento apenas ao salvar, preservar dados existentes e não usar valores fictícios. A placa segue opcional e as validações do cadastro permanecem aplicáveis.

### Salvamento
- **Question:** O salvamento deve ser atômico?
- **Decision:** Sim. Erro em qualquer campo mantém o registro original intacto, preserva o formulário e permite nova tentativa.

## Deferred Ideas

- Inativação e recuperação permanecem na Fase 04.
- Backend, autenticação, sincronização, busca, fotografias e catálogos externos permanecem fora da fase.
