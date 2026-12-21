# Captura privada de e-mails em Staging Specification

## Purpose
Permitir homologar mensagens de identidade em Staging sem entrega a destinatários externos e com transporte autenticado e protegido.

## Requirements

### Requirement: Transporte SMTP privado e autenticado
A composição Staging SHALL restringir SMTP a rede privada e exigir autenticação e STARTTLS com certificado confiável cujo SAN corresponda ao host; a API SHALL preservar a validação TLS integral.

#### Scenario: Envio seguro
- **WHEN** a API envia com credenciais válidas por STARTTLS e certificado confiável para o host
- **THEN** o Mailpit captura a mensagem

#### Scenario: Acesso inseguro
- **WHEN** o cliente usa senha inválida, omite STARTTLS ou apresenta certificado inválido ou não confiável
- **THEN** o envio falha

### Requirement: Painel privado e retenção
O painel SHALL exigir autenticação e ser publicado somente em 127.0.0.1:18025; mensagens SHALL ser expurgadas periodicamente após 24 horas. Relay e encaminhamento externos SHALL permanecer desabilitados.

#### Scenario: Acesso administrativo
- **WHEN** um operador autorizado acessa o painel via túnel SSH
- **THEN** pode consultar mensagens capturadas mediante autenticação

### Requirement: Segregação de ambientes
Chaves privadas e secrets SHALL permanecer fora do repositório; a CA de Staging MUST NOT ser adicionada a Development ou Production.

#### Scenario: Outros ambientes
- **WHEN** as composições Development ou Production são utilizadas
- **THEN** não incluem o Mailpit privado nem a CA de Staging

### Requirement: Validação operacional e nomes exclusivos
O validador de Staging SHALL usar credenciais SMTP consistentes e os serviços externos SHALL possuir aliases específicos da aplicação.

#### Scenario: Envio na composição de teste
- **WHEN** o validador inicia a API e o Mailpit com credenciais geradas
- **THEN** a autenticação SMTP da API é aceita pelo Mailpit privado

#### Scenario: Proxy compartilhado
- **WHEN** o proxy encaminha para Staging
- **THEN** usa os aliases exclusivos `meusveiculos-staging-api` e `meusveiculos-staging-app-links`
