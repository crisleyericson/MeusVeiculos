# Marcas e modelos no app de referência (REA)

Análise estática de 21/12/2026. Nada foi executado e nenhum código ou imagem do app é reaproveitado.

- Artefato: `base.apk` de `Drivvo.apks` (`br.com.ctncardoso.ctncar` 14.3), SHA-256 `9fbc67c3…1bff6`, o mesmo do levantamento original.
- Ferramenta: MCP REA `rea-agents@7.0.0` com `jadx-headless-mcp` 0.8.0. A versão 6.5.0 da configuração do Codex recusa esse motor. O REA foi chamado por um cliente MCP local, sem alterar configurações.
- Imagens: contagem e medidas obtidas lendo o ZIP do APK, fora do REA.

## Fatos confirmados

| Tema | Observação | Evidência |
|---|---|---|
| Catálogo | `qt6.r()` cria 429 `MarcaDTO(id, ícone, nome)` fixos no código | `ev_4149f523692e322f`, `ev_83c630a3bdbefd8e` |
| Tipos | 8 tipos fixos: carro, moto, ônibus, caminhão, avião, barco, trator, gerador | `ev_ee2fe19f97f7e8d5` |
| Marca × tipo | `MarcaDTO` não tem tipo; `qt6.o()` lista todas as marcas, sem filtro | `ev_a2d5538d98d0becc`, `ev_07f273bc58d215cf` |
| Cadastro | Ao tocar em "Marca", a lista ordenada recebe "Outros" no fim e abre a `SearchActivity` | `ev_49b7612cea8ba5de` |
| Busca | Filtro por trecho do nome normalizado | `ev_4c65a3bcc2538832` |
| Marca desconhecida | `-1` é "Outros", com ícone do tipo; abre campo de texto obrigatório | `ev_9644a3ffada0295f`, `ev_d52b4747317551d7` |
| Persistência | O veículo grava `IdTipoVeiculo`, `IdMarca`, `Marca` (texto) e `Modelo` (texto) | `ev_16d6630e4dddbd11` |
| Modelo | Campo de texto obrigatório; nenhuma classe com "Modelo" no nome | `ev_55cead5d30fb8604`, `ev_acdfa4108463142a` |
| Logo | Exibido no cadastro, na tela inicial e no item de seleção de veículo | `ev_91b205f77b0f9af9`, `ev_4a00d1448bbcce7f`, `ev_cde65b0153c8c880` |
| Imagens | 431 PNG `marca_*` em `drawable-xxhdpi` (429 de 128×128), 1,3 MB compactados | leitura do ZIP |
| Scanner | `ScannerMarcas` é referenciada pela tela de scanner, não pelo cadastro | `trace_android_references` |

## Inferências

- O catálogo e os logos funcionam sem rede, por estarem no código e nos recursos. Não houve teste em execução.
- O modelo não tem catálogo. A busca por nome de classe não descarta dados com nome ofuscado, mas o campo de texto livre torna isso improvável.
- `Marca` (texto) só é preenchida quando `IdMarca = -1`.
- As outras duas telas de cadastro montam a lista como a principal.
- `ScannerMarcas` trata de marcações de leitura, não de fabricantes.

## Não determinado

Aparência real das telas, favoritos ou marcas recentes, e a licença dos logos que o app usa.

## O que levar para o MeusVeiculos

Levar: catálogo embutido, busca, logo ao lado do nome, "Outra marca" com texto livre.
Fazer diferente: filtrar por carro ou moto, lista curta voltada ao Brasil e imagens de fonte com licença conhecida.

## Fontes de logotipos

| Situação | Qtde. | Marcas |
|---|---|---|
| Simple Icons 16.41.0 (CC0) | 25 | Audi, BMW, Chevrolet, Citroën, Ducati, Fiat, Ford, Honda, Hyundai, Jeep, Kia, KTM, Mini, Mitsubishi, Nissan, Peugeot, Porsche, Ram, Renault, Subaru, Suzuki, Toyota, Volkswagen, Volvo, Yamaha |
| Wikimedia Commons, marcado domínio público | 9 | Bajaj, BYD, Chery, GWM, Harley-Davidson, Lexus, Mercedes-Benz, Royal Enfield, Triumph |
| Não verificado (inicial no lugar do logo) | 7 | Avelloz, Dafra, Haojue, JAC, Kawasaki, Land Rover, Shineray |

CC0 e domínio público tratam de direito autoral. As marcas continuam registradas pelos fabricantes: o uso é só para identificar o veículo, sem sugerir vínculo. O repositório é público, então os arquivos ficarão públicos nele. Cada arquivo terá origem e licença anotadas.

Tamanho: os 32 SVG do Simple Icons verificados somam 111 KB. Com 41 PNG de 128×128, a estimativa é de 0,15 MB a mais (o APK `pessoal` atual tem 67,9 MB).

## Modelos

| Fonte | Situação |
|---|---|
| Frota por marca e modelo, Senatran ([dados abertos](https://dados.transportes.gov.br/dataset/registro-nacional-de-veiculos-automotores-renavam)) | Declarada como domínio público. Viável |
| Tabela FIPE e APIs de terceiros | Sem licença pública de redistribuição encontrada. Descartada |

Medido no arquivo de outubro de 2026 (131 MB compactados), anos a partir de 1995: 33.386 nomes distintos; 2.530 com 5.000 unidades ou mais, cerca de 13 KB compactados.

Limites: os nomes trazem versão e abreviações (`CHEV/TRACKER 12T A PR`), há prefixo `I/` de importado e não há indicação de carro ou moto, o que mistura Honda, BMW e Suzuki.
