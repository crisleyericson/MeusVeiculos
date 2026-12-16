# Phase 03: Edição e veículo principal - Context

**Gathered:** 2026-12-15
**Status:** Ready for planning

<domain>
## Phase Boundary

Evoluir a garagem offline para permitir editar veículos preservando identidade, dados existentes, histórico e relacionamentos; complementar registros legados incompletos; impedir regressão do odômetro; e manter no máximo um veículo ativo como principal, com identificação e priorização claras na garagem. A fase não implementa inativação, recuperação, backend, autenticação, sincronização ou módulos posteriores.

</domain>

<decisions>
## Implementation Decisions

### Fluxo de edição
- **D-01:** A edição começa na tela de detalhes por uma ação explícita “Editar”, usando uma tela dedicada que reutiliza o formulário de cadastro.
- **D-02:** O formulário de edição deve ser preenchido automaticamente com os dados existentes e permitir alteração de todos os campos cadastrais editáveis.
- **D-03:** O salvamento só fica habilitado quando houver alterações; sem alterações, não há operação de persistência.
- **D-04:** Alterações não salvas exigem confirmação ao cancelar ou voltar. Cancelar não modifica o registro original.
- **D-05:** Após salvar com sucesso, retornar aos detalhes atualizados e atualizar automaticamente a garagem.

### Integridade e validação da edição
- **D-06:** Preservar o identificador persistido, o histórico e os relacionamentos do veículo durante a edição.
- **D-07:** O odômetro não pode ser reduzido; a edição aplica a mesma regra de validação em português brasileiro e mantém o valor original quando a validação falhar.
- **D-08:** A placa editada deve ser normalizada e validada com as mesmas regras do cadastro; a unicidade desconsidera o próprio veículo, mas continua considerando os demais veículos cadastrados.
- **D-09:** O salvamento valida e persiste todos os campos como uma única operação atômica. Se algum campo falhar, o registro original permanece intacto, os dados permanecem no formulário e uma nova tentativa é possível.

### Complementação de registros legados
- **D-10:** Registros legados incompletos continuam consultáveis normalmente e preservam todos os dados existentes.
- **D-11:** Campos obrigatórios ausentes são destacados visualmente no formulário; o preenchimento é exigido somente ao salvar a edição. A placa permanece opcional.
- **D-12:** Campos ausentes não recebem valores fictícios ou preenchimento automático. A complementação usa as mesmas validações do cadastro e não permite regressão de odômetro.

### Veículo principal
- **D-13:** Definir um veículo como principal é uma ação explícita com confirmação.
- **D-14:** Se já houver outro principal, a confirmação informa a substituição e a operação troca imediatamente o principal de forma atômica.
- **D-15:** A garagem usa as seções “Principal” e “Outros veículos” quando existe principal. A lista completa permanece na mesma tela, com os demais veículos visíveis abaixo; sem principal, abre na visão geral da garagem.
- **D-16:** O veículo principal fica claramente identificado e priorizado, sem promover outro automaticamente por regras não solicitadas.

### Offline e qualidade
- **D-17:** Todas as operações da fase — edição, complementação e definição de principal — funcionam integralmente offline, por meio do contrato de repositório e persistência local existentes.
- **D-18 [informational]:** Preservar Drift/SQLite, identificador opaco, estados explícitos, organização por funcionalidade, idioma PT-BR e ausência de novas bibliotecas sem necessidade comprovada.

### Claude's Discretion
- A pesquisa e o planejamento podem escolher a composição concreta dos widgets, o mecanismo interno de detecção de alterações, as mensagens adicionais, a forma de modelar a operação atômica no repositório/Drift e o detalhe visual do destaque, desde que cubram as decisões acima e não introduzam capacidades fora da fase.

### Decisions resolved after checker review
- **D-19:** Para veículo legado com `odometroInicialKm == null`, aceitar o primeiro odômetro inteiro informado quando for `>= 0`; depois de persistido, toda edição subsequente deve aplicar a regra de não diminuição.
- **D-20:** Após salvar uma edição, retornar aos detalhes com a entidade atualizada e fazer a garagem recarregar automaticamente a partir do resultado de rota.
- **D-21:** Ao definir o primeiro principal, exigir diálogo explícito com a pergunta exata `Definir este veículo como principal?` e as ações `Cancelar` e `Definir como principal`.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Escopo e requisitos
- `.planning/PROJECT.md` — visão, limites e restrições da primeira entrega offline.
- `.planning/REQUIREMENTS.md` — requisitos VEIC-06, VEIC-07, VEIC-08, VEIC-09 e VEIC-13; demais requisitos permanecem em fases próprias.
- `.planning/ROADMAP.md` — objetivo, dependências, critérios de sucesso e fronteira da Fase 03.
- `docs/catalogo-funcionalidades-e-requisitos.md` §7 e §8 — fonte oficial do escopo funcional e roadmap completo.
- `docs/convencoes.md` — idioma, identificadores, validações, testes e entrega modular.

### Domínio e arquitetura
- `docs/modelo-de-dominio.md` §2.1 e §4 — identidade do agregado Veiculo, odômetro e casos de uso.
- `docs/arquitetura.md` §1, §5, §6 e §8 — separação Flutter, persistência local/offline e testabilidade.
- `.planning/phases/02-cadastro-e-consulta-da-garagem/02-CONTEXT.md` — decisões consolidadas de cadastro, placa, registros legados, garagem e padrões existentes.
- `.planning/phases/01-funda-o-local-e-experi-ncia-base/01-CONTEXT.md` — Drift/SQLite, identificador estável, contrato de repositório e estados.
- `.planning/phases/00-reorganizacao-monorepo/00-CONTEXT.md` — layout autorizado em `src/mobile`.

### Implementação existente
- `src/mobile/lib/funcionalidades/veiculos/dominio/veiculo.dart` — modelo e identidade persistida a preservar.
- `src/mobile/lib/funcionalidades/veiculos/dominio/veiculo_repositorio.dart` — contrato de persistência desacoplado da UI.
- `src/mobile/lib/funcionalidades/veiculos/dominio/veiculo_regras.dart` — regras de validação e normalização reutilizáveis.
- `src/mobile/lib/funcionalidades/veiculos/dados/veiculo_repositorio_local.dart` — adaptador local e ponto da operação transacional.
- `src/mobile/lib/funcionalidades/veiculos/dados/tabelas/veiculos.dart` — tabela Drift e campos ativo/principal.
- `src/mobile/lib/funcionalidades/veiculos/apresentacao/garagem_page.dart` — visão da garagem a evoluir.
- `src/mobile/lib/funcionalidades/veiculos/apresentacao/detalhes_veiculo_page.dart` — entrada para edição.
- `src/mobile/lib/funcionalidades/veiculos/apresentacao/cadastro_veiculo_page.dart` — formulário a reutilizar/adaptar.
- `src/mobile/lib/funcionalidades/veiculos/apresentacao/estado_garagem.dart` — estados explícitos existentes.

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- Formulário de cadastro existente: base para edição preenchida e proteção contra descarte.
- Tela de detalhes somente leitura: ponto explícito de entrada para “Editar” e destino após salvar.
- Garagem e estado da garagem: base para seções Principal/Outros e visão geral sem principal.
- Contrato/repositório local, tabela Drift e regras de veículo: pontos de extensão para atualização atômica, unicidade de placa e principal único.

### Established Patterns
- Organização por funcionalidade em `src/mobile/lib/funcionalidades/veiculos`.
- Drift/SQLite offline atrás de contrato de repositório.
- Estado simples com distinção entre carregando, vazio, dados e erro.
- Mensagens e testes em português brasileiro; identificadores sem acentuação.
- TDD aplicado às regras de domínio e testes de widget/persistência já existentes.

### Integration Points
- Detalhes → tela dedicada de edição → detalhes atualizados.
- Garagem deve recarregar após edição e após troca de principal.
- Atualização cadastral, placa e principal precisam preservar identidade e aplicar as regras existentes sobre registros ativos/inativos.
- Investigar o warning de múltiplas instâncias de BancoLocal no harness de testes durante pesquisa/planejamento, sem ocultar warning nem ampliar a fase.

</code_context>

<specifics>
## Specific Ideas

- O formulário deve ser o mesmo conceito visual do cadastro, mas com dados preenchidos e salvamento desabilitado até haver mudança.
- Registros legados devem mostrar pendências obrigatórias sem perder a possibilidade de consulta.
- A troca de principal deve ser explícita, confirmada e atômica.
- A garagem deve mostrar “Principal” e “Outros veículos” na mesma tela quando houver principal.

</specifics>

<deferred>
## Deferred Ideas

- Inativação, recuperação e remoção da condição de principal ao inativar — Phase 4.
- Backend, autenticação, sincronização, busca, fotografias, catálogos externos e demais módulos — fora da fase/primeira entrega.

</deferred>

---

*Phase: 03-Edição e veículo principal*
*Context gathered: 2026-12-15*
