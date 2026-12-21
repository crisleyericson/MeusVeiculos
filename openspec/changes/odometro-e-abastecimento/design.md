# Design

Regras aprovadas e implementadas. D1 a D12 foram aprovadas em 21/12/2026.

## Regras de negócio

### Odômetro (GAR-05)
1. O odômetro atual é o da leitura válida mais recente por data.
2. Há três origens: inicial (cadastro), avulsa e abastecimento.
3. Uma leitura com data passada deve ficar entre a anterior e a posterior, igual incluído (D1).
4. Valor menor que o permitido só entra como correção, com motivo obrigatório (D2).
5. O odômetro inicial existente vira a primeira leitura, sem alterar o número. Depois do cadastro ele só muda por correção.

### Veículo e combustível (GAR-06)
1. Tipo: carro ou motocicleta.
2. Combustíveis: gasolina comum, aditivada, premium, etanol, diesel comum, diesel S10 e GNV; um ou mais por veículo (D3).
3. Capacidade do tanque é opcional. GNV usa m³ e tem capacidade própria (D4).
4. Veículos já cadastrados ficam sem tipo e sem combustíveis; nada é presumido. O app pede os dois no primeiro abastecimento (D5).
5. Retirar um combustível não altera abastecimentos antigos.

### Abastecimento (ABA-01 e 02)
1. Um combustível por lançamento, entre os compatíveis com o veículo.
2. Data e hora começam em "agora" e não podem ser futuras.
3. O odômetro é obrigatório, segue as regras acima e gera a leitura correspondente.
4. Quantidade acima da capacidade mostra aviso, sem bloquear.
5. Excluir é reversível e remove a leitura gerada do cálculo do odômetro. Editar o lançamento atualiza a leitura.
6. Funciona sem rede e sem conta, no escopo da garagem aberta.

### Cálculo (ABA-03)
1. Informados dois valores, o terceiro é calculado e marcado como "calculado".
2. Os dois últimos digitados prevalecem. Exceção (aplicação da D6): ao digitar o total com quantidade e preço já informados, os três valores são mantidos e há aviso se a diferença passar de R$ 0,05.
3. Arredondamento para o mais próximo (metade para cima): total com 2 casas, preço e quantidade com 3.
4. Se o total da bomba diferir, a pessoa digita os três; o app aceita diferença de até R$ 0,05 e avisa acima disso (D6).
5. Sem ponto flutuante (RN-07): centavos para o total, milésimos para preço e quantidade.

### Postos (ABA-04)
1. O nome é obrigatório e único no escopo, sem diferenciar maiúsculas.
2. O posto é opcional no abastecimento e serve a todos os veículos.
3. Renomear reflete no histórico. Posto em uso é inativado, não apagado.

### Placa
1. Opcional. A máscara `AAA-0000` ou `AAA-0A00` é aplicada na digitação e exibida em todas as telas.
2. Letras viram maiúsculas. A colagem é aceita com ou sem hífen e espaços.
3. Cada posição só aceita o caractere válido: três letras, um número, letra ou número, dois números.
4. O banco continua guardando sem formatação. Nenhum dado é migrado.

### Marcas
1. O campo de texto vira um seletor pesquisável, sem diferenciar maiúsculas e acentos, com logo ao lado do nome.
2. O tipo (carro ou moto) é escolhido antes e filtra a lista. Sem tipo, mostra todas.
3. "Outra marca" permite digitar o nome.
4. O banco continua guardando o nome em `marca`; o logo é encontrado pelo nome, incluindo apelidos conhecidos (VW, GM). Sem coluna nova e sem reescrever registros (D9).
5. Marca fora do catálogo, ou sem logo autorizado, mostra a inicial.
6. Catálogo e imagens vão dentro do app, sem rede.
7. O logo aparece no seletor, no cadastro, nos cards, nos detalhes e na seleção de veículo do abastecimento.
8. Trocar o tipo não apaga a marca já escolhida.

### Modelos
Texto livre, como hoje. Sugestões por marca ficam para uma versão seguinte (D12).

## Imagens

PNG de 128×128 gerados uma vez a partir das fontes de `analise-marcas-rea.md`, sem dependência nova. Alternativa rejeitada: SVG em tempo de execução, que exige biblioteca.

Marcas do catálogo (D11):
- Carro: Audi, BMW, BYD, Chery, Chevrolet, Citroën, Fiat, Ford, GWM, Honda, Hyundai, JAC, Jeep, Kia, Land Rover, Lexus, Mercedes-Benz, Mini, Mitsubishi, Nissan, Peugeot, Porsche, Ram, Renault, Subaru, Suzuki, Toyota, Volkswagen, Volvo.
- Moto: Avelloz, Bajaj, BMW, Dafra, Ducati, Haojue, Harley-Davidson, Honda, Kawasaki, KTM, Royal Enfield, Shineray, Suzuki, Triumph, Yamaha.

## Campos (schema 4)

Toda tabela nova tem `id` global, `issuer`, `subject`, `criadoEm`, `atualizadoEm` e exclusão reversível.

| Tabela | Campos | Obrigatório |
|---|---|---|
| `veiculos` (novos) | `tipo`, `capacidadeTanqueMl`, `capacidadeGnvMilesimosM3` | não |
| `veiculo_combustiveis` | `veiculoId`, `combustivel` | sim |
| `leituras_odometro` | `veiculoId`, `dataHora`, `km`, `origem`, `abastecimentoId`, `motivoCorrecao`, `observacao` | os quatro primeiros |
| `abastecimentos` | `veiculoId`, `dataHora`, `combustivel`, `quantidadeMilesimos`, `precoMilesimos`, `totalCentavos`, `tanqueCheio`, `postoId`, `observacao` | todos menos os dois últimos |
| `postos` | `nome`, `bandeira`, `cidade`, `ativo` | `nome` (D7) |

`tanqueCheio` já é gravado para o cálculo de consumo da entrega seguinte.

## Preservação, backup e migração

- Schema 3 → 4 transacional, só acrescentando; testado a partir dos schemas 2 e 3.
- `odometroInicialKm` é mantido; a leitura inicial é criada a partir dele, com a data de cadastro.
- Backup `versao` 2: veículos, combustíveis, leituras, abastecimentos e postos. Arquivos `versao` 1 continuam aceitos.
- Restaurar um arquivo `versao` 1 com "substituir" não apaga os campos que ele não conhece.
- A restauração continua validando tudo, gravando em uma transação e sem apagar.
- Vincular dados a uma conta passa a incluir as tabelas novas.
- Versão `1.2.0+3`, instalada só com aprovação.

## Telas propostas

https://claude.ai/artifact/UP2zfUXRfCb5qyp2QTmZes

## Decisões

Aprovadas em 21/12/2026: D1 (data passada entre as vizinhas), D2 (correção com motivo), D3 (sem limite para moto), D4 (GNV em m³), D5 (pedir no primeiro abastecimento), D6 (aviso acima de R$ 0,05), D7 (bandeira e cidade opcionais), D8 (uma versão, 1.2.0).

Aprovadas em 21/12/2026 (implementadas como recomendado):

| ID | Pergunta | Recomendação |
|---|---|---|
| D9 | Fontes dos logos | Simple Icons, depois Commons conferido arquivo a arquivo, senão a inicial |
| D10 | Cor do logo no tema escuro | Cor oficial sobre círculo claro |
| D11 | Lista de marcas acima | Aprovar como está |
| D12 | Sugestão de modelos | Depois da 1.2.0; exige limpar os nomes e separar carro de moto |
