# Proposal

## Why

Staging carece de isolamento de nomes, bootstrap operacional e recuperação comprovada. O validador local usa credenciais SMTP divergentes.

## What Changes

- Corrigir credenciais do validador, aliases exclusivos e roteiro do NPM.
- Criar procedimento seguro de bootstrap e scripts de backup e restauração de PostgreSQL, Data Protection e certificados; comprovar restauração descartável.
- Validar o fluxo HTTP de recuperação, build, testes e infraestrutura remota somente em leitura.

## Capabilities

### New Capabilities

- `recuperacao-operacional-staging`: backup e restauração coordenados dos recursos de Staging.

### Modified Capabilities

- `staging-email-privado`: validação operacional com autenticação SMTP consistente e aliases exclusivos.

## Impact

Somente composição, ferramentas e documentação de Staging. Sem alteração de contratos públicos, Production, Development, Flutter ou mudanças arquivadas. Riscos: exposição de segredos, restauração incompatível e colisões de rede; requer Docker, PostgreSQL e materiais externos. Sem deploy ou alteração remota.
