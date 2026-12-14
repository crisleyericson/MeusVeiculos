---
kind: quick-plan
status: planned
language: pt-BR
commit_policy: proibido_por_decisao_do_usuario
repository_initial_state: sem\.git
---

# Plano curto — anonimização, higiene do repositório e README

## Objetivo

Executar somente a preparação documental e de repositório solicitada para `D:\Projetos\MeusVeiculos`, sem alterar documentos de produto além do arquivo de análise explicitamente autorizado, sem instalar SDKs/serviços, sem criar monorepo e sem criar commit, push ou staging.

## Restrições registradas

- O repositório não possui `.git` no estado inicial.
- Inicializar Git localmente na branch `main`, sem remoto configurado.
- Não executar `git add`, `git commit`, `git push` nem qualquer operação de staging.
- Não instalar Flutter/Dart/.NET, PostgreSQL ou Docker.
- Não criar monorepo.
- Não alterar outros documentos de produto; os únicos arquivos de trabalho autorizados são `docs/analise-app-referencia.md`, `.gitignore` e `README.md` raiz, além da inicialização local do Git.
- Preservar integralmente hashes, identificadores, conclusões, classificações FATO/INFERÊNCIA/NÃO DETERMINADO e demais conteúdo da análise; anonimizar apenas caminhos absolutos locais.
- O README deve ser em PT-BR, não alegar implementação e registrar D1–D4, offline-first, catálogo e estado Fase 0.

## Tarefas e dependências

### Onda 1 — preparação documental independente

1. **Anonimizar somente caminhos absolutos locais**
   - Arquivo: `docs/analise-app-referencia.md`
   - Substituir apenas referências de caminhos absolutos locais (por exemplo, caminhos sob `C:\Users\...`) por formas neutras/relativas que mantenham o significado documental.
   - Não modificar hashes SHA-256, identificadores `ev_*`, nomes de artefatos, conclusões, classificações, evidências ou conteúdo técnico.
   - Verificar por comparação/diff que nenhuma alteração fora desse conjunto ocorreu.

2. **Criar regras de exclusão do repositório**
   - Arquivo: `.gitignore`
   - Cobrir padrões de Flutter/Dart, .NET, IDEs, segredos e artefatos de build/geração, sem incluir regras que escondam os documentos autorizados.
   - Não adicionar dependências nem alterar configurações de ferramentas.

3. **Criar README raiz informativo de Fase 0**
   - Arquivo: `README.md`
   - Redigir em PT-BR, declarando explicitamente que o projeto está em Fase 0 de descoberta/especificação e que não há implementação de produto.
   - Referenciar o catálogo funcional como fonte de roadmap/requisitos.
   - Registrar D1 (uso pessoal), D2 (Brasil/BRL/pt-BR), D3 (offline-first essencial para as operações do MVP) e D4 (PostgreSQL planejado/indicado, exclusividade ainda pendente), sem inventar decisões.
   - Explicar o estado atual sem prometer funcionalidades implementadas.

### Onda 2 — inicialização e validação local

4. **Inicializar Git local sem staging**
   - Criar o repositório local e garantir a branch `main` como branch inicial.
   - Não configurar remoto, não adicionar arquivos ao índice e não criar commit.
   - Essa tarefa depende das tarefas documentais apenas para que o status final reflita todos os artefatos preparados; a inicialização em si não deve modificar conteúdo de produto.

5. **Validar segurança e estado**
   - Confirmar ausência de remoto, ausência de staging, ausência de commits e branch `main`.
   - Confirmar que não há SDK/serviço instalado ou iniciado como parte da demanda; nenhum instalador/comando de Flutter, Dart, .NET, PostgreSQL ou Docker deve ser executado.
   - Auditar o diff/status para confirmar que somente os três arquivos autorizados foram alterados, além dos metadados `.git` inevitáveis da inicialização.
   - Registrar a restrição de não commit como resultado esperado, não como falha.

## Verificação executável

- `git status --short --branch` deve mostrar branch `main`, arquivos não staged e nenhum commit existente.
- `git remote -v` não deve produzir remoto configurado.
- `git diff -- docs/analise-app-referencia.md .gitignore README.md` deve conter somente as mudanças autorizadas.
- Buscar caminhos absolutos locais restantes em `docs/analise-app-referencia.md`; qualquer ocorrência restante deve ser analisada e removida somente se for caminho absoluto local, preservando hashes/identificadores.
- Verificar que `.gitignore` contém regras para Flutter/Dart, .NET, IDEs, segredos e artefatos.
- Verificar no `README.md` a presença de D1, D2, D3, D4, offline-first, catálogo e Fase 0, e a ausência de alegação de implementação concluída.
- Gate de commit: **BLOCKED — commit proibido explicitamente pelo usuário**. Não tentar satisfazer esse gate.

## Critérios de aceite

- Apenas caminhos absolutos locais foram anonimizados no documento de análise.
- Hashes, identificadores e conclusões permanecem preservados.
- `.gitignore` raiz cobre as categorias solicitadas.
- `README.md` raiz está em PT-BR, é factual, registra D1–D4, offline-first, catálogo e Fase 0, sem alegar implementação.
- Git local existe na branch `main`, sem remoto, sem staging e sem commits.
- Nenhum SDK, PostgreSQL, Docker ou monorepo foi instalado/criado.
- Nenhum documento de produto não autorizado foi alterado.

## Gates

- Plan: PASS — plano curto criado em `.planning/quick`.
- Implementação: PENDENTE — deve ser delegada ao executor; este artefato não altera código, docs de produto ou configuração.
- Commit: BLOCKED — proibido pelo usuário; não registrar como PASS nem fazer staging.
- Push/promoção: NOT REQUIRED — não solicitado e proibido pelo escopo.
- Security: PENDENTE — validar apenas o diff, exposição de segredos e estado Git; parar se houver achado fora do escopo.
