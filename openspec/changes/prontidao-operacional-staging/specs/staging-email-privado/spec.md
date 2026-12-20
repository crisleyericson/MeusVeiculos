## ADDED Requirements

### Requirement: Validação operacional e nomes exclusivos
O validador de Staging SHALL usar credenciais SMTP consistentes e os serviços externos SHALL possuir aliases específicos da aplicação.

#### Scenario: Envio na composição de teste
- **WHEN** o validador inicia a API e o Mailpit com credenciais geradas
- **THEN** a autenticação SMTP da API é aceita pelo Mailpit privado

#### Scenario: Proxy compartilhado
- **WHEN** o proxy encaminha para Staging
- **THEN** usa os aliases exclusivos `meusveiculos-staging-api` e `meusveiculos-staging-app-links`
