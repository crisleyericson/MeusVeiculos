# Spec Delta

## Purpose

Estabelecer conectividade previsível e criptograficamente segura entre o aplicativo mobile e a API em Development e Production, incluindo callback OIDC compatível com o ambiente executado.

## ADDED Requirements

### Requirement: Configuração por ambiente
Cada ambiente SHALL possuir issuer, endpoint HTTPS, redirect URI e identificação de cliente explicitamente configurados e SHALL rejeitar combinações de valores de ambientes diferentes.

#### Scenario: Configuração válida
- **WHEN** o aplicativo inicia com uma configuração conhecida para o ambiente selecionado
- **THEN** os endpoints OIDC, API e callback usados pertencem ao mesmo ambiente

#### Scenario: Configuração incompleta ou cruzada
- **WHEN** falta um parâmetro obrigatório ou o issuer e redirect URI não correspondem ao ambiente
- **THEN** o aplicativo falha de forma segura e informa que a configuração não pode autenticar

### Requirement: HTTPS e confiança de certificado
O aplicativo SHALL validar TLS normalmente e SHALL aceitar apenas certificados confiáveis para o ambiente, sem bypass global, pinning improvisado ou desativação de validação.

#### Scenario: Certificado confiável
- **WHEN** a API é acessada por HTTPS com cadeia confiável para o dispositivo
- **THEN** a conexão é permitida

#### Scenario: Certificado não confiável
- **WHEN** a API apresenta certificado inválido, expirado, de hostname divergente ou não confiável
- **THEN** a conexão é recusada e nenhum token ou dado autenticado é enviado

### Requirement: Callback seguro no Android
O aplicativo SHALL receber o callback OIDC por um mecanismo Android explicitamente registrado e validado, com App Links ou alternativa equivalente aprovada, evitando que outro aplicativo capture a resposta.

#### Scenario: Callback associado ao aplicativo
- **WHEN** o provedor redireciona para a URI registrada e a associação do domínio é válida
- **THEN** o sistema entrega o callback ao aplicativo e a tentativa continua a validação de estado e PKCE

#### Scenario: Associação ausente
- **WHEN** a associação Android App Links não pode ser validada
- **THEN** o aplicativo não trata a URI como callback confiável e orienta a correção da configuração
