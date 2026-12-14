# Feature Landscape

**Domain:** módulo Garagem local para aplicativo Android pessoal de veículos no Brasil
**Researched:** 2026-12-14
**Scope:** primeira entrega offline, sem autenticação, backend ou sincronização

## Contexto e decisão de escopo

A Garagem não deve tentar antecipar os módulos de abastecimento, despesas, manutenção ou conta de usuário. Seu valor v1 é permitir que a pessoa reconheça e organize seus veículos localmente, com persistência confiável e uma escolha clara de veículo principal. O recorte é CRUD local com inativação reversível e estado vazio orientado.

## Table Stakes

| Feature | Why Expected | Complexity | Notes |
|---|---|---:|---|
| Cadastro de veículo | É o ponto de entrada do produto; sem um veículo não há contexto para os módulos futuros | Médio | Campos obrigatórios: nome/apelido, marca, modelo, ano e odômetro inicial. Placa é opcional conforme PROJECT.md. |
| Lista de veículos ativos | Permite confirmar rapidamente o que está cadastrado e escolher um veículo | Baixa | Exibir somente ativos na lista principal; ordenar de forma estável e compreensível. |
| Resumo rápido por veículo | Reduz a necessidade de abrir detalhes para identificar um carro | Baixa | Mostrar apelido/nome, marca/modelo, ano, placa quando informada e odômetro atual/inicial conforme os dados disponíveis. Não inventar métricas de custo ou manutenção nesta fase. |
| Visualização de detalhes | Dá confiança de que os dados persistidos estão corretos | Baixa | Deve permitir revisar todos os campos cadastrados e distinguir placa não informada. |
| Edição do veículo | Dados de identificação e odômetro podem ser cadastrados incorretamente ou mudar | Médio | Reutilizar validações do cadastro; preservar identidade local do registro. Mudanças de odômetro devem ser tratadas explicitamente para não criar regra futura implícita. |
| Definir veículo principal | Usuário precisa de um contexto padrão para evoluções da aplicação e para reduzir seleção repetitiva | Médio | No máximo um principal por garagem. Se o principal for inativado, a UI deve deixar a garagem sem principal ou promover outro somente mediante regra definida; v1 deve escolher e documentar uma política consistente. |
| Inativação (soft delete) | Evita perda irreversível e preserva dados para recuperação futura | Médio | Remover da lista ativa sem apagar fisicamente. A operação deve pedir confirmação, pois altera a visibilidade do veículo. |
| Recuperação de veículo inativo | Completa o fluxo reversível e evita abandono de dados | Médio | Tela/ação de inativos deve listar registros recuperáveis e permitir restaurar. Ao restaurar, manter dados originais e respeitar a unicidade do veículo principal. |
| Persistência local offline | É a promessa central da primeira entrega; o app deve funcionar sem conexão | Médio | Salvar antes de sair do fluxo e reabrir mantendo os dados. Nenhum estado da garagem deve depender de rede. |
| Estado vazio orientado | Primeiro uso sem veículos precisa conduzir à ação principal | Baixa | Mensagem em PT-BR, explicação curta e CTA claro para cadastrar o primeiro veículo. Não inserir dados de exemplo. |
| Validação de campos e feedback de erro | Evita registros incompletos e aumenta confiança em telas móveis | Baixa | Mensagens em PT-BR; ano e odômetro devem aceitar somente valores válidos; placa, quando preenchida, deve ser normalizada sem tornar o campo obrigatório. |

## Useful v1 Features

São úteis para completar a experiência da Garagem, mas não devem expandir o domínio nem bloquear a primeira validação.

| Feature | Value Proposition | Complexity | Recommendation |
|---|---|---:|---|
| Busca/filtro local de veículos | Ajuda quando a garagem tiver vários veículos | Baixa | Incluir apenas se a lista já estiver sendo desenhada para múltiplos veículos; não é necessário para uma garagem pequena. |
| Ordenação explícita | Torna a lista previsível (principal primeiro, depois nome) | Baixa | Recomendada. Usar uma regra simples e estável, sem preferências configuráveis. |
| Acesso claro a veículos inativos | Torna a recuperação descobrível | Baixa | Recomendada; pode ser uma seção secundária ou ação no menu, sem misturar inativos à lista ativa. |
| Confirmação e feedback pós-salvamento | Mostra que o dado foi persistido localmente | Baixa | Recomendada. Usar feedback breve e estado atualizado, não uma simulação de sincronização. |
| Indicador de principal na lista e nos detalhes | Evita ambiguidade sobre o contexto atual | Baixa | Recomendada, com texto/ícone acessível e não apenas cor. |
| Duplicação preventiva de identificação | Reduz cadastros acidentais do mesmo veículo | Baixa/Média | Recomendada como aviso não bloqueante quando placa ou combinação identificadora coincidir; não bloquear sem regra de negócio definida. |
| Formatação brasileira de ano e odômetro | Diminui erros de entrada no Android | Baixa | Recomendada. Aplicar pt-BR à apresentação, mas guardar valores em representação adequada ao domínio. |
| Acessibilidade básica | Permite uso por mais pessoas e reduz erros de toque | Baixa | Recomendada desde o início: rótulos semânticos, foco de formulário, contraste e alvos de toque adequados. |

## Diferenciadores

Não são necessários para validar o módulo e não devem entrar na primeira entrega sem nova decisão de produto.

| Feature | Value Proposition | Complexity | Decision |
|---|---|---:|---|
| Foto do veículo | Reconhecimento visual rápido | Média | Adiar: introduz armazenamento de mídia, permissões, backup e política de privacidade. |
| Anexos de documentos/recibos | Reúne documentação no cadastro | Alta | Adiar: está explicitamente pendente no catálogo e não é necessária para o CRUD local. |
| Importação/exportação | Migração e backup manual | Média/Alta | Fora da primeira entrega; catálogo trata como complementar e PROJECT.md exclui. |
| Compartilhamento familiar | Uso colaborativo | Alta | Não construir: uso inicial é pessoal e compartilhamento está fora do escopo. |
| Estatísticas de custo, consumo ou manutenção | Valor analítico | Média/Alta | Adiar para os módulos de abastecimento, finanças, manutenção e dashboard. |
| Integração com placa/RENAVAM ou consulta externa | Menos digitação | Alta/Incerta | Adiar: exigiria rede, fonte externa, privacidade e decisões de integração. |

## Anti-Features

| Anti-Feature | Why Avoid | What to Do Instead |
|---|---|---|
| Login ou criação de conta obrigatórios | Contradiz a validação local e adiciona dependência de rede | Iniciar diretamente na garagem local. |
| Backend, sincronização ou fila de rede | Não agrega valor ao CRUD v1 e abre decisões de identidade/conflito | Isolar persistência atrás de repositório, sem implementar nuvem. |
| Exclusão física | Perde dados e impede recuperação | Soft delete com fluxo explícito de restauração. |
| Dados de exemplo no primeiro acesso | Confunde o estado real da garagem e mascara o fluxo vazio | Exibir estado vazio orientado para o primeiro cadastro. |
| Cadastro de abastecimento, despesa ou manutenção dentro da Garagem | Mistura responsabilidades e antecipa módulos posteriores | Manter a Garagem focada em identidade e seleção de veículos. |
| Campos obrigatórios excessivos (placa, combustível, foto, RENAVAM) | Aumenta atrito sem ser necessário para reconhecer o veículo | Exigir apenas os campos definidos no escopo; placa permanece opcional. |
| Personalização de ordenação, temas ou regras avançadas | Cria preferências persistentes e complexidade sem evidência de necessidade | Adotar ordenação simples e consistente. |
| Suporte multiusuário/frota | Não corresponde ao público inicial | Manter um proprietário local implícito; revisitar apenas com nova decisão. |

## Feature Dependencies

```text
Persistência local/repositório → cadastro → lista/detalhes → edição
Cadastro + persistência → veículo principal
Cadastro + persistência → soft delete → lista de inativos → recuperação
Nenhum veículo → estado vazio orientado → cadastro
Validação de campos → cadastro e edição
```

## MVP Recommendation

Priorizar:

1. Persistência local confiável e repositório isolado da UI.
2. Cadastro e edição com os campos definidos: nome/apelido, marca, modelo, ano, odômetro inicial e placa opcional.
3. Lista, detalhes e resumo rápido de veículos ativos.
4. Definição e indicação de um único veículo principal.
5. Soft delete com confirmação, lista de inativos e recuperação.
6. Estado vazio em PT-BR com CTA para o primeiro cadastro.
7. Validação, feedback de salvamento e acessibilidade básica no Android.

Deferir: foto, anexos, importação/exportação, compartilhamento, integrações externas, métricas de custo/consumo e qualquer sincronização. Busca pode ser adicionada somente se a implementação da lista já justificar suporte a uma quantidade maior de veículos.

## Critérios de qualidade específicos

- Reabrir o aplicativo sem internet preserva e exibe os veículos salvos.
- O veículo principal é visualmente identificável e a regra de unicidade é mantida.
- Inativar remove o veículo da lista ativa sem apagar seus dados; restaurar o recoloca na lista.
- O estado vazio aparece apenas quando não há veículos ativos e oferece uma ação evidente.
- Todas as mensagens e rótulos estão em português brasileiro; nenhuma funcionalidade depende de autenticação ou rede.

## Sources

- `D:\Projetos\MeusVeiculos\.planning\PROJECT.md` — escopo ativo, restrições e exclusões da primeira entrega.
- `D:\Projetos\MeusVeiculos\docs\catalogo-funcionalidades-e-requisitos.md` — catálogo oficial, RF-01, RN-01 e roadmap do módulo Garagem.
