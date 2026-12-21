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

### Requirement: Separação dos builds Android
Cada tipo de build SHALL ter `applicationId` e ponto de entrada compatíveis com o seu ambiente, e somente o release SHALL usar o `applicationId` sem sufixo.

#### Scenario: Execução sem variante explícita
- **WHEN** a pessoa compila ou executa Debug ou Profile
- **THEN** o pacote gerado é isolado e não substitui o aplicativo com dados reais nem os pacotes de Development e Staging

#### Scenario: Ambiente e ponto de entrada incompatíveis
- **WHEN** um build recebe o ponto de entrada de outro ambiente
- **THEN** a compilação falha antes de gerar o pacote

### Requirement: HTTPS e confiança de certificado
O aplicativo SHALL validar TLS normalmente e SHALL aceitar apenas certificados confiáveis para o ambiente, sem bypass global, pinning improvisado ou desativação de validação.

#### Scenario: Certificado confiável
- **WHEN** a API é acessada por HTTPS com cadeia confiável para o dispositivo
- **THEN** a conexão é permitida

#### Scenario: Certificado não confiável
- **WHEN** a API apresenta certificado inválido, expirado, de hostname divergente ou não confiável
- **THEN** a conexão é recusada e nenhum token ou dado autenticado é enviado

### Requirement: Callback seguro no Android
O aplicativo SHALL receber o callback OIDC por um mecanismo Android explicitamente registrado e validado, com App Links ou alternativa equivalente aprovada, evitando que outro aplicativo capture a resposta, salvo pela exceção de Development.

#### Scenario: Callback associado ao aplicativo
- **WHEN** o provedor redireciona para a URI registrada e a associação do domínio é válida
- **THEN** o sistema entrega o callback ao aplicativo e a tentativa continua a validação de estado e PKCE

#### Scenario: Associação ausente
- **WHEN** a associação Android App Links não pode ser validada
- **THEN** o aplicativo não trata a URI como callback confiável e orienta a correção da configuração

### Requirement: Exceção de callback em Development
Exclusivamente em Development, o aplicativo SHALL usar o esquema privado `com.meusveiculos.local:/oauth2redirect`, com o risco aceito de outro aplicativo declará-lo. A API SHALL aceitar esse redirect somente em Development. Staging e Production SHALL usar App Links.

#### Scenario: Callback por esquema privado em Development
- **WHEN** o provedor local redireciona para o esquema privado durante uma tentativa iniciada pelo aplicativo
- **THEN** o pacote de Development recebe o callback e valida estado e PKCE, sem que o código seja enviado a outro servidor

#### Scenario: Esquema privado fora de Development
- **WHEN** um cliente com redirect de esquema privado é registrado fora de Development
- **THEN** a API recusa o registro
