# Tasks

- [x] 1 Domínio: `avaliarLeitura`, `OdometroRecusado` com leituras e sugestão, `PossivelDuplicidade`; testes.
- [x] 2 Dados: data da leitura inicial no cadastro/edição, `ajustarDataLeituraInicial`, duplicidade; testes (cenário 27.570/27.664, regressão, migração, backup).
- [x] 3 Interface: campo de data no cadastro, diálogo de conflito, alerta de duplicidade, histórico com ajuste; testes de widget.
- [x] 4 Formatação PT-BR nos campos numéricos; testes.
- [x] 5 Versão 1.3.1+5, análise/test/build, revisão de código e de segurança.
- [x] 6 Leituras de 27.570 km investigadas no backup do aparelho: inicial (21/12 17:08:38) e abastecimento real de 06/12/2026 19:24 (7,452 L, R$ 50,00, parcial). Não é duplicidade.
- Instalar no Samsung, commit e merge: somente com aprovação.

Implementado em 21/12/2026 (1.3.1+5): `flutter analyze` sem problemas, 229 testes passando, APK debug compilado. Instalado no Samsung por cima da 1.3.0 (versionCode 5); backup antes e depois idênticos.
