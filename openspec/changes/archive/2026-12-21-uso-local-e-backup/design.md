# Design

## Diagnóstico (21/12/2026)

| Item | Situação |
|---|---|
| App instalado `com.meusveiculos.meus_veiculos` | `1.0.0+1`, debug, depurável, schema 2, sem telas de conta |
| `main` | schema 3; sem sessão mostra boas-vindas; expirada mostra bloqueio |
| Builds | `debug` usa `.debug`; `release` exige keystore inexistente: nada atualiza o app instalado |
| Dados | só a tabela `veiculos`; `allowBackup=false` |

## Decisões

### D1. Composição da tela inicial
Com identidade validada: área da conta (sem mudança). Em qualquer outro estado, inclusive sessão expirada ou falha ao ler a sessão: garagem local, escopo `issuer` e `subject` nulos. Sessão expirada vira um aviso na garagem local. O isolamento continua no repositório, não na navegação.

### D2. Login opcional
Ícone "Conta" na garagem local, que abre a tela de boas-vindas atual (identidade visual preservada). Aparece somente quando o ambiente permite autenticação. O build `pessoal` não tem configuração de Production, então não mostra o ícone.

### D3. Build `pessoal`
`initWith(debug)` com `isDebuggable = false`: o Flutter compila em modo release; sem redução R8, não depurável, sem permissão `INTERNET` (o manifesto `main` não a declara), assinado com a chave debug, sem sufixo, entrada `lib/main.dart`.
Alternativas: continuar em debug (lento e expõe o banco por `run-as`); criar keystore de release agora (troca de assinatura exige desinstalar).
Consequência: depois da atualização não há mais `run-as`; a saída dos dados passa a ser o backup.

### D4. Migração
Sem schema novo. O caminho 2 → 3 já existe e é transacional; passa a ter teste com o DDL do app instalado e dados em todas as colunas.

### D5. Formato do backup
JSON UTF-8: `formato` = `meusveiculos-backup`, `versao` = 1, `geradoEm`, `veiculos` (todos os campos, inclusive inativos; datas em segundos, como no banco). Não leva `issuer` nem `subject`: o arquivo é restaurado no escopo aberto.
Alternativa rejeitada: copiar o arquivo SQLite (leva dados de outras contas e prende o formato ao schema).

### D6. Restauração
Valida o arquivo inteiro antes de gravar, mostra o resumo e grava em uma transação. Nunca apaga. Por padrão só adiciona o que falta; substituir os já existentes é opção explícita. Não altera registro de outro escopo, não cria placa repetida nem segundo principal.

### D7. Arquivos
Canal nativo `meusveiculos/arquivos` sobre o seletor do Android (`ACTION_CREATE_DOCUMENT` e `ACTION_OPEN_DOCUMENT`), sem permissão de armazenamento, atrás de uma interface para os testes. Alternativas descartadas após tentativa: `file_picker` 11 não compila com `builtInKotlin=false` no AGP 9 e a 12+ conflita com `flutter_secure_storage` 9; `file_selector` não salva arquivo no Android. Nenhuma dependência nova.

## Segurança

Exportação e restauração só alcançam o escopo aberto. Erros não exibem caminho, SQL nem conteúdo. Arquivo limitado a 5 MB. Backup sem cifra, com aviso na tela; cifrar exigiria definir senha e recuperação, o que fica para decisão futura.

## Plano de preservação e retorno

Ver `plano-preservacao.md`. Nada é instalado no app original sem aprovação.
