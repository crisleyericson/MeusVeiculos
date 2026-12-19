# Spec Delta

## Purpose

Define identidade e sessões protegidas para acesso autenticado sem cadastro público, mantendo recuperação controlada, revogação observável e compatibilidade com operações offline pendentes.

## ADDED Requirements

### Requirement: Convites devem controlar a criação de contas
A criação de conta SHALL ocorrer somente por convite administrativo protegido, vinculado ao e-mail, de uso único, criptograficamente seguro, revogável e válido por 48 horas, com emissão e utilização auditadas e bootstrap seguro do primeiro administrador.

#### Scenario: Convite válido
- **WHEN** a pessoa usa um convite não utilizado, não expirado e vinculado ao e-mail correto
- **THEN** pode concluir a criação da conta sem cadastro público e o convite não pode ser reutilizado

#### Scenario: Convite inválido
- **WHEN** a pessoa usa convite expirado, revogado, já utilizado ou com e-mail divergente
- **THEN** a conta não é criada e o motivo não expõe informações indevidas sobre contas

### Requirement: Confirmação e recuperação devem ser verificáveis
O sistema SHALL oferecer confirmação de e-mail em 24 horas e recuperação de senha em 30 minutos, ambas por tokens de uso único, sem enumerar contas, expor credenciais ou enviar e-mails reais durante testes locais. O esquecimento de senha SHALL aceitar token válido sem exigir conhecimento da senha anterior.

#### Scenario: Solicitação de recuperação
- **WHEN** alguém solicita recuperação para um endereço existente ou inexistente
- **THEN** a resposta observável não revela se a conta existe, enquanto o fluxo válido entrega um token por provedor configurado

### Requirement: Sessões devem usar tokens protegidos e rotativos
A autenticação SHALL emitir access token de 10 minutos e refresh token protegido, rotativo e revogável, com validade deslizante de 30 dias e limite absoluto de 90 dias; o cliente SHALL armazená-los em armazenamento seguro. A renovação SHALL tratar concorrência.

#### Scenario: Renovação normal
- **WHEN** uma sessão apresenta um refresh token vigente uma única vez
- **THEN** recebe novo acesso e o token anterior deixa de ser aceito para nova renovação

#### Scenario: Validação de preservação offline
- **WHEN** os contratos da API são validados nesta fase
- **THEN** a expiração remota não deve impedir uso offline autorizado nem causar perda de pendências, e a sincronização exige autenticação válida; a validação end-to-end no Flutter permanece obrigação da fase de sincronização, sem alegação de comprovação antecipada

### Requirement: Reuso de refresh token deve revogar a família afetada
O sistema SHALL detectar reuso de refresh token rotacionado, revogar toda a família da sessão afetada, exigir nova autenticação nesse dispositivo, registrar o incidente e notificar o usuário sem revogar sessões independentes.

#### Scenario: Reuso detectado
- **WHEN** um refresh token já rotacionado é apresentado novamente
- **THEN** a renovação falha, a família afetada é revogada e o token reutilizado não recupera acesso

### Requirement: O usuário deve controlar suas sessões
O usuário SHALL conseguir identificar e revogar sessões por dispositivo e encerrar todas; redefinição de senha SHALL revogar todas as sessões, e sessão revogada SHALL não renovar acesso. Troca autenticada de senha, recuperação de pendências após troca de conta e revogação global SHALL exigir autenticação recente.

#### Scenario: Revogação de sessão
- **WHEN** o usuário revoga uma sessão identificada ou todas as sessões
- **THEN** os refresh tokens correspondentes deixam de renovar acesso, preservando somente as sessões não abrangidas pela ação

### Requirement: A identidade deve reservar extensão para MFA
A estrutura de identidade SHALL permitir futura adoção de MFA sem apresentar MFA ou biometria como funcionalidade entregue nesta mudança.

#### Scenario: Acesso sem MFA funcional
- **WHEN** uma pessoa conclui o fluxo aprovado de autenticação
- **THEN** não é obrigada a configurar MFA e nenhuma tela ou resposta afirma que MFA está operacional
