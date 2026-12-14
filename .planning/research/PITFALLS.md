# Armadilhas e modos de falha — primeira entrega

**Domínio:** aplicativo Flutter Android local de garagem de veículos
**Projeto:** MeusVeiculos
**Pesquisado:** 2026-12-14
**Confiança geral:** HIGH para invariantes de domínio e persistência transacional; MEDIUM para detalhes dependentes do adaptador de armazenamento ainda não escolhido.

## Escopo e premissas

A primeira entrega é offline-first, sem login, backend ou sincronização efetiva. O armazenamento deve ficar atrás de um repositório para permitir evolução futura, mas não deve implementar prematuramente fila, conflito ou autenticação. A unidade de verdade local é a garagem do dispositivo; o app precisa continuar funcional após reinício, encerramento forçado e ausência de conectividade.

## Armadilhas críticas

### 1. Tratar a escrita local como garantida sem testar durabilidade

**O que dá errado:** a UI mostra o veículo imediatamente, mas a escrita ainda está apenas em memória, em cache ou em uma operação assíncrona não aguardada. Um encerramento forçado, falta de espaço, corrupção ou falha durante a transação faz o cadastro desaparecer ou deixa campos parcialmente gravados.

**Por que acontece:** confundir atualização otimista da tela com confirmação do armazenamento; não testar relançamento do processo; ignorar erros de I/O.

**Consequências:** perda de confiança no produto e dados impossíveis de recuperar. Em Android, o ciclo de vida pode suspender ou matar o processo sem dar oportunidade para um último salvamento.

**Prevenção:** o caso de uso deve aguardar uma operação de persistência atômica antes de declarar sucesso durável; transações devem gravar todos os campos do veículo juntos; tratar erro de escrita como estado explícito e manter os dados digitados para retry. Testar: criar/editar, matar o app, reiniciar o dispositivo, abrir novamente e confirmar os dados.

**Detecção:** testes que passam sem reinício; estado de sucesso emitido antes do `await`; repositório que mantém uma lista em memória como fonte primária; ausência de teste de armazenamento cheio/erro.

### 2. Implementar “exclusão” como remoção física

**O que dá errado:** inativar apaga a linha; não há recuperação, auditoria local nem possibilidade de reconciliar a operação no futuro.

**Por que acontece:** usar `delete` como atalho para o requisito de excluir e não modelar o ciclo de vida do veículo.

**Consequências:** quebra direta do requisito de recuperação e risco de apagar, por engano, o histórico associado. Também torna a futura sincronização ambígua: um dispositivo pode não saber que o registro foi removido em outro.

**Prevenção:** usar soft delete explícito, por exemplo `ativo`/`inativadoEm`, com consultas ativas filtrando o estado e uma área de inativos para recuperar. A operação deve ser idempotente: inativar duas vezes não cria estados novos; recuperar um ativo já recuperado também não deve duplicar. Definir o que ocorre com o veículo principal e com futuros lançamentos antes de liberar a ação.

**Detecção:** consultas sem filtro de ativo; testes que verificam apenas que o item sumiu da lista; método de recuperação que tenta recriar um ID diferente.

### 3. Permitir zero ou vários veículos principais

**O que dá errado:** dois registros ficam marcados como principais, ou a remoção do principal deixa o sistema apontando para um ID inexistente. A UI passa a escolher um veículo arbitrário.

**Por que acontece:** tratar `principal` apenas como um booleano alterado na tela, sem uma operação de domínio que preserve a invariável.

**Consequências:** navegação e módulos futuros recebem contexto incorreto; decisões de “veículo atual” ficam não determinísticas.

**Prevenção:** escolher e registrar uma invariável explícita: no máximo um principal; ao definir um veículo, desmarcar os demais na mesma transação. Não marcar automaticamente outro veículo ao inativar o principal sem requisito de produto. A primeira entrega deve decidir e testar o estado de garagem vazia e o caso de principal inativado, em vez de inventar uma UX silenciosa. Nunca permitir que um veículo inativo seja principal.

**Detecção:** teste com dois veículos e duas chamadas consecutivas de definir principal; teste de inativação do principal; ausência de constraint ou verificação equivalente no repositório.

### 4. Validar apenas a forma, não a semântica dos dados

**O que dá errado:** aceita ano impossível, odômetro negativo ou decimal quando o domínio espera valor inteiro, campos obrigatórios em branco, placa inválida ou valores com espaços/normalização inconsistente.

**Por que acontece:** validação concentrada em `TextFormField`, com regras duplicadas ou ausentes no caso de uso/repositório.

**Consequências:** dados que não podem ser editados de modo consistente e bugs futuros em filtros, relatórios e cálculos. A validação pode variar entre telas.

**Prevenção:** normalizar entrada na borda (trim, caixa e máscara apenas para apresentação), validar novamente no caso de uso e manter regras de domínio independentes da UI. Para a garagem, cobrir nome/apelido, marca, modelo, ano, odômetro inicial e placa opcional. Definir limites de ano e formato de odômetro com decisão registrada; não assumir regra de placa ou combustível que não faça parte do escopo da primeira entrega. Mensagens devem ser específicas em pt-BR.

**Detecção:** testes somente de widgets; criação pelo repositório aceitando valores inválidos; strings vazias compostas apenas por espaços; valores colados com separadores brasileiros.

### 5. Misturar BRL/pt-BR com parsing e armazenamento

**O que dá errado:** `R$ 1.234,56` é persistido como texto de apresentação, ou `1,5` é interpretado como 15; ordenação de ano/odômetro vira lexicográfica; datas mudam de dia por conversão de fuso.

**Por que acontece:** usar a string formatada como valor canônico e deixar parsing espalhado nos widgets.

**Consequências:** totais incorretos e migração futura difícil. Embora a primeira entrega tenha principalmente odômetro, o formato errado cria dívida antes de abastecimentos e despesas.

**Prevenção:** armazenar números em representação estruturada e independente de locale; usar locale apenas na entrada/apresentação. Para dinheiro futuro, preservar decimal exato ou unidade inteira definida pelo adaptador, nunca `double` como fonte de verdade. Persistir datas como instante/data semântica claramente definida; para cadastro da garagem, não converter data local desnecessariamente. Testar valores com milhares, vírgula decimal, vazio e colagem.

**Detecção:** `double.parse` aplicado diretamente ao texto pt-BR; valores formatados armazenados; testes apenas com `10.0`; comparações envolvendo `DateTime` em fusos diferentes.

### 6. Depender de callbacks de ciclo de vida para salvar

**O que dá errado:** o app espera `paused`/`inactive` para persistir alterações, mas o processo é encerrado antes do callback ou o callback não representa uma oportunidade confiável de I/O.

**Por que acontece:** assumir que Android sempre notificará o Flutter antes de matar o processo.

**Consequências:** perda intermitente, difícil de reproduzir, especialmente ao alternar apps, usar pouca memória ou encerrar pelo sistema.

**Prevenção:** salvar a cada comando mutante, com transação e `await`; lifecycle serve para pausar/reabrir recursos e disparar reconciliação de estado, não como mecanismo primário de durabilidade. Ao retornar ao foreground, recarregar ou verificar a fonte persistida para evitar estado obsoleto.

**Detecção:** lógica de salvamento apenas em `dispose`, `onPause` ou callback de rota; teste que só navega sem matar o processo.

### 7. Modelar o repositório para sincronização futura como se ela já tivesse política

**O que dá errado:** inserir campos e estados como `pendente`, inventar “última versão vence” ou criar fila remota sem decisão sobre identidade, conflitos e usuário proprietário.

**Por que acontece:** tentar “deixar pronto para nuvem” adicionando infraestrutura especulativa à primeira entrega.

**Consequências:** complexidade, estados impossíveis e contrato local que depois bloqueia migração. Conflitos entre dois dispositivos continuam sem política definida no projeto.

**Prevenção:** nesta entrega, usar uma interface de repositório estável e IDs persistentes; manter a implementação local simples. Não declarar sincronizado o que não é enviado. Documentar pontos de extensão: identidade do registro, timestamps de criação/alteração, soft delete e versão de schema. Adiar fila, idempotência de rede, resolução de conflito e autenticação para uma fase autorizada.

**Detecção:** código de UI verificando status de sincronização sem servidor; payloads remotos dentro da entidade local; regra de conflito codificada sem decisão registrada.

## Armadilhas moderadas

### 8. Migração de schema sem versão e sem teste de dados existentes

Versionar o schema desde o primeiro banco local. Toda mudança deve ter migração determinística e teste partindo de uma versão anterior; nunca apagar o banco como “solução” durante desenvolvimento sem distinguir reset de migração real. Preservar IDs e o estado de inativação.

### 9. Concorrência de comandos produzindo estado perdido

Dois salvamentos rápidos podem terminar fora de ordem. Serializar operações mutantes por repositório ou usar transações/versões, e atualizar a UI a partir do resultado persistido. Testar duplo toque, edição seguida de inativação e duas definições de principal.

### 10. Estado de erro confundido com lista vazia

Falha de leitura não pode aparecer como “Você ainda não tem veículos”. Separar carregando, sucesso vazio, sucesso com dados e erro; oferecer retry sem apagar o rascunho do formulário.

### 11. Recuperação com dados relacionados sem contrato

Mesmo sem módulos de abastecimento na primeira entrega, o soft delete deve preservar o ID e não remover dados futuros. Recuperar deve reativar o mesmo agregado, não recriar um veículo. Definir em fase posterior como histórico relacionado será exibido.

### 12. Testar somente o caminho feliz do Android

Validar dispositivo/emulador em Android com rotação quando aplicável, background/foreground, encerramento forçado, armazenamento persistido, locale pt-BR e telas pequenas. Incluir testes de unidade para invariantes e testes de integração para reinício e recuperação; widget tests sozinhos não comprovam durabilidade.

## O que não construir na primeira entrega

- Não adicionar backend, login, sincronização, fila de operações ou resolução de conflitos.
- Não criar entidades de categorias, compartilhamento, auditoria remota ou eventos de domínio sem caso de uso da garagem.
- Não usar exportação/importação como substituto de persistência confiável.
- Não apagar fisicamente veículos para simplificar a UI.
- Não introduzir abstração de múltiplos países/moedas antes de a regra BRL/pt-BR estar correta.

## Avisos por fase

| Tema | Falha provável | Mitigação obrigatória |
|---|---|---|
| Fundação local | escolher adaptador sem definir contrato de durabilidade | testar reinício/kill e documentar migração; manter repositório atrás de interface |
| Cadastro/edição | validar só no widget e aceitar dados inconsistentes | validação de domínio + mensagens pt-BR + testes de limites |
| Principal | booleanos sem invariantes transacionais | caso de uso único para definir principal; no máximo um; ativo apenas |
| Inativação/recuperação | remoção física ou recriação do ID | soft delete, tela de inativos, recuperação idempotente |
| Android lifecycle | salvar em callback tardio | persistir em cada mutação aguardada; lifecycle apenas como complemento |
| Preparação para sync | política de conflito inventada | adiar sync; registrar decisões pendentes e preservar identidade/versão |
| Evolução de schema | resetar banco ou perder dados na migração | schema versionado, migrações testadas e backup/exportação somente quando priorizado |

## Fontes

- Projeto e escopo local: `.planning/PROJECT.md` (requisitos, restrições e decisões da primeira entrega).
- `docs/arquitetura.md` (separação UI/lógica/dados, repositório, offline-first futuro e limites de sincronização).
- `docs/modelo-de-dominio.md` (Veiculo como agregado, `Ativo`, `VeiculoId` e relações por identificador).
- `docs/catalogo-funcionalidades-e-requisitos.md` (RN-01, RN-02, RN-06, RN-07, RN-09, RNF-03, RNF-04 e RNF-10).
- `docs/convencoes.md` (PT-BR, identificadores sem acentuação e mensagens de validação).
- Flutter, “AppLifecycleListener”: https://api.flutter.dev/flutter/widgets/AppLifecycleListener-class.html (referência oficial para observar lifecycle; não usar callback como garantia de persistência).
- Flutter, “RestorationMixin”: https://api.flutter.dev/flutter/widgets/RestorationMixin-mixin.html (referência oficial para distinguir restauração de estado de persistência de domínio).
- Android Developers, “Save UI states”: https://developer.android.com/topic/libraries/architecture/saving-states (referência oficial sobre estado de UI versus armazenamento durável de dados da aplicação).

## Lacunas para pesquisa específica posterior

1. Escolher o adaptador local (SQLite/Isar/Hive/alternativa) e confirmar garantias de transação, migração, isolamento e suporte Android na versão Flutter adotada.
2. Definir limites funcionais de ano, formato de placa e precisão do odômetro; são decisões de produto, não devem ser inferidas da tecnologia.
3. Definir a política para inativar o veículo principal quando o produto tiver múltiplos módulos e dados relacionados.
4. Quando sincronização for autorizada, decidir identidade global, tombstones, versões, idempotência e resolução de conflitos antes de adicionar estados de rede ao domínio.
