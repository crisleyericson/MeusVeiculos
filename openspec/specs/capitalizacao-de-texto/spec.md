# capitalizacao-de-texto Specification

## Purpose

Padronizar a primeira letra maiúscula dos textos livres digitados, sem alterar placa, busca, e-mail ou senha.

## Requirements

### Requirement: Capitalização de início de frase
Os campos de texto livre (nomes, apelidos, descrições, oficinas, postos, bandeiras, cidades, observações e motivos) SHALL usar `TextCapitalization.sentences` e garantir a primeira letra maiúscula mesmo sem ajuda do teclado.

#### Scenario: Primeira letra
- **WHEN** a pessoa digita `troca de óleo`
- **THEN** o campo mostra `Troca de óleo`

#### Scenario: Acento inicial
- **WHEN** digita `ótica do zé`
- **THEN** mostra `Ótica do zé`

#### Scenario: Preservação
- **WHEN** digita `iPhone GPS do Zé` ou mantém `ABS` em `ABS dianteiro`
- **THEN** o texto após a primeira letra permanece como digitado

#### Scenario: Maiúscula manual e cursor
- **WHEN** edita o meio de um texto já iniciado em maiúscula
- **THEN** nada muda além do digitado e o cursor não salta

#### Scenario: Registros existentes
- **GIVEN** um posto gravado como `posto central`
- **WHEN** a tela de edição apenas abre ou salva sem alterar o nome
- **THEN** o valor gravado não muda

### Requirement: Campos excluídos
E-mail, senha, URL, placa, códigos, identificadores e campos de busca SHALL NOT receber capitalização automática.

#### Scenario: E-mail e placa
- **WHEN** digita `usuario@exemplo.com` ou `abc1d23`
- **THEN** o primeiro caractere não é alterado por esta regra (a placa mantém sua máscara própria)

### Requirement: Comportamento centralizado
O comportamento SHALL ser implementado em componente único reutilizável.

#### Scenario: Reuso
- **WHEN** um novo campo de texto livre é criado com o componente
- **THEN** recebe a regra sem código adicional
