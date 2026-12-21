# Uso local sem conta e backup em arquivo

## Why

O app instalado no Samsung (schema 2, anterior ao login) abre direto na garagem. O código atual da `main` só abre a garagem com sessão OIDC, e não há configuração de Production: atualizar o app hoje esconderia os veículos. Além disso, nenhum build consegue atualizar o app instalado, e não há como guardar os dados fora dele (`allowBackup=false`).

## What Changes

- **FUN-01:** a garagem abre direto, sem login e sem rede, com os veículos sem proprietário. O login passa a ser opcional e secundário.
- **FUN-02:** novo build `pessoal`, com o `applicationId` e a assinatura do app instalado, versão `1.1.0+2`.
- **FUN-03:** teste da migração do schema 2 instalado para o atual, e ensaio da atualização com o APK instalado.
- **BKP-01:** exportar e restaurar os veículos da garagem visível em um arquivo escolhido pela pessoa.

## Capabilities

### New Capabilities

- `uso-local-sem-conta`: acesso à garagem sem autenticação, mantendo o isolamento por conta.
- `atualizacao-preservando-dados`: atualização do app instalado sem perda de dados.
- `backup-local`: exportação e restauração em arquivo.

## Fora de escopo

GAR-05/06, abastecimentos e demais módulos; backup automático, criptografado ou em nuvem; importação de CSV; sincronização; Production; redesign (tarefas 7.x da mudança de autenticação); schema novo.

## Impacto

- `src/mobile`: composição (`main.dart`), garagem, telas de backup, Gradle, canal nativo de arquivos (sem dependência nova).
- Contratos públicos da API: nenhum.
- `mobile-autenticacao-segura` (aberta): o logout passa a voltar à garagem local, não à tela de entrada.

## Riscos

- Perda de dados na atualização: mitigada por cópia prévia, ensaio e instalação só após aprovação.
- O arquivo de backup não é cifrado e contém placas.
- Perda da `debug.keystore` impede atualizar o app instalado.
