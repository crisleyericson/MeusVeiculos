# Convenções de nomenclatura e código

## 1. Idioma

Todo o aplicativo — interface, menus, botões, formulários, validações, mensagens, notificações, relatórios, documentação, código-fonte, testes e banco de dados — é em **português brasileiro**.

Exceção única: nomes oficiais de tecnologias e bibliotecas são preservados como são (ex.: `ASP.NET Core`, `PostgreSQL`, `Flutter`, `EF Core`).

## 2. Identificadores de código e banco

Português **sem acentuação**. Sem abreviações desnecessárias.

| Tipo | Exemplo |
|---|---|
| Entidade/classe | `Veiculo`, `Abastecimento`, `Lembrete` |
| Caso de uso/método | `RegistrarAbastecimento`, `ObterConsumoMedio` |
| Variável/campo | `quilometragemAtual`, `valorTotal`, `dataAbastecimento` |
| Coluna de banco | `data_abastecimento`, `valor_total`, `odometro` |
| Tabela | `veiculos`, `abastecimentos`, `despesas` |

Convertendo acentuação: `á/â/ã/à`→`a`, `é/ê`→`e`, `í`→`i`, `ó/ô/õ`→`o`, `ú`→`u`, `ç`→`c`. Nunca usar `ç`/acentos em identificador; pode usar normalmente em texto de UI/mensagem/log exibido ao usuário.

## 3. Convenção de casing

- **C#**: `PascalCase` para classes/métodos/propriedades públicas, `camelCase` para variáveis locais e parâmetros, `_camelCase` para campos privados.
- **Banco (PostgreSQL)**: `snake_case` para tabelas e colunas, sempre no singular para nomes de entidade e plural para tabela (`veiculo` é o conceito, `veiculos` é a tabela).
- **Dart/Flutter**: `PascalCase` para classes/widgets, `camelCase` para métodos/variáveis, nomes de arquivo em `snake_case`.
- **Rotas de API**: `kebab-case`/minúsculas, em português, no plural para coleções (`/v1/veiculos`, `/v1/abastecimentos`) — decisão registrada em `docs/arquitetura.md`, seção 4.

## 4. Mensagens e validações

Mensagens de erro e validação exibidas ao usuário são sempre em português, claras e específicas (ex.: "O odômetro informado é menor que o último registrado para este veículo." em vez de um código genérico).

## 5. Testes

Nomes de teste descrevem o comportamento em português, ex.:

```csharp
[Fact]
public void DeveCalcularConsumoMedioEntreDoisAbastecimentosComTanqueCheio() { ... }

[Fact]
public void NaoDeveAceitarOdometroMenorQueOUltimoRegistrado() { ... }
```

## 6. Entrega e integração

O produto é entregue completo por módulos, em incrementos integrados continuamente. A divisão incremental organiza o trabalho e não reduz o escopo final do produto. A ordem, as dependências, as decisões bloqueadoras e os critérios de conclusão dos módulos estão exclusivamente em `docs/catalogo-funcionalidades-e-requisitos.md`, seção 8.

## 7. Commits e documentação

Mensagens de commit e documentação técnica em português. Identificadores de branch podem usar o padrão técnico usual (ex.: `feature/registrar-abastecimento`), priorizando clareza sobre purismo de idioma quando a ferramenta de versionamento não suporta acentuação de forma confiável — sem acentos, igual às demais convenções.
