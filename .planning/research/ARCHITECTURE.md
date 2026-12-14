# Padrões de Arquitetura

**Domínio:** módulo Garagem Flutter local-first, preparado para API, autenticação e sincronização futura  
**Projeto:** MeusVeiculos  
**Pesquisado:** 2026-12-14  
**Confiança geral:** HIGH para separação de camadas e validação Android; MEDIUM para escolha da biblioteca local, pois o repositório ainda não possui `pubspec.yaml`.

## Arquitetura recomendada

Adotar uma arquitetura em camadas por funcionalidade, com dependências apontando para dentro:

```text
Widgets / telas
    -> estado (Notifier/ViewModel)
        -> casos de uso
            -> contrato de repositório (domínio)
                -> implementação local (SQLite/Drift)
                -> implementação remota futura (HTTP/API)
                -> composição futura (sincronização)
```

A UI deve conhecer apenas estado de tela, comandos e modelos próprios da apresentação. Ela não deve importar banco, SQL, cliente HTTP, DTO remoto ou classe gerada pela persistência. O caso de uso depende de uma interface `RepositorioDeVeiculos`; a implementação local é a única responsável por converter entre registros do banco e entidades/modelos de domínio. Quando API e autenticação forem introduzidas, entram como adaptadores na camada de dados, sem alterar widgets nem regras de apresentação.

A separação deve ser **por feature e por responsabilidade**, não um conjunto global de pastas `models/` e `services/` que mistura contextos. Para a primeira entrega, manter o escopo pequeno: `app`, `nucleo/armazenamento`, `funcionalidades/veiculos` e componentes compartilhados estritamente necessários. Não antecipar cliente HTTP, autenticação, fila de sincronização ou abstrações genéricas sem caso de uso real.

### Fronteiras de componentes

| Componente | Responsabilidade | Comunica-se com |
|---|---|---|
| `apresentacao` da Garagem | Widgets, rotas, formulários e estados visuais (carregando, vazio, sucesso, erro) | Provider/notifier da feature |
| `VeiculosNotifier`/ViewModel | Orquestrar ações de tela, expor estado imutável e tratar erros de aplicação | Casos de uso; nunca SQL/HTTP |
| `dominio` da feature | Entidade `Veiculo`, value objects/validações e contratos de repositório | Casos de uso e abstrações |
| `aplicacao`/casos de uso | `ListarVeiculosAtivos`, `ObterVeiculo`, `RegistrarVeiculo`, `AtualizarVeiculo`, `DefinirPrincipal`, `Inativar`, `Reativar` | Contrato de repositório |
| `dados/local` | Tabelas, DAOs/queries, mapeadores e abertura da base | SQLite/Drift |
| `dados` futuro remoto | DTOs HTTP, autenticação e mapeamento de API | Cliente HTTP e servidor |
| `nucleo/armazenamento` | Ciclo de vida da base, migrations, transações e composição de dependências | Adaptadores de dados |

## Modelo de dados local

Modelar a persistência como um banco local relacional, não como JSON solto nem como um mapa de preferências. A tabela inicial `veiculos` deve possuir um identificador estável gerado no cliente (`id`), campos de negócio (`nome/apelido`, `marca`, `modelo`, `ano`, `odometro_inicial/atual`, `placa` opcional), `principal`, `ativo`, `criado_em` e `atualizado_em`. Use tipos nativos coerentes: inteiros para anos/odômetro, texto para identificadores e placa normalizada, booleano representado pelo mecanismo escolhido, e timestamps persistidos em UTC.

O identificador local não deve depender de posição na lista nem de autoincremento que só faça sentido no dispositivo. Um UUID/ID estável permite que a futura API associe o mesmo agregado ao servidor e que a fila de sincronização use uma chave idempotente. Mesmo sem sincronização agora, incluir `id`, `criado_em` e `atualizado_em` evita uma migração conceitual dolorosa depois.

A regra de veículo principal deve ser garantida na camada de aplicação e, se suportado pela persistência escolhida, também por índice/constraint. A operação `DefinirPrincipal` deve ser transacional: desmarcar o principal anterior e marcar o novo na mesma transação. Não deixar a UI fazer duas escritas independentes. Inativação é soft delete (`ativo = false`), preservando o registro e permitindo recuperação. Consultas da garagem ativa devem filtrar explicitamente `ativo = true`; telas de recuperação consultam inativos de forma separada.

Não persistir estado derivado desnecessariamente. Resumos que podem ser calculados a partir do veículo devem ser calculados no caso de uso ou query; campos de sincronização e conflito entram somente quando a fase de API/sync definir sua política.

## Persistência e migrations

Recomendação: usar SQLite por meio de Drift quando a implementação chegar ao código. Drift oferece tabelas tipadas, queries reativas e geração de código, mantendo SQL relacional sem espalhar strings SQL pela aplicação. A decisão deve ser confirmada na fase de implementação após avaliar versão do Flutter e necessidades de build; não criar uma dependência agora apenas por esta pesquisa.

Tratar o schema como contrato versionado:

1. Começar com `schemaVersion = 1` e migration explícita de criação.
2. Para cada alteração, incrementar a versão e adicionar um passo incremental (`v1 -> v2`, `v2 -> v3`), sem reconstruir silenciosamente a base inteira.
3. Gerar/guardar snapshots e testes de migration; testar upgrade de uma base real da versão anterior, inclusive com dados.
4. Fazer mudanças destrutivas somente com plano de preservação/backup ou migração de dados documentada.
5. Manter migrations idempotentes no sentido operacional do upgrade: uma versão já migrada não deve executar novamente o mesmo passo.
6. Usar transações nas operações que alteram invariantes, especialmente principal/inativação e futuras operações de sync.

A documentação atual do Drift recomenda `MigrationStrategy`, `schemaVersion` e passos incrementais; também alerta que migrations manuais são propensas a erro e que queries devem respeitar o schema efetivo durante cada passo. Isso justifica centralizar migrations em `nucleo/armazenamento`, não dentro de telas ou repositórios de feature.

## Fluxo de dados

### Leitura

```text
Tela -> provider/notifier -> caso de uso -> RepositorioDeVeiculos
     -> DAO local -> banco
     <- entidade/modelo de domínio <- estado imutável <- widget
```

Consultas devem retornar streams/observables ou operações assíncronas encapsuladas pelo repositório, de modo que a lista reaja a cadastro, edição e inativação. O repositório não deve devolver linhas geradas do banco diretamente para a UI.

### Escrita

```text
Formulário -> comando do notifier -> validação/caso de uso
           -> transação no repositório -> persistência local
           -> atualização reativa do estado -> feedback visual
```

A gravação local é a fonte de verdade da primeira entrega. Não simular rede, status de sincronização ou autenticação. Para o futuro, o contrato do repositório deve permitir substituir a implementação, mas não deve já conter métodos de sync que não têm comportamento definido.

## Estado e tratamento de erros

Recomendar Riverpod com `Notifier`/`AsyncNotifier` (ou equivalente simples do projeto) para injeção e estado testável. Providers devem compor a implementação do repositório e os casos de uso; testes podem substituir o provider por fake em memória. `AsyncValue`/estado selado deve representar, de forma exaustiva, carregando, dados, erro e vazio; vazio é estado de produto e não deve ser confundido com erro.

Cada ação de escrita deve expor sucesso/erro de forma previsível e evitar que a tela manipule exceções de banco. Erros de validação devem voltar como erros de domínio/aplicação mapeáveis para mensagens PT-BR; erros de infraestrutura devem ser registrados e convertidos em erro de apresentação sem expor SQL. Evitar estado global mutável e evitar que múltiplos widgets mantenham cópias divergentes da garagem.

## Preparação para API, autenticação e sync sem acoplamento

A preparação correta é estrutural, não funcional:

- Identificador estável e timestamps desde a primeira versão.
- Entidades de domínio sem `fromJson`, headers, tokens ou tipos de banco.
- DTOs locais/remotos separados dos modelos de domínio.
- Contrato de repositório pequeno, orientado aos casos de uso atuais.
- Composição de dependências em um ponto único, permitindo trocar `RepositorioLocal` por um repositório composto no futuro.
- Nenhuma decisão silenciosa sobre conflitos. Quando sync for priorizado, definir versão, tombstone para inativação, idempotência, retry e política de conflito antes de alterar o modelo.
- Autenticação deve entrar como contexto separado; não colocar `usuarioId` obrigatório na UI local enquanto login não existe. O modelo poderá receber owner/scope na camada de sincronização quando a decisão de conta for tomada.

Um futuro repositório composto pode ler localmente e enfileirar alterações, enquanto um worker sincroniza com a API. Isso deve ser uma nova fase: não misturar transporte remoto com o CRUD local da Garagem.

## Validação Android

A validação deve ocorrer em emulador e, idealmente, em um dispositivo Android representativo. O fluxo mínimo é: primeiro acesso sem veículos; cadastro; reinício do app; listagem; edição; definição de principal; inativação; recuperação; uso sem rede. Verificar também que os dados sobrevivem a cold start e que a migração de uma versão anterior não apaga registros.

Para testes automatizados, usar testes unitários dos value objects/casos de uso, testes de repositório contra uma base temporária e testes de widget para estados e ações. O cenário ponta a ponta deve usar `integration_test`, executado com `flutter test integration_test/<arquivo>.dart` no dispositivo/emulador Android. Testes de integração Flutter são apropriados para validar o app no alvo, mas não substituem a inspeção manual de instalação, ciclo de vida e comportamento offline.

## Padrões a seguir

### Contrato de repositório por feature

**O que:** interface pequena no domínio/aplicação e implementação local na camada de dados.  
**Quando:** sempre que UI não puder depender do mecanismo de persistência.  
**Benefício:** troca de armazenamento e testes com fake sem reescrever a tela.

### Mapeamento explícito

**O que:** conversores separados entre linha/DTO, entidade e modelo de apresentação.  
**Quando:** desde a primeira tabela.  
**Benefício:** mudanças de schema/API não vazam para widgets.

### Transação para invariantes

**O que:** operações multi-escrita como “definir principal” executadas atomicamente.  
**Quando:** sempre que duas linhas ou estados precisam mudar juntos.  
**Benefício:** não deixa dois principais ou nenhum principal por falha intermediária.

## Anti-padrões a evitar

### UI acessando banco diretamente

**Problema:** queries e tipos gerados vazam para widgets, tornando API futura e testes caros.  
**Alternativa:** notifier -> caso de uso -> repositório.

### `Map<String, dynamic>` como banco

**Problema:** sem schema forte, migrations, constraints ou consultas confiáveis; falhas aparecem em runtime.  
**Alternativa:** SQLite tipado e migrations versionadas.

### Repositório genérico prematuro

**Problema:** `CrudRepository<T>` esconde regras específicas, dificulta invariantes e cria abstração sem uso.  
**Alternativa:** `RepositorioDeVeiculos` com métodos expressivos dos casos de uso.

### Soft delete tratado como exclusão física

**Problema:** veículo inativado desaparece sem possibilidade de recuperação e quebra referência futura.  
**Alternativa:** `ativo`/tombstone e consultas explícitas por estado.

### Estado paralelo na UI

**Problema:** lista, detalhe e formulário exibem versões diferentes após escrita.  
**Alternativa:** uma fonte reativa por feature e invalidação/atualização centralizada.

## Escalabilidade por estágio

| Preocupação | Primeira entrega | API/sync futuro | Escala maior |
|---|---|---|---|
| Dados | SQLite local, uma tabela de veículos | IDs estáveis, DTO remoto e fila | índices, paginação e observabilidade |
| Estado | providers da Garagem | composição local + remoto | cache/invalidação por feature |
| Sync | inexistente por decisão de escopo | fila idempotente, retry, tombstones e conflitos definidos | worker resiliente e telemetria |
| Auth | inexistente | sessão/token em camada própria | rotação, revogação e escopo por usuário |
| Android | emulador + dispositivo, cold start/offline | testes de reconexão e migração | matriz de versões/dispositivos |

## Fontes

- Documentação do projeto: `PROJECT.md`, `docs/arquitetura.md`, `docs/modelo-de-dominio.md`.
- Drift — migrations e `MigrationStrategy`: https://drift.simonbinder.eu/migrations/ (confiança HIGH; documentação oficial consultada via Context7).
- Drift — migrations passo a passo: https://drift.simonbinder.eu/migrations/step_by_step/ (confiança HIGH; documentação oficial consultada via Context7).
- Riverpod — `AsyncNotifier` e injeção por providers: https://github.com/rrousselgit/riverpod/tree/master/website/docs (confiança HIGH; documentação oficial consultada via Context7).
- Flutter — testes de integração em dispositivo Android: https://docs.flutter.dev/testing/integration-tests (confiança HIGH; documentação oficial consultada via Context7).
