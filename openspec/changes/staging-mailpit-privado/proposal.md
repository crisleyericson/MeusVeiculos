# Proposal

## Why
Staging precisa capturar mensagens sem provedor externo, preservando autenticação e validação TLS da API.

## What Changes
- Incluir Mailpit isolado, autenticado, com STARTTLS obrigatório, CA interna e retenção de 24 horas.
- Proteger o painel no loopback e documentar validações e implantação futura.
- Validar fluxos de identidade via Outbox e rejeições de segurança em infraestrutura descartável.

## Capabilities

### New Capabilities
- `staging-email-privado`: captura privada e segura de e-mails em Staging.

### Modified Capabilities
Nenhuma.

## Impact
Afeta apenas composição e imagem de Staging, testes e documentação operacional. Não altera contratos públicos, Production, Development ou Flutter. Dependências: Mailpit, CA interna e secrets externos. Riscos: permissões de arquivos, confiança indevida na CA, retenção periódica e exposição inadvertida do painel. Implantação e acesso à VPS estão fora do escopo desta execução.
