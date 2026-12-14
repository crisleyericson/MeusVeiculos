# Modelo de domínio

> O produto será entregue completo por módulos, em incrementos com integração contínua. A tecnologia de persistência planejada é PostgreSQL, mas sua exclusividade permanece pendente de decisão (D4); o modelo de domínio não pressupõe essa exclusividade.

> Proposta de domínio para o novo produto, em português sem acentuação (ver `docs/convencoes.md`). **Não é uma cópia** do modelo de dados do aplicativo de referência: das ~55 entidades observadas em `docs/analise-app-referencia.md`, só as que sustentam uma funcionalidade classificada como Essencial ou Complementar em `docs/catalogo-funcionalidades-e-requisitos.md` viraram entidade aqui. O restante foi avaliado e descartado por YAGNI — não existe entidade "porque o app de referência tinha".

## 1. Bounded contexts

| Contexto | Responsabilidade | Funcionalidades que atende |
|---|---|---|
| **Veiculos** | Identidade e dados cadastrais do veículo; odômetro de referência. | RF-01 |
| **Abastecimento** | Registro de abastecimentos e cálculo de consumo/custo de combustível. | RF-02, RF-03 |
| **Financeiro** | Despesas, serviços de manutenção e consolidação de custo. | RF-04, RF-05, RF-07 |
| **Lembretes** | Agendamento e previsão de vencimento (data/odômetro) e notificação. | RF-06 |
| **Conta** | Identidade do usuário, autenticação e acesso a veículos. | RF-08 |
| **Sincronizacao** | Fila offline e reconciliação de alterações entre dispositivo e servidor. | RF-09 |

Contextos complementares (não implementados no MVP, mapeados para quando priorizados): **Colaboracao** (compartilhamento/transferência de veículo), **Percurso** (rotas/GPS), **ComparadorCombustivel** (flex-fuel).

Cada contexto é um módulo com fronteira própria de modelo; comunicação entre contextos acontece por identificador (ex.: `VeiculoId`) ou evento de domínio, nunca por referência direta a entidade de outro contexto — evita o acoplamento observado na análise (onde DTOs como `LembretePrevisaoDTO` referenciavam `VeiculoDTO`, `LembreteDTO` e `ConfiguracaoDTO` diretamente). A ordem, as dependências, as decisões bloqueadoras e os critérios de conclusão dos módulos estão exclusivamente em `docs/catalogo-funcionalidades-e-requisitos.md`, seção 8.

## 2. Entidades e Value Objects por contexto

### 2.1 Contexto Veiculos

- **Entidade `Veiculo`** (agregado raiz): `VeiculoId`, `UsuarioId` (dono), `Placa` (VO), `Marca`, `Modelo`, `AnoFabricacao`, `AnoModelo`, `TipoCombustivel` (enum: Gasolina/Etanol/Flex/Diesel/Eletrico/GNV — a confirmar com o usuário quais são necessários), `OdometroAtual`, `Ativo` (bool, soft delete), `CriadoEm`, `AtualizadoEm`.
- **Value Object `Placa`**: valida formato (Mercosul ou antigo), evita placa vazia/duplicada por usuário.
- **Value Object `Odometro`**: inteiro não negativo; encapsula a regra RN-02 (não retroceder sem correção explícita).

**Avaliação crítica:** o app de referência tinha `MarcaDTO`, `TipoVeiculoDTO` como entidades próprias (tabelas de referência). Decisão: tratar como enum/tabela de apoio simples no MVP, não como agregado — não há caso de uso que justifique gerenciá-los como entidades rizadas (sem CRUD de "tipo de veículo" pelo usuário final na v1). Reavaliar se o produto precisar de lista aberta/customizável pelo usuário.

### 2.2 Contexto Abastecimento

- **Entidade `Abastecimento`** (agregado raiz): `AbastecimentoId`, `VeiculoId`, `Data`, `Odometro`, `Litros` (VO `Volume`), `ValorTotal` (VO `Dinheiro`), `ValorPorLitro` (derivado ou informado — decisão de UX pendente), `TipoCombustivel`, `TanqueCheio` (bool — necessário para RN-03 calcular consumo só entre tanques cheios), `Posto` (texto livre ou referência opcional), `Observacao`.
- **Value Object `Dinheiro`**: valor decimal + moeda (RNF-04); nunca `double`. No MVP a moeda é sempre BRL (decisão D2 — mercado inicial Brasil); o campo moeda existe só para não travar extensão futura, sem seleção pelo usuário nem conversão.
- **Value Object `Volume`**: litros, decimal, não negativo.
- **Serviço de domínio `CalculadoraDeConsumo`**: dado o histórico de abastecimentos com `TanqueCheio = true` de um veículo, calcula consumo médio (RN-03) e custo por km (RN-04). Implementado como serviço de domínio (não método da entidade) porque depende de uma coleção ordenada de registros, não só do próprio objeto.

**Avaliação crítica:** o app de referência permite até 3 referências de combustível no mesmo abastecimento (achado confirmado em `AbastecimentoDTO`, provavelmente para o comparador flex). No MVP, `Abastecimento` tem **um** `TipoCombustivel` por registro; o comparador flex (RN-08, complementar) é um cálculo derivado sobre o histórico, não um campo do abastecimento — mais simples e mais fácil de testar isoladamente.

### 2.3 Contexto Financeiro

- **Entidade `Despesa`** (agregado raiz): `DespesaId`, `VeiculoId`, `CategoriaDespesa` (enum ou tabela de apoio: Seguro/IPVA/Estacionamento/Multa/Pedagio/Outros), `Valor` (VO `Dinheiro`), `Data`, `Observacao`.
- **Entidade `Servico`** (agregado raiz): `ServicoId`, `VeiculoId`, `TipoServico` (enum/tabela de apoio: TrocaDeOleo/Revisao/Pneu/Freio/Outros), `Custo` (VO `Dinheiro`), `Data`, `Odometro`, `Observacao`.
- **Serviço de domínio `ConsolidadorDeCusto`**: soma despesas + abastecimentos + serviços de um veículo em um período, para o dashboard (RF-07, RN-04).

**Avaliação crítica:** o app de referência modela `TipoDespesaDTO`/`TipoServicoDTO` como tabelas de referência próprias com relação N:N (`DespesaTipoDespesaDTO`, `ServicoTipoServicoDTO`). Decisão: usar enum fechado no MVP (mais simples, sem tela de CRUD de categorias); reavaliar como tabela configurável só se o usuário pedir categorias customizadas.

### 2.4 Contexto Lembretes

- **Entidade `Lembrete`** (agregado raiz): `LembreteId`, `VeiculoId`, `Descricao`, `DataAlvo` (opcional), `OdometroAlvo` (opcional — pelo menos um dos dois é obrigatório), `Recorrente` (bool), `Concluido` (bool), `NotificadoEm` (timestamp opcional).
- **Serviço de domínio `PrevisorDeVencimento`**: estima a data prevista de um lembrete por odômetro, a partir da média de uso recente do veículo (km/dia). Corresponde ao papel que `LembretePrevisaoDTO` cumpria no app de referência (achado confirmado: ele compunha `Lembrete` + `Veiculo` + `Configuracao`) — aqui modelado como serviço de domínio que lê essas três fontes, não como uma entidade persistida à parte, evitando duplicar estado derivado.

### 2.5 Contexto Conta

- **Entidade `Usuario`** (agregado raiz): `UsuarioId`, `Email` (VO, único), `NomeExibicao`, `SenhaHash` (nunca a senha em texto), `CriadoEm`.

**Decisão confirmada (D1 — utilização pessoal; ver `docs/catalogo-funcionalidades-e-requisitos.md`, seção 7.1):** não há entidade de acesso compartilhado no MVP. A posse do veículo é só o campo `Veiculo.UsuarioId` (seção 2.1) — um usuário, dono direto de seus veículos, sem papéis, convites ou permissões entre proprietários. A entidade `AcessoVeiculo`/`Colaborador` prevista aqui foi removida por YAGNI e está registrada como descartada do MVP na seção 6.

### 2.6 Contexto Sincronizacao

- **Entidade `OperacaoPendente`**: `OperacaoId`, `UsuarioId`, `TipoEntidade`, `EntidadeId`, `Payload`, `CriadoEm`, `TentativasDeEnvio`. Representa uma alteração local ainda não confirmada pelo servidor (RF-09, RNF-06 — idempotente via `OperacaoId`).

**Decisão confirmada (D3 — offline essencial):** `TipoEntidade` cobre as cinco entidades essenciais do MVP (`Veiculo`, `Abastecimento`, `Despesa`, `Servico`, `Lembrete`) — offline não é um subconjunto restrito, é a regra para toda operação essencial (RF-09, RN-09 em `docs/catalogo-funcionalidades-e-requisitos.md`). A política de resolução de conflito (qual versão prevalece em edição concorrente) **não foi decidida** e está registrada como pendente em `docs/catalogo-funcionalidades-e-requisitos.md`, seção 7.2 — não presumida aqui.

## 3. Relacionamentos entre agregados (por identificador, não por referência de objeto)

```
Usuario 1 --- N Veiculo
Veiculo 1 --- N Abastecimento
Veiculo 1 --- N Despesa
Veiculo 1 --- N Servico
Veiculo 1 --- N Lembrete
Usuario 1 --- N OperacaoPendente
```

## 4. Casos de uso (aplicação, não domínio puro)

- `RegistrarVeiculo`, `AtualizarVeiculo`, `InativarVeiculo`
- `RegistrarAbastecimento`, `ObterConsumoMedio`, `ObterCustoPorKm`
- `RegistrarDespesa`, `RegistrarServico`
- `CriarLembrete`, `ConcluirLembrete`, `ListarLembretesPendentes`
- `ObterPainelDoVeiculo` (consolida RF-07)
- `AutenticarUsuario`, `RegistrarUsuario`
- `EnfileirarOperacaoLocal`, `SincronizarOperacoesPendentes`

Cada caso de uso é uma classe/handler único em `Application`, dependendo só de abstrações do domínio (porta/adaptador), conforme Clean Architecture (ver `docs/arquitetura.md`).

## 5. Eventos de domínio

Usados apenas onde há efeito colateral observável que precisa desacoplar do fluxo principal — não criados especulativamente (YAGNI):

- **`AbastecimentoRegistrado`** → dispara recálculo de consumo médio do veículo (pode ser síncrono no MVP; evento só se o recálculo virar assíncrono por custo).
- **`LembreteVencido`** → dispara envio de notificação (RF-06/RF-07).
- **`OperacaoSincronizada`** → remove `OperacaoPendente` da fila local.

Nenhum outro evento foi criado neste momento. Novos eventos entram só quando uma funcionalidade complementar (seção 1.2 do catálogo) for priorizada e exigir desacoplamento real.

## 6. O que foi deliberadamente deixado de fora

Para registro explícito de que a omissão foi avaliada, não esquecida:

- **Entidade de acesso compartilhado (`AcessoVeiculo`, papéis Proprietário/Colaborador)** — removida do MVP por decisão de produto confirmada (D1 — utilização pessoal, sem compartilhamento/convites/permissões entre proprietários; ver `docs/catalogo-funcionalidades-e-requisitos.md`, seção 7.1). `Veiculo.UsuarioId` já identifica o proprietário único. Se compartilhamento for priorizado no futuro, reintroduzir essa entidade nesse momento, não antes.
- **Gamificação, tradução comunitária, preços crowdsourced** — sem entidade de domínio; descartados no catálogo (seção 1.3), não modelados.
- **Percurso/trajeto GPS** — sem entidade no MVP; se priorizado, propõe-se `Percurso` (agregado) com `PontoDeTrajeto` (VO, lista ordenada), sem replicar os 18–23 campos observados em `PercursoDTO`/`PercursoTrajetoDTO` sem necessidade confirmada.
- **Tabelas de referência customizáveis pelo usuário** (`TabelaDTO`, `TipoCampoDTO`, `FormularioDTO`/`ChecklistDTO` do app de referência) — nenhum caso de uso do catálogo atual exige formulário dinâmico; modelar isso agora seria abstração sem justificativa concreta (proibido pelo guia do projeto).
