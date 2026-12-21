# Análise do aplicativo de referência (Drivvo)

> Análise estática, somente leitura, feita com REA (provider JADX). Usada só como pesquisa funcional para o novo produto — ver `docs/catalogo-funcionalidades-e-requisitos.md` para a avaliação crítica (o que entra, o que não entra) e `docs/modelo-de-dominio.md`/`docs/arquitetura.md` para o desenho independente. Nenhum código, asset, texto ou identidade visual do app analisado foi ou será reproduzido no novo produto. Toda afirmação abaixo é classificada como **FATO** (observado diretamente), **INFERÊNCIA** (deduzido de evidência) ou **NÃO DETERMINADO** (não confirmável pela via disponível) — nada foi inventado.

## 1. Identidade dos artefatos analisados

A análise foi feita sobre dois artefatos distintos. **Não presumir que são a mesma build**: possuem hashes e tamanhos diferentes.

### Artefato 1 — analisado sem JADX (histórico, mantido para rastreabilidade)

> **Correção (21/12/2026):** este arquivo (`drivvo.apk`, SHA-256 `c4a3ae2e…`) é, na verdade, o **Aptoide** (`cm.aptoide.pt` 10.0.4), confirmado com JADX. Não é o Drivvo; as conclusões do Artefato 2 não dependem dele.

- Arquivo: `<artefato-local>/drivvo.apk`
- SHA-256: `c4a3ae2e8433dac48a6a2ca8cac8fce7f6c37d158e07c75c430b0330576472a1`
- Tamanho: 23.247.402 bytes
- Evidências principais: `ev_6947fdde8719e212ffa997c049e81bff56ce9c261fc25be65da3a57bbc21ef40`, `ev_20bcf141f2246c556d77a2f1cdc8befd88e1a5c9cf1672c92f3d1a62e511021d`, `ev_5429e7ddf13705af81c0959fc96473c611025c6c7941eb1d7ab9e569f4`
- **FATO:** 1 manifesto, `resources.arsc`, 4 DEX, bibliotecas nativas arm64-v8a/armeabi-v7a/x86/x86_64, JavaScript empacotado. 1.128 nós, 1.272 ocorrências, 1.271 relações. Assinatura declarada APK Signature Scheme v2 com 1 certificado; não verificada criptograficamente.
- **NÃO DETERMINADO (nesta build):** funcionalidades, telas, classes, permissões — JADX não estava configurado (`REA_JADX_MCP_JAR` ausente) no momento da análise.

### Artefato 2 — analisado com JADX habilitado (fonte atual e autoritativa)

- Arquivo fornecido: `<artefato-local>/Drivvo.apks` (APK Set/bundle, container ZIP). SHA-256 `38345f85f9e0f2d9b6412f8ef0b5f957201343d44aaea6e30e6a82b851aae1e8`, 21.572.168 bytes, 35 ocorrências (base + splits de densidade/ABI).
- Membro analisado: `base.apk`. SHA-256 `9fbc67c313d26657a967c0436da3f748f4a59a6b96650468449f9b3aa9b1bff6`, 21.170.322 bytes. **Hash diferente do Artefato 1** — builds distintas do mesmo app.
- **FATO — identidade do pacote** (`inspect_android_package`): `package` = `br.com.ctncardoso.ctncar`, `versionName` = `14.3`, `versionCode` = `269`, `minSdkVersion` = 29, `targetSdkVersion`/`compileSdkVersion` = 37. 11.212 classes, 2.523 recursos, 125 componentes (82 activities, 23 services, 15 receivers, 5 providers).
- **FATO — assinatura** (`inspect_apk_signature`): esquemas v2/v3 declarados, certificado de assinante SHA-256 `0c398f86c23b93a48012f499edd93642820b163121863f1be8954f59386de1d3`, stamp de origem presente; não verificado criptograficamente.
- **IMPORTANTE:** não houve execução em dispositivo/emulador nem inspeção dinâmica — toda a evidência é estática.

## 2. Status e limitações do método

- **FATO:** provider JADX disponível e usado nesta análise; provider `apktool` indisponível (`REA_APKTOOL_COMMAND` não configurado) — recursos decodificados (`strings.xml`, layouts) não foram lidos.
- **FATO:** o provider de busca de strings genérico (`search_strings`) não tem suporte nativo configurado para este arquivo APK nesta sessão — não foi possível buscar strings literais de UI/formato como evidência complementar.
- **FATO — ofuscação:** o `application` declarado é `com.pairip.application.Application` (SDK de proteção/ofuscação de terceiros). Classes de domínio e telas (`*Activity`, `*DTO`) mantiveram o nome original — provavelmente por serem referenciadas pelo manifesto Android ou por implementarem `Parcelable` (que exige reflexão/campo `CREATOR` nomeado) — mas **campos de instância e a maioria dos métodos auxiliares foram renomeados pelo R8/ProGuard** para identificadores curtos sem significado (ex.: `A0`, `B0`, `u0`...). Sem um `mapping.txt` de R8, os nomes semânticos exatos de campo **não são recuperáveis** por esta via.
- **FATO:** as `Activity` de cadastro inspecionadas (ex.: `CadastroAbastecimentoActivity`) declaram **apenas o construtor padrão**, sem nenhum método de negócio próprio. A lógica de tela/cálculo não está nelas.
- **NÃO DETERMINADO:** onde exatamente vive a lógica de cálculo (Fragments, ViewModels ou uma classe-base genérica de CRUD) — essas classes auxiliares não têm nome relacionado a domínio e não foram localizadas por busca de palavra-chave, o que é esperado sob ofuscação completa de código não referenciado externamente.

## 3. Achados confirmados (FATO) — inventário de componentes e integrações

### 3.1 Identidade e proteção do pacote

- **FATO:** `android:allowBackup="false"`; deep link `com.drivvo://onde-abastecer`.
- **FATO:** permissões declaradas: `INTERNET`, `CAMERA`, `ACCESS_NETWORK_STATE`, `CHANGE_NETWORK_STATE`, `USE_CREDENTIALS`, `WAKE_LOCK`, `RECEIVE_BOOT_COMPLETED`, `VIBRATE`, `ACCESS_COARSE_LOCATION`, `ACCESS_FINE_LOCATION`, `POST_NOTIFICATIONS`, `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_LOCATION`, `POST_PROMOTED_NOTIFICATIONS`, `com.android.vending.BILLING`, `AD_ID`, `androidx.car.app.MAP_TEMPLATES`, permissões de AdServices, biometria/impressão digital e `CHECK_LICENSE`.
- **FATO:** câmera e touchscreen `uses-feature required=false` (funciona sem câmera e sem touch — compatível com Android Auto); OpenGL ES 2.0 `required=true`.

### 3.2 Entidades de domínio observadas (nomes de classe confirmados, campos ofuscados)

| Classe (FATO) | Leitura (INFERÊNCIA a partir do nome) |
|---|---|
| `VeiculoDTO`, `TipoVeiculoDTO`, `MarcaDTO`, `VeiculoUsuarioDTO` | Veículo, tipo, marca, vínculo multiusuário |
| `AbastecimentoDTO`, `CombustivelDTO`, `TipoCombustivelDTO`, `PostoCombustivelDTO`, `BandeiraDTO` | Abastecimento, combustível, posto, bandeira |
| `DespesaDTO`, `TipoDespesaDTO`, `ReceitaDTO`, `TipoReceitaDTO` | Despesa/receita e categorias |
| `ServicoDTO`, `TipoServicoDTO` | Serviço de manutenção e tipo |
| `LembreteDTO`, `LembretePrevisaoDTO`, `LeituraDTO` | Lembrete, previsão de vencimento, leitura avulsa de odômetro |
| `PercursoDTO`, `PercursoParadaDTO`, `PercursoTrajetoDTO` | Percurso, parada, trajeto GPS |
| `ChecklistDTO`, `FormularioDTO`, `TipoCampoDTO` | Checklist/formulário com campos tipados |
| `ColaboradorDTO`, `ContatoDTO`, `LocalDTO` | Colaborador, contato, local |
| `FormaPagamentoDTO`, `ParcelaDTO` | Forma de pagamento, parcela de financiamento |
| `FreteTipoCargaDTO`, `FreteUnidadeMedidaDTO` | Tipo de carga e unidade de frete (uso comercial) |
| `CalculadoraFlexDTO` | Ver seção 4 — classe vazia, não contém o cálculo |
| `ConquistaDTO`, `PerfilDTO`, `UsuarioDTO`, `ConfiguracaoDTO` | Gamificação, perfil, usuário, configurações |
| `TabelaDTO`, `TipoMotivoDTO`, `ExcluirDTO`, `ArquivoDTO`, `AppBackupDTO` | Tabela de referência, motivo, soft-delete, anexo, backup |
| `FiltroHistoricoDTO`, `FiltroRelatorioDTO`, `PeriodoDTO`, `PeriodoFiltroDTO` | Filtros de histórico/relatório por período |

### 3.3 Telas observadas (82 activities próprias, agrupadas por área)

Conta/onboarding (`LoginActivity`, `CriarContaActivity`, `RecuperarSenhaActivity`, `AlterarSenhaActivity`, `EditarContaActivity`, `TutorialActivity`, `OnboardingVeiculoActivity`, `OnboardingAbastecimentoActivity`...) · Veículo (`CadastroVeiculoActivity`, `CadastroVeiculoSimplesActivity`, `ConfigurarVeiculoVideoActivity`) · Abastecimento/posto (`CadastroAbastecimentoActivity`, `PostoCombustivelActivity`, `PostoAtualizarPrecosActivity`, `PostosPrecosActivity`...) · Despesa/receita/manutenção (`CadastroDespesaActivity`, `CadastroReceitaActivity`, `CadastroServicoActivity`...) · Lembretes/leitura (`CadastroLembreteActivity`, `CadastroLeituraActivity`) · Percurso (`CadastroPercursoActivity`, `MapaPercursoActivity`, `VideoViagemActivity`) · Checklist (`CadastroChecklistActivity`, `CadastroFormularioActivity`) · Colaborador/transferência (`CadastroColaboradorActivity`, `CadastroTransferenciaActivity`...) · Relatórios (`RelatorioFiltroActivity`, `GraficoDefaultActivity`, `ListagemDefaultActivity`) · Backup/importação (`ImportarDadosActivity`, `RestaurarBackupActivity`) · Assinatura (`PlanosNovoActivity`, `PlanosFrotaActivity`, `VersaoTesteExpirouActivity`) · Tradução comunitária (`CadastroTraducaoActivity`, `ListagemTraducaoActivity`) · Outros (`ConfiguracoesActivity`, `ScannerActivity`, `SincronizacaoActivity`...).

### 3.4 Integrações de terceiros confirmadas (manifesto)

**FATO:** Firebase (Analytics, Crashlytics, Sessions, Installations), Google Sign-In, Google Play Billing, AdMob/AdServices, MLKit `vision.text` (OCR), Android Auto (`androidx.car.app`, categoria de pontos de interesse), WorkManager, Room (`MultiInstanceInvalidationService`, confirma SQLite local via Room). **INFERÊNCIA:** uso de Google Places/Geocoding (classes `WsGooglePlace`, `WsGoogleAddressComponents` etc.). **NÃO DETERMINADO:** endpoints HTTP exatos e protocolo de sincronização (exigiria decompilar `ws.services.*` ou captura de tráfego, não feita).

### 3.5 Comportamento em segundo plano (classes/manifesto)

**FATO:** `BootReceiver`, `DateChangeReceiver`; `NotificacaoWorker`, `NotificacaoAlarm`, `NotificacaoOdometroReceiver`, `LocalGeofenceService`; sincronização via `SyncService`/`SyncSendWorker`/`SyncAssinaturaService`; widgets de tela inicial (`LembretesWidgetProvider`, `FotoPrecoWidgetProvider`, `AcoesWidgetProvider`); worker de alternância de tema claro/escuro.

### 3.6 Monetização e colaboração confirmadas

**FATO:** planos individual/frota, tela de trial expirado, classes `billing.MotivoBloqueio`/`billing.OrigemCompra`; contribuição comunitária de preços de posto e tradução com votação; transferência de titularidade de veículo e múltiplos colaboradores por veículo; backup/restauração e importação de dados.

## 4. Aprofundamento — decompilação direcionada (prioridades de cálculo e relacionamento)

Investigação método-a-método nas classes mais prováveis de conter as fórmulas de cálculo, conforme prioridade pedida: Calculadora Flex, consumo de combustível, veículos, despesas/receitas, manutenção/lembretes, percursos.

### 4.1 Calculadora Flex (prioridade 1) — NÃO DETERMINADO onde está o cálculo

- **FATO:** `br.com.ctncardoso.ctncar.db.CalculadoraFlexDTO` **não tem nenhum campo de instância** e só declara os 3 métodos padrão de `Parcelable` (`<clinit>`, `describeContents`, `writeToParcel`). É um contêiner vazio.
- **FATO:** nenhuma classe com nome relacionado (`Etanol`, `Alcool`, `Flex` além deste DTO vazio) foi encontrada por busca de palavra-chave no pacote próprio.
- **INFERÊNCIA (bem fundamentada, ver 4.2):** o comparador de combustível provavelmente não usa uma "calculadora" separada — os dados de comparação parecem vir de campos do próprio `AbastecimentoDTO`.
- **NÃO DETERMINADO:** a fórmula exata de ponto de equilíbrio usada pelo Drivvo. A regra proposta para o novo produto (`docs/catalogo-funcionalidades-e-requisitos.md`, RN-08) usa conhecimento público de mercado, não código extraído.

### 4.2 Abastecimento e consumo (prioridade 2) — estrutura confirmada, fórmula não

- **FATO:** `AbastecimentoDTO` tem 39 campos de instância: `int`×11, `double`×14, `Date`×1, `boolean`×8, `Double` anulável×2, `String`×1, **`CombustivelDTO`×3** (três referências diretas a tipo de combustível no mesmo registro), `ArrayList`×1, `String[]`×1 (provável lista de anexos/fotos).
- **INFERÊNCIA:** as três referências a `CombustivelDTO` no mesmo abastecimento são consistentes com comparação de até 3 combustíveis por lançamento (ex.: gasolina/etanol/GNV), o que explicaria por que `CalculadoraFlexDTO` está vazia — o dado de comparação mora no próprio abastecimento, não numa classe calculadora.
- **FATO:** `CadastroAbastecimentoActivity` não tem método de negócio próprio (ver seção 2) — o cálculo de consumo/custo não está nela.
- **NÃO DETERMINADO:** qual campo exato é litros, valor, odômetro, etc., e a fórmula exata de consumo médio/custo por km. A fórmula proposta para o novo produto (RN-03/RN-04) é conhecimento público do domínio (distância ÷ litros entre tanques cheios), não extraída daqui.

### 4.3 Veículos (prioridade 3) — propriedades confirmadas

- **FATO:** `VeiculoDTO` tem 23 campos de instância: `String`×7, `boolean`×4, `int`×7, `double`×4, `String[]`×1 (anexo/foto). Sem relação de objeto direta com outras entidades nos campos declarados (relações são provavelmente por ID, não por referência — mesmo padrão adotado no novo modelo de domínio).

### 4.4 Despesas e receitas (prioridade 4) — estrutura simples e simétrica

- **FATO:** `DespesaDTO`: 13 campos (`Date`×1, `String`×2, `double`×2, `int`×7, `String[]`×1). `ReceitaDTO`: 10 campos (`String`×1, `int`×3, `String[]`×1, `double`×2, `Date`×1) — estrutura simétrica à despesa, sem campos adicionais que sugiram recorrência automática (nenhum campo booleano óbvio de "recorrente" em nenhuma das duas). **NÃO DETERMINADO:** se existe recorrência automática de despesa/receita — nenhuma evidência estrutural encontrada a favor.

### 4.5 Manutenção e lembretes (prioridade 5) — previsão confirmada como derivada

- **FATO:** `ServicoDTO`: 12 campos (`String`×2, `double`×2, `int`×5, `String[]`×1, `Date`×1).
- **FATO:** `LembreteDTO`: 17 campos (`Date`×2, `int`×5, `double`×3, `String`×1, `boolean`×5, `String[]`×1) — dois campos de data e três `double` são consistentes com lembrete configurável por data **e** por odômetro (RF-06 do novo produto).
- **FATO — achado central:** `LembretePrevisaoDTO` tem 23 campos, incluindo referências diretas a `VeiculoDTO`, `ConfiguracaoDTO` **e** `LembreteDTO`. Isso confirma estruturalmente que a "previsão" é um objeto derivado que combina lembrete + veículo + configuração (provavelmente para estimar uma data futura a partir do uso médio do veículo), não um dado independente. O novo produto modela isso como serviço de domínio (`PrevisorDeVencimento`), não como entidade persistida — ver `docs/modelo-de-dominio.md`, seção 2.4.

### 4.6 Percursos (prioridade 6) — GPS e estrutura confirmadas

- **FATO:** `PercursoDTO`: 23 campos (`double`×7, `Date`×2, `int`×7, `String`×2, `String[]`×1, `boolean`×1).
- **FATO:** `PercursoTrajetoDTO`: 18 campos (`long`×3, `double`×5, `int`×2, `String`×3, `String[]`×1, `Date`×2) — compatível com pontos de rastro GPS (coordenadas, timestamp, velocidade).
- **FATO:** `PercursoParadaDTO`: 8 campos (`int`×3, `double`×1, `Date`×1, `String`×1, `String[]`×1).
- **NÃO DETERMINADO:** se `VideoViagemActivity`/`GravacaoViagemService`/`GraficoReplay` envolvem captura de vídeo real da câmera ou só replay animado dos dados de GPS/velocidade — o serviço declara `foregroundServiceType="location"` (não câmera), o que pesa a favor de replay de dados, não vídeo, mas não é conclusivo.

### 4.7 Relatórios (prioridade 7) — sem classe dedicada encontrada

- **FATO:** não existe classe própria nomeada "Relatorio" além de `RelatorioFiltroActivity` e `FiltroRelatorioDTO` (filtros, não cálculo). `GraficoDefaultActivity` existe, mas — como as demais Activities — não declara método de negócio próprio.
- **NÃO DETERMINADO:** onde e como os indicadores de relatório são agregados. Não há evidência de uma camada de agregação nomeada de forma reconhecível.

## 5. Síntese das limitações desta análise

- **Coberto (FATO):** identidade do pacote, permissões/features, inventário completo do manifesto, lista de classes próprias, estrutura de campos (tipo/contagem/relação de objeto) das entidades centrais, integrações de terceiros, comportamento de segundo plano, monetização/colaboração.
- **Não coberto, e não inventado:** nomes semânticos de campo, fórmulas de cálculo exatas (consumo, custo, flex, previsão), contratos de rede reais, recursos decodificados (`strings.xml`/layouts), comportamento em execução real.
- Essas lacunas não bloqueiam a especificação do novo produto: as regras de cálculo propostas (`docs/catalogo-funcionalidades-e-requisitos.md`, seção 5) usam conhecimento público de domínio, não código do app de referência.

## 6. Documentos relacionados

- `docs/catalogo-funcionalidades-e-requisitos.md` — avaliação crítica, requisitos, histórias de usuário, regras de negócio, roadmap.
- `docs/modelo-de-dominio.md` — bounded contexts, entidades, agregados, serviços de domínio.
- `docs/arquitetura.md` — arquitetura técnica (Flutter, .NET 11, PostgreSQL).
- `docs/convencoes.md` — nomenclatura PT-BR.
