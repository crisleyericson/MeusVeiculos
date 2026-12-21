## ADDED Requirements

### Requirement: Ícone adaptativo próprio (ICO-01)
O aplicativo SHALL usar ícone adaptativo Android próprio (azul elétrico e grafite) e SHALL NOT usar o ícone padrão do Flutter.

#### Scenario: Ícone no Android
- **GIVEN** o APK de qualquer ambiente
- **WHEN** o manifesto é inspecionado
- **THEN** o ícone referenciado é o do MeusVeiculos, com camada adaptativa e monocromática

### Requirement: Ambientes distinguíveis (ICO-01)
Os builds não principais SHALL exibir selo DEV (Development), STG (Staging) ou DBG (Debug) no ícone; o principal SHALL NOT ter selo.

#### Scenario: Instalar dois ambientes
- **GIVEN** os pacotes principal e `.local` instalados
- **WHEN** a pessoa olha a tela de aplicativos
- **THEN** o `.local` mostra DEV e o principal não mostra selo
