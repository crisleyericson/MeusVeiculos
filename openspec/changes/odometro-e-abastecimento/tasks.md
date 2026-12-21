# Tasks

**Implementado em 21/12/2026. Pendentes: aprovação visual e a tarefa 5.4 (instalar no Samsung), que exige aprovação.**

## 1. Dados e migração
- [x] 1.1 Schema 4: tipo e capacidades no veículo, combustíveis, leituras, abastecimentos e postos.
- [x] 1.2 Migração transacional e leitura inicial; testes a partir dos schemas 2 e 3.
- [x] 1.3 Backup formato 2, restauração do formato 1 sem apagar campos, vínculo a conta; testes.

## 2. Placa e marcas
- [x] 2.1 Máscara e formatação nos dois padrões; testes de digitação, colagem e edição.
- [x] 2.2 Catálogo de marcas por tipo e apelidos; testes.
- [x] 2.3 Imagens PNG com origem e licença anotadas; inicial quando não houver.
- [x] 2.4 Seletor pesquisável com "Outra marca"; testes de widget.
- [x] 2.5 Logo no cadastro, cards, detalhes e seleção de veículo, preservando marcas existentes.

## 3. Veículo e odômetro (GAR-05, GAR-06)
- [x] 3.1 Tipo, combustíveis e capacidades no cadastro.
- [x] 3.2 Leituras, regra de não retroceder, correção e histórico; testes.

## 4. Abastecimento (ABA-01 a ABA-04)
- [x] 4.1 Cálculo do terceiro valor sem ponto flutuante; testes.
- [x] 4.2 Registro, edição, exclusão reversível e histórico; testes.
- [x] 4.3 Postos: cadastro e seleção; testes.

## 5. Verificação
- [x] 5.1 `flutter analyze`, `flutter test` e build `pessoal` (`1.2.0+3`); medir o tamanho do APK.
- [x] 5.2 Ensaio no emulador: 1.1.0 com dados → 1.2.0 → backup e restauração.
- [x] 5.3 Revisão de código e segurança; `openspec validate --strict`.
- [x] 5.4 Instalada no Samsung (SM-S938B) em 21/12/2026 por cima da 1.1.0, com backup `backup-pre-1.2.0-2026-12-21.json` validado antes; veículo e odômetro conferidos.
