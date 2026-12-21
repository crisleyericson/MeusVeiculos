# Inventário funcional e entregas incrementais

Base: `catalogo-funcionalidades-e-requisitos.md`, `analise-app-referencia.md`, roadmaps em `.planning/`, specs OpenSpec e o código em `src/`. Data: 21/12/2026. É um documento para escolha de prioridade: **não autoriza implementação**, e não substitui o catálogo como fonte de requisitos.

## Legenda

- **Origem:** `E` essencial no catálogo · `C` complementar no catálogo · `D` descartada no catálogo · `R` vista no app de referência e nunca adotada · `A` aprovada depois (API e segurança) · `N` **sugestão nova**
- **Situação:** ✅ implementada · 🟡 parcial · ⬜ pendente
- **Cx** (complexidade): P, M, G · **Uso** (utilidade no dia a dia): Alta, Média, Baixa
- **Off** (offline): Sim, Parcial, Não
- **Pri:** P0 pré-requisito · P1 núcleo diário · P2 útil · P3 depois · — não recomendada

As estimativas de complexidade, utilidade e prioridade são uma sugestão.

## Situação em uma frase

Só a **Garagem** existe como funcionalidade de produto. Ela está pronta no código, mas hoje exige login (PO-01 em `pendencias.md`). Abastecimento, despesas, manutenção, lembretes, painel e relatórios não têm código.

## Fundação para uso diário

| ID | Funcionalidade | Origem | Situação | Dependências | Cx | Uso | Off | Pri |
|---|---|---|---|---|---|---|---|---|
| FUN-01 | Abrir e usar sem conta (modo local) | E (FUND-01) | ✅ 1.1.0 | decisão sobre dados com e sem dono | M | Alta | Sim | P0 |
| FUN-02 | Atualizar o app no Samsung sem perder dados | N | ✅ 1.1.0 | assinatura, `applicationId` | P | Alta | Sim | P0 |
| FUN-03 | Migrações de banco testadas a cada versão | E (FUND-04) | ✅ 2 → 3 | FUN-02 | P | Alta | Sim | P0 |

## Garagem e veículos

| ID | Funcionalidade | Origem | Situação | Dependências | Cx | Uso | Off | Pri |
|---|---|---|---|---|---|---|---|---|
| GAR-01 | Cadastrar vários veículos (apelido, marca, modelo, ano, placa, odômetro inicial) | E | ✅ | — | — | Alta | Sim | — |
| GAR-02 | Listar, ver detalhes, editar | E | ✅ | — | — | Alta | Sim | — |
| GAR-03 | Definir veículo principal | E (VEIC-08) | ✅ | — | — | Média | Sim | — |
| GAR-04 | Inativar e recuperar | E | ✅ | — | — | Média | Sim | — |
| GAR-05 | Odômetro atual e leituras avulsas, sem retroceder (correção explícita) | E (RF-10) | 🟡 só odômetro inicial | — | M | Alta | Sim | P1 |
| GAR-06 | Tipo de veículo e combustíveis aceitos, capacidade do tanque | E (modelo de domínio); tanque é N | ⬜ | decidir combustíveis | P | Alta | Sim | P1 |
| GAR-07 | Ano de fabricação e ano-modelo separados | E (EVOL-03) | ⬜ | migração | P | Baixa | Sim | P3 |
| GAR-08 | Busca de veículos | C (EVOL-04) | ⬜ | — | P | Baixa | Sim | P3 |
| GAR-09 | Foto do veículo | R | ⬜ | armazenamento de arquivos, backup | M | Média | Sim | P3 |
| GAR-10 | Transferir veículo para outra conta | C | ⬜ | sincronização | G | Baixa | Não | P3 |

## Abastecimentos

| ID | Funcionalidade | Origem | Situação | Dependências | Cx | Uso | Off | Pri |
|---|---|---|---|---|---|---|---|---|
| ABA-01 | Registrar abastecimento (data, odômetro, litros, valor, combustível, tanque cheio) | E (RF-02) | ⬜ | GAR-05, GAR-06 | M | Alta | Sim | P1 |
| ABA-02 | Histórico, edição e exclusão reversível | E (RN-06) | ⬜ | ABA-01 | P | Alta | Sim | P1 |
| ABA-03 | Calcular o terceiro valor (litros, preço, total) | E (RF-02) | ⬜ | ABA-01 | P | Alta | Sim | P1 |
| ABA-04 | Posto (texto ou cadastro) | E (texto) / R (cadastro) | ⬜ | ABA-01 | P | Média | Sim | P2 |
| ABA-05 | Recarga elétrica (kWh) | E (RF-03) | ⬜ | ABA-01 | M | Baixa¹ | Sim | P3 |
| ABA-06 | Mais de um combustível no mesmo abastecimento | R | ⬜ | ABA-01 | M | Baixa | Sim | — |

¹ Alta apenas se houver veículo elétrico ou híbrido plug-in.

## Consumo e autonomia

| ID | Funcionalidade | Origem | Situação | Dependências | Cx | Uso | Off | Pri |
|---|---|---|---|---|---|---|---|---|
| CON-01 | Consumo médio (km/l) entre tanques cheios | E (RN-03) | ⬜ | ABA-01 | M | Alta | Sim | P1 |
| CON-02 | Custo por km | E (RN-04) | ⬜ | ABA-01; DES-01 para custo completo | P | Alta | Sim | P1 |
| CON-03 | Autonomia estimada | N | ⬜ | CON-01, GAR-06 | P | Média | Sim | P2 |
| CON-04 | Alerta de piora de consumo | N | ⬜ | CON-01 | P | Média | Sim | P3 |

## Despesas e receitas

| ID | Funcionalidade | Origem | Situação | Dependências | Cx | Uso | Off | Pri |
|---|---|---|---|---|---|---|---|---|
| DES-01 | Registrar despesa (categoria, valor, data, observação) | E (RF-04) | ⬜ | veículo | M | Alta | Sim | P1 |
| DES-02 | Histórico, edição, filtro por categoria | E | ⬜ | DES-01 | P | Alta | Sim | P1 |
| DES-03 | Despesa recorrente | N | ⬜ | DES-01 | M | Média | Sim | P3 |
| DES-04 | Forma de pagamento e parcelas/financiamento | R | ⬜ | DES-01 | M | Média | Sim | P3 |
| DES-05 | Categorias personalizadas | R | ⬜ | DES-01 | M | Baixa | Sim | P3 |
| DES-06 | Registrar receitas (uso comercial) | C (pergunta 2 em aberto) | ⬜ | DES-01 | P | Baixa¹ | Sim | P3 |

¹ Alta apenas para motorista de aplicativo ou autônomo.

## Manutenções

| ID | Funcionalidade | Origem | Situação | Dependências | Cx | Uso | Off | Pri |
|---|---|---|---|---|---|---|---|---|
| MAN-01 | Registrar serviço (tipo, custo, data, odômetro, observação) | E (RF-05) | ⬜ | GAR-05 | M | Alta | Sim | P1 |
| MAN-02 | Histórico por veículo | E (US-05) | ⬜ | MAN-01 | P | Alta | Sim | P1 |
| MAN-03 | Marcar como preventiva ou corretiva | N | ⬜ | MAN-01 | P | Média | Sim | P2 |
| MAN-04 | Plano preventivo por km/tempo que gera lembretes | N | ⬜ | MAN-01, LEM-01 | M | Alta | Sim | P2 |
| MAN-05 | Itens do serviço, peças, oficina e garantia | N | ⬜ | MAN-01 | M | Média | Sim | P3 |
| MAN-06 | Checklist e formulários personalizáveis | C | ⬜ | — | G | Baixa | Sim | P3 |

## Lembretes e vencimentos

| ID | Funcionalidade | Origem | Situação | Dependências | Cx | Uso | Off | Pri |
|---|---|---|---|---|---|---|---|---|
| LEM-01 | Lembrete por data e/ou odômetro, concluir | E (RF-06, RN-05) | ⬜ | GAR-05 | M | Alta | Sim | P1 |
| LEM-02 | Notificação no aparelho | E (US-07; pergunta 10) | ⬜ | LEM-01; sugerido: notificação local | M | Alta | Sim | P1 |
| LEM-03 | Lembrete recorrente | E (modelo de domínio) | ⬜ | LEM-01 | P | Alta | Sim | P1 |
| LEM-04 | Prever a data pelo uso médio (km/dia) | E (`PrevisorDeVencimento`) | ⬜ | LEM-01, leituras | M | Média | Sim | P2 |

## Documentação e impostos

| ID | Funcionalidade | Origem | Situação | Dependências | Cx | Uso | Off | Pri |
|---|---|---|---|---|---|---|---|---|
| DOC-01 | IPVA, licenciamento, seguro e multa como categorias de despesa | E (categorias) | ⬜ | DES-01 | P | Alta | Sim | P1 |
| DOC-02 | Vencimentos de IPVA, licenciamento, seguro e CNH com aviso | N (usa LEM-01) | ⬜ | LEM-01, LEM-02 | P | Alta | Sim | P2 |
| DOC-03 | Anexar recibos e documentos (foto/PDF) | C (pergunta 7) | ⬜ | armazenamento, BKP-01 | M | Média | Sim | P3 |
| DOC-04 | Ler odômetro/recibo por OCR | C | ⬜ | câmera, DOC-03 | G | Baixa | Sim | P3 |

## Viagens e trajetos

| ID | Funcionalidade | Origem | Situação | Dependências | Cx | Uso | Off | Pri |
|---|---|---|---|---|---|---|---|---|
| VIA-01 | Registrar viagem manualmente (origem, destino, km, custos) | N (simplifica VIA-02) | ⬜ | GAR-05 | M | Média | Sim | P3 |
| VIA-02 | Rastrear trajeto por GPS, com paradas | C | ⬜ | permissão de localização | G | Baixa | Parcial | P3 |
| VIA-03 | Gravação/replay de viagem | D | ⬜ | — | G | Baixa | — | — |
| VIA-04 | Controle de frete e carga | R | ⬜ | — | G | Baixa | Sim | — |

## Painel e indicadores

| ID | Funcionalidade | Origem | Situação | Dependências | Cx | Uso | Off | Pri |
|---|---|---|---|---|---|---|---|---|
| DAS-01 | Resumo por veículo: gasto do mês, consumo, último abastecimento | E (RF-07) | ⬜ | ABA-01, DES-01 | M | Alta | Sim | P1 |
| DAS-02 | Próximos vencimentos na tela inicial | E | ⬜ | LEM-01 | P | Alta | Sim | P1 |
| DAS-03 | Filtro por veículo e período | E (RF-07) | ⬜ | DAS-01 | P | Média | Sim | P2 |
| DAS-04 | Widget na tela inicial do Android | C | ⬜ | DAS-01 | M | Média | Sim | P3 |

## Relatórios e gráficos

| ID | Funcionalidade | Origem | Situação | Dependências | Cx | Uso | Off | Pri |
|---|---|---|---|---|---|---|---|---|
| REL-01 | Custos por categoria, período e veículo | E | ⬜ | DES-01, ABA-01, MAN-01 | M | Média | Sim | P2 |
| REL-02 | Gráficos de consumo e preço do combustível | E (histórico) | ⬜ | ABA-01 | M | Média | Sim | P2 |
| REL-03 | Exportar CSV/PDF | C (pergunta 11) | ⬜ | REL-01 | M | Média | Sim | P3 |

## Calculadoras

| ID | Funcionalidade | Origem | Situação | Dependências | Cx | Uso | Off | Pri |
|---|---|---|---|---|---|---|---|---|
| CAL-01 | Etanol × gasolina, com fator ajustável | C (RN-08) | ⬜ | nenhuma (fator pelo consumo real exige CON-01) | P | Alta | Sim | P1 |
| CAL-02 | Custo estimado de uma viagem | N | ⬜ | nenhuma | P | Média | Sim | P2 |

## Backup e restauração

| ID | Funcionalidade | Origem | Situação | Dependências | Cx | Uso | Off | Pri |
|---|---|---|---|---|---|---|---|---|
| BKP-01 | Exportar e restaurar arquivo de backup local | C (backup manual) | ✅ 1.1.0 | formato versionado | M | Alta | Sim | P0 |
| BKP-02 | Backup automático periódico em pasta escolhida | N | ⬜ | BKP-01 | M | Alta | Sim | P2 |
| BKP-03 | Importar CSV de outro app | C | ⬜ | módulos de destino | M | Média² | Sim | P3 |
| BKP-04 | Backup criptografado do servidor | A (BACK-01–03) | 🟡 ensaiado em Staging | Production | G | Média | Não | P3 |

² Alta uma única vez, se houver histórico a migrar.

O backup automático do Android está desligado (`allowBackup=false`). Sem BKP-01, desinstalar o app ou trocar de aparelho perde os dados.

## Sincronização, conta e segurança

| ID | Funcionalidade | Origem | Situação | Dependências | Cx | Uso | Off | Pri |
|---|---|---|---|---|---|---|---|---|
| CTA-01 | Convite, login, confirmação, recuperação, sessões | E (RF-08) / A | 🟡 Development e Staging | Production | — | Baixa³ | Parcial | P3 |
| CTA-02 | Isolamento por conta e vínculo dos dados locais | A (ISOL, MIGR-01) | 🟡 | CTA-01 | M | Baixa³ | Sim | P3 |
| SYN-01 | Sincronizar dados entre aparelho e servidor | E (RF-09) / A (SYNC-01–08) | ⬜ API de veículos existe; app não envia | CTA-01, Production, IDs globais | G | Média | Parcial | P3 |
| SYN-02 | Resolver conflitos | A | ⬜ | SYN-01 | G | Baixa | Parcial | P3 |
| SYN-03 | Exportar e excluir dados da conta | A (PRIV-01) | ⬜ | política de privacidade | M | Baixa | Não | P3 |
| SEG-01 | Desbloqueio por biometria / MFA | A (só preparar) | ⬜ | decisão própria | M | Média | Sim | P3 |

³ Passa a Alta quando houver sincronização.

## Configurações

| ID | Funcionalidade | Origem | Situação | Dependências | Cx | Uso | Off | Pri |
|---|---|---|---|---|---|---|---|---|
| CFG-01 | Tela de configurações (backup, notificações, versão) | R / N | ⬜ | BKP-01 | P | Média | Sim | P2 |
| CFG-02 | Unidades e preferências de exibição | R | ⬜ | BRL/pt-BR fixos (D2) | P | Baixa | Sim | P3 |
| CFG-03 | Tema claro/escuro | R | 🟡 só escuro | — | P | Baixa | Sim | P3 |

## Demais itens do levantamento

| ID | Funcionalidade | Origem | Recomendação |
|---|---|---|---|
| OUT-01 | Compartilhar veículo com colaboradores | C, fora pelo D1 | — |
| OUT-02 | Localizar postos / Android Auto | C | P3 (exige rede) |
| OUT-03 | Preços de postos colaborativos | D | — |
| OUT-04 | Conquistas (gamificação) | D | — |
| OUT-05 | Tradução comunitária | D | — |
| OUT-06 | Assinaturas, planos de frota e anúncios | D | — |
| OUT-07 | Contatos e locais | R | — |

# Entregas incrementais

Cada entrega é instalada por cima da anterior no Samsung, com o mesmo pacote e assinatura, e funciona sem rede e sem conta.

| Entrega | Conteúdo | O que passa a funcionar no dia a dia |
|---|---|---|
| **0. Base instalável** | FUN-01, FUN-02, FUN-03 | A garagem atual volta a abrir sem login, com os veículos preservados |
| **1. Segurança dos dados** | BKP-01 (+ CFG-01 mínimo) | Guardar e recuperar os dados em um arquivo |
| **2. Abastecimento** | GAR-05, GAR-06, ABA-01–04 | Lançar no posto e consultar o histórico |
| **3. Consumo** | CON-01–03, CAL-01 | km/l, custo por km, autonomia e etanol × gasolina |
| **4. Despesas** | DES-01, DES-02, DOC-01 | Custo real do veículo, incluindo IPVA e seguro |
| **5. Manutenção** | MAN-01–03 | Histórico de serviços |
| **6. Lembretes** | LEM-01–04, DOC-02, MAN-04 | Avisos de troca de óleo e vencimentos |
| **7. Painel** | DAS-01–03 | Visão rápida ao abrir o app |
| **8. Relatórios** | REL-01–03, BKP-02 | Gráficos e exportação |
| Depois | DES-06, DOC-03, VIA, SYN, CTA em Production | Conforme necessidade |

A entrega 4 independe da 2; a 5 precisa do odômetro (GAR-05) entregue na 2. A 3 exige a 2; a 7 aproveita 2, 4 e 6. CAL-01 pode ser antecipada para qualquer ponto.

## Regras para preservar dados

1. Antes da entrega 0, copiar o banco do app instalado para o PC. O app atual é depurável, o que permite a cópia sem alterá-lo.
2. Manter o pacote `com.meusveiculos.meus_veiculos` e a mesma assinatura. O app instalado usa a chave debug deste PC: **guardar uma cópia de `debug.keystore`**. Trocar de chave exige desinstalar, o que apaga os dados.
3. Cada versão de schema tem teste de migração a partir das anteriores, e a instalação é ensaiada antes em um pacote paralelo com uma cópia dos dados.
4. Novas tabelas já nascem com identificador global, datas de criação e alteração, exclusão reversível e dono opcional, para a sincronização futura não exigir refazer os dados.
5. O formato de backup é versionado, e versões novas restauram arquivos antigos.
6. Nunca usar `adb uninstall` nem "limpar dados" no pacote principal.

## Decisões de produto aprovadas (2026-12-21)

1. Ordem: FUN-01 a FUN-03; BKP-01; GAR-05 e GAR-06; ABA-01 a ABA-04; consumo e autonomia; manutenções; despesas e impostos; lembretes; dashboard; relatórios; calculadoras; sincronização e autenticação. Esta ordem prevalece sobre a numeração da tabela acima.
2. Sem login: acesso direto à garagem, login opcional e secundário, tudo offline; veículos sem proprietário preservados, dados de contas isolados, vinculação futura possível.
3. Tipos de veículo iniciais: carro e motocicleta.
4. Combustíveis: gasolina comum, aditivada e premium, etanol, diesel comum, diesel S10 e GNV. O veículo pode ter vários compatíveis; cada abastecimento registra um só, por enquanto.
5. Cada módulo resulta em uma versão utilizável, preserva os dados, mantém a identidade visual do login e não depende de infraestrutura externa.

Pelas regras do repositório (`AGENTS.md`), cada entrega começa com uma mudança OpenSpec aprovada antes da implementação.
