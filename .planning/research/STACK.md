# Stack técnico — primeira entrega

**Projeto:** MeusVeiculos  
**Escopo:** aplicativo Flutter Android, persistência somente local, sem autenticação/backend/sincronização  
**Pesquisado:** 2026-12-14

## Recomendação

Escolher **SQLite via Drift** como persistência local, atrás de uma interface de repositório da funcionalidade `veiculos`. A combinação oferece banco relacional embutido, transações, constraints, consultas tipadas, migrações versionadas e uma estratégia de teste determinística com `NativeDatabase.memory()`. Ela é mais adequada que um armazenamento chave-valor ou um banco NoSQL para entidades com ciclo de vida e invariantes explícitos: veículo ativo/inativo, veículo principal único, ordenação e futuras relações com abastecimentos, despesas, serviços e lembretes.

A primeira entrega não deve criar abstrações de sincronização, cliente HTTP, autenticação ou fila de operações. Deve, contudo, separar `VeiculoRepositorio` (contrato usado pela camada de domínio/apresentação) de `VeiculoRepositorioLocal` (adaptador Drift). Assim, a futura troca/composição por API ou sincronização será uma decisão posterior, sem acoplar widgets e casos de uso ao banco.

## Stack recomendado

### Core

| Tecnologia | Versão | Finalidade | Por quê |
|---|---|---|---|
| Flutter | versão estável definida pelo projeto | App Android e UI | Alinha-se ao alvo autorizado e fornece `flutter_test` e `integration_test`. |
| Dart | versão compatível com o Flutter escolhido | Linguagem | Mantém modelos, contratos e casos de uso no mesmo ecossistema da UI. |
| Drift | versão estável compatível com o Dart/Flutter escolhido | Persistência SQLite tipada | Relações, transações, migrações e queries expressivas sem abandonar SQLite. |
| `drift_flutter` | compatível com Drift | Abertura do banco no dispositivo | Integra o diretório de aplicação/suporte e reduz código de plataforma. |
| `build_runner` + gerador Drift | compatível com Drift | Código gerado de tabelas/queries | Evita mapeamento manual repetitivo e mantém tipagem em compile time. |

Não fixar números de versão nesta pesquisa: a versão do Flutter ainda não foi registrada no repositório. Fixar versões compatíveis no `pubspec.yaml` durante a fase de bootstrap, usando a versão estável disponível no ambiente e validando com `flutter pub get`.

### Estrutura de dados

- Tabela local `veiculos` com identificador estável, campos obrigatórios do cadastro, placa opcional, `ativo` e indicador de principal conforme o modelo funcional.
- Aplicar a regra de “um veículo principal” no caso de uso/repositório em transação; não confiar somente na UI.
- Preservar inativados em vez de apagar. Consultas da garagem ativa filtram `ativo = true`; recuperação reativa o registro.
- Usar `schemaVersion` e migrações explícitas desde a primeira versão. Alterações futuras devem migrar dados, não recriar silenciosamente o banco.
- Usar transação para operações compostas, especialmente definir principal e atualizar o veículo anterior/próximo.

### Testes

| Camada | Ferramenta | Cobertura inicial |
|---|---|---|
| Domínio/casos de uso | `package:test` / `flutter_test` | validações, edição, inativação/recuperação e regra de principal com repositório falso ou em memória |
| Persistência | Drift + `NativeDatabase.memory()` | CRUD, filtros de ativos, ordenação, transações e invariantes do repositório |
| Widgets | `flutter_test` | estado vazio, formulário, mensagens de validação, lista e ações principais |
| Fluxo Android | `integration_test` | abrir sem rede, cadastrar, fechar/reabrir e confirmar persistência, editar e inativar/recuperar |

Para testes de banco, criar uma instância isolada em `setUp` com `NativeDatabase.memory()` e fechá-la em `tearDown`; configurar `closeStreamsSynchronously: true` quando o banco for usado em widget tests. Isso evita dados compartilhados entre testes e torna o resultado independente do dispositivo.

## Alternativas consideradas

| Categoria | Recomendação | Alternativa | Por que não nesta entrega |
|---|---|---|---|
| Persistência | Drift/SQLite | Isar | É viável e performático, mas NoSQL reduz a clareza de relações, constraints e migrações relacionais que o domínio tende a exigir. Só escolher se houver necessidade comprovada de consultas/documentos específicas. |
| Persistência simples | Drift/SQLite | Hive/box key-value | Bom para preferências ou cache simples; cria mais validação e migração manual para CRUD relacional de veículos e módulos futuros. |
| Persistência simples | Drift/SQLite | `shared_preferences` | Apropriado para flags/preferências, não para a fonte de verdade de uma garagem com entidades editáveis. |
| ORM SQLite | Drift | SQLite direto via plugin | Exige mais SQL, mapeamento e disciplina manual; perde parte da segurança de tipos e da produtividade sem benefício para este escopo. |
| Estado de tela | estado local/abstração mínima | framework de gerenciamento global | Não adicionar Riverpod/Bloc apenas para esta decisão. Introduzir um gerenciador somente quando o fluxo real exigir estado compartilhado além dos controllers/ViewModels previstos. |

## Instalação prevista

```bash
flutter pub add drift drift_flutter
flutter pub add --dev drift_dev build_runner
```

Os comandos acima são orientação de bootstrap; registrar as versões resolvidas no `pubspec.lock` e executar geração apenas a partir do diretório do projeto confiável.

## Implicações arquiteturais

```text
Widgets/ViewModel
      |
VeiculoRepositorio (contrato)
      |
VeiculoRepositorioLocal
      |
Drift Database -> SQLite no Android
```

O contrato do repositório deve expor operações do domínio, não tipos gerados do Drift. O adaptador converte entre registros/tabelas e `Veiculo`. A UI não importa `drift`, `sqlite` nem o datasource. Isso preserva a convenção arquitetural já documentada e mantém a futura implementação remota como uma decisão substituível, não como uma obrigação antecipada.

## Riscos e decisões adiadas

- **Migração:** definir desde a primeira versão uma política de `schemaVersion`, fixtures de migração e teste de upgrade. Uma migração que só funciona em instalação limpa não é aceitável.
- **Identificador:** escolher um ID estável no modelo e não depender de posição na lista; a escolha exata (UUID/string ou inteiro local) deve seguir o modelo de domínio implementado, sem inventar requisito de sincronização agora.
- **Datas e valores:** persistir tipos adequados ao domínio e centralizar conversões; não introduzir sincronização, timestamps de conflito ou status pendente antes da fase correspondente.
- **Concorrência:** serializar operações compostas em transação. Android é o primeiro alvo; não otimizar para web/desktop nesta entrega.
- **Backup/portabilidade:** exportação e importação estão fora do escopo; não construir um mecanismo ad hoc para “preparar” sincronização.

## Fontes

- Flutter — documentação oficial de testes unitários, widget e integração: https://docs.flutter.dev/testing
- Drift — setup, SQLite, `schemaVersion`, `drift_flutter` e testes em memória: https://drift.simonbinder.eu/setup/ e https://drift.simonbinder.eu/testing/
- Isar — documentação de transações e migração, usada para avaliar a alternativa: https://isar.dev/recipes/data-migration.html e https://isar.dev/transactions.html
- Documentação do projeto: `PROJECT.md`, `docs/arquitetura.md`, `docs/convencoes.md`
