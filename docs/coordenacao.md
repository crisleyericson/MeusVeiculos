# Coordenação de desenvolvimento paralelo

Base comum: tag `checkpoint/1.4.0-pre-integracao` (versão 1.4.0+6, schema 6). A tag é um checkpoint local, não uma release.

## Working trees

| Diretório | Branch | Responsável | Escopo |
|---|---|---|---|
| `D:\Projetos\MeusVeiculos` | `main` | Humano | Integração; ninguém desenvolve aqui |
| `D:\Projetos\MeusVeiculos-agy` | `feat/mobile-lembretes` | Antigravity | Lembretes, schema 7, backup formato 4 |
| `D:\Projetos\MeusVeiculos-claude` | `feat/mobile-relatorios-e-indicadores` | Claude | Relatórios e indicadores (somente leitura de dados) |
| `D:\Projetos\MeusVeiculos-codex` | `detached HEAD` (ou branch `fix/*` temporária) | Codex | Revisões e correções pontuais sob demanda |

**Proibido desenvolver de forma concorrente no mesmo working tree.** Um agente por diretório; sem exceções. Antes de escrever, confirme `git branch --show-current` e `git status`.

## Propriedade de módulos e arquivos

- **Lembretes (Antigravity):** novo módulo `lib/funcionalidades/lembretes/` (dominio, dados, apresentacao), notificações locais e testes próprios.
- **Relatórios e indicadores (Claude):** novo módulo `lib/funcionalidades/relatorios/` e consultas (`SELECT`/agregações) sobre tabelas existentes. Pode ler `registros` e `manutencoes`, sem alterá-las.
- **Compartilhados — dono único:**
  - `lib/nucleo/armazenamento/banco_local.dart`, `banco_local.g.dart`, `tabelas/*` e migrations: **Antigravity** (schema 7). Claude não altera schema nesta etapa.
  - `lib/funcionalidades/backup/**`: **Antigravity** (formato 4). Claude não altera backup.
  - `pubspec.yaml` (versão e dependências): **somente na integração**. Se uma dependência nova for indispensável, registrar na descrição da mudança OpenSpec e aguardar decisão.
  - `lib/funcionalidades/inicio/**`, `detalhes_veiculo_page.dart`, `AGENTS.md`, `CLAUDE.md`, `docs/coordenacao.md`: alterações mínimas (pontos de entrada/navegação); quem tocar descreve o motivo no commit. Conflitos são resolvidos na integração.
  - Pontos de entrada de UI (menus, rotas): cada funcionalidade adiciona apenas a sua linha, em commit separado, para facilitar o merge.
- Codex: não é dono de módulo; corrige apenas o que foi apontado na revisão, em commits pequenos.

## Schema, backup e migrations

- Schema atual: 6. O schema 7 e o backup formato 4 pertencem exclusivamente à branch de lembretes.
- Relatórios não podem exigir migration. Se uma consulta precisar de índice/coluna nova, registrar como pendência para depois da integração dos lembretes.
- Toda migration precisa de teste de migração a partir do schema anterior e de teste de backup/restauração (formatos antigos continuam restauráveis).
- Nenhum agente renumera schema ou formato de backup de outro.

## Integração sequencial

1. Ordem: (1) lembretes (altera schema/backup), (2) relatórios (rebase sobre a main atualizada).
2. Cada branch entra isolada: rebase/merge sobre a `main` mais recente, `flutter analyze`, suíte completa de testes e `openspec validate` antes do merge.
3. Só a branch que está sendo integrada pode alterar a `main`; a seguinte atualiza-se depois.
4. Merge, push e proteção da `main` exigem autorização explícita do responsável. Nada é publicado automaticamente.

## Versionamento

Versão e build (`pubspec.yaml`) são atribuídos **somente no momento da integração**, na ordem de entrada. As branches de funcionalidade não incrementam versão.

## OpenSpec

Uma mudança OpenSpec por funcionalidade, em `openspec/changes/<nome>/` (ex.: `mobile-lembretes`, `mobile-relatorios-indicadores`), com proposta, design, specs e tarefas, validada com `openspec validate <nome> --strict`. Mudanças não compartilham pastas.

## Revisão, testes e segurança

- Antes de cada commit: `flutter analyze` sem avisos e testes relacionados; antes de pedir integração: suíte completa.
- Commits coerentes, com staging por lista explícita de arquivos (sem `git add -A`).
- Revisão (Codex ou humano) em cada branch antes da integração; achados registrados e corrigidos.
- Sem credenciais, dados pessoais, backups, APKs, bancos de dados ou temporários no Git.
- Operações Git destrutivas (`reset --hard`, `clean`, `push --force`, remoção de branches/worktrees de terceiros) só com autorização.
- Samsung físico: reservado ao app pessoal oficial (`com.meusveiculos.meus_veiculos`); builds debug/dev/staging proibidos; nenhuma operação destrutiva; atualizações oficiais só com autorização, backup validado e preservação dos dados. Ver `AGENTS.md` ("Dispositivos e emuladores Android").
- UAT, testes de migração, restauração, interface e instalação limpa rodam em emulador: `Pixel8` (Claude, `emulator-5554`) e `MV_Antigravity` (Antigravity, `emulator-5556`); o Codex combina o uso antes. Todo comando ADB com `-s <serial>`; um agente por instância, nunca em paralelo no mesmo emulador. Dados fictícios por padrão; dados reais só com autorização.
- Os 41 worktrees antigos e branches antigas permanecem intactos até decisão específica.
- Arquivos de `.planning/` não são commitados nas branches de funcionalidade.
