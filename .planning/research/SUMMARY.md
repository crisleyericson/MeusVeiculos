# Project Research Summary

**Project:** MeusVeiculos  
**Domain:** Aplicativo Flutter Android local-first para gestão pessoal de veículos no Brasil  
**Researched:** 2026-12-14  
**Confidence:** HIGH para escopo, arquitetura e riscos; MEDIUM para dependências ainda não validadas

## Executive Summary

MeusVeiculos é um aplicativo Flutter, em português brasileiro e orientado a BRL, cuja primeira entrega autorizada valida somente a Garagem local no Android. O produto deve abrir e funcionar sem login, backend ou conectividade, permitindo cadastrar, consultar, editar, definir como principal, inativar e recuperar veículos. A fonte de verdade deve ser persistência local durável; a UI não deve depender diretamente do banco.

A recomendação técnica é arquitetura em camadas por funcionalidade: apresentação/estado → casos de uso → contrato de repositório → adaptador local SQLite/Drift. Drift é a recomendação por oferecer schema relacional tipado, transações e migrações versionadas, mas a versão exata e a adoção precisam ser confirmadas quando o bootstrap Flutter existir. Preparar evolução futura apenas estruturalmente: IDs estáveis, timestamps, contrato pequeno e adaptadores separados; não criar API, autenticação ou sincronização agora.

Os maiores riscos são perder dados após reinício/encerramento, violar a unicidade do veículo principal, transformar inativação em exclusão física, validar apenas no widget e confundir estado vazio com erro. Mitigá-los exige persistência aguardada a cada mutação, transações para invariantes, soft delete com recuperação, validação no domínio, estados distintos de carregamento/erro/vazio e validação Android real.

## Distinção entre fatos, inferências e suposições

- **FATO:** escopo autorizado é fundação local e Garagem Android, sem autenticação, backend, sincronização, importação/exportação ou módulos financeiros/manutenção.
- **FATO:** cadastro exige nome/apelido, marca, modelo, ano e odômetro inicial; placa é opcional.
- **FATO:** veículo inativado deve ser recuperável e deixar de aparecer na lista ativa.
- **INFERÊNCIA:** SQLite via Drift é o melhor adaptador inicial para o domínio relacional e seus invariantes.
- **INFERÊNCIA:** Riverpod/Notifier pode ser adequado para estado testável, mas não é decisão obrigatória registrada.
- **SUPOSIÇÃO A EVITAR:** promover automaticamente outro veículo quando o principal for inativado, fixar limites de ano/placa ou escolher o tipo exato de ID sem decisão registrada.

## Key Findings

### Recommended Stack

Flutter/Dart na versão estável compatível do ambiente; Drift sobre SQLite; `drift_flutter`; `build_runner`/gerador Drift; `flutter_test`, `package:test` e `integration_test`. Não há números de versão validados porque não existe `pubspec.yaml` registrado; fixar e verificar versões no bootstrap. Não adicionar HTTP, autenticação, fila ou métodos de sincronização especulativos. `VeiculoRepositorio` deve expor operações do domínio, não tipos gerados pelo Drift.

### Expected Features

**Must have:** cadastro com os campos definidos; lista ativa com resumo; detalhes e edição; no máximo um principal; inativação reversível, confirmação, inativos e recuperação; persistência offline durável; estado vazio orientado em PT-BR sem dados de exemplo.

**Should have:** ordenação simples (principal primeiro, depois nome); acesso claro a inativos; feedback pós-salvamento; indicador acessível de principal; formatação brasileira e acessibilidade básica. Busca/filtro apenas se a lista já justificar múltiplos veículos.

**Defer:** foto, anexos, importação/exportação, abastecimentos, despesas, receitas, manutenção, lembretes, indicadores, relatórios, compartilhamento, integrações externas, login, backend, API, sincronização, filas, conflitos e métricas.

### Architecture Approach

Arquitetura em camadas por feature: apresentação → estado/notifier → casos de uso → contrato de repositório → dados/local. A apresentação não importa banco, SQL, HTTP ou tipos gerados. Domínio contém `Veiculo`, validações e contrato; aplicação contém registrar, atualizar, listar, obter, definir principal, inativar e reativar; dados/local contém tabelas, DAOs, mapeadores e abertura do banco; núcleo contém migrations, transações e composição. Usar mapeamento explícito, filtro `ativo`, fonte reativa única e schema versionado.

### Critical Pitfalls

1. **Sucesso antes da durabilidade:** aguardar escrita atômica; testar kill/restart; não salvar somente em lifecycle.
2. **Exclusão física:** soft delete, mesmo ID, recuperação idempotente e consultas separadas.
3. **Principal inconsistente:** operação transacional, no máximo um, nunca inativo; decidir política ao inativar principal.
4. **Validação só na UI:** normalizar na borda e validar no caso de uso; decidir limites de ano, placa e odômetro.
5. **Vazio confundido com erro:** separar loading, vazio válido, dados e erro com retry.
6. **Sync prematuro:** não inventar fila, conflito, owner ou status pendente.

## Implications for Roadmap

### Phase 1: Bootstrap e fundação local durável
**Rationale:** persistência e contratos são dependências de tudo.  
**Delivers:** projeto Flutter Android, PT-BR básica, Drift/SQLite se confirmado, `schemaVersion`, tabela `veiculos`, migrations, repositório e testes em memória.  
**Addresses:** persistência offline e abstração de armazenamento.  
**Avoids:** banco em memória, UI acoplada ao Drift, schema sem versão e sync especulativo.

### Phase 2: Domínio, cadastro e consulta
**Rationale:** cadastro é a entrada e lista/detalhes formam o primeiro vertical slice.  
**Delivers:** entidade, validações, registrar/listar/obter, estado vazio, formulário, lista ativa, resumo e detalhes.  
**Avoids:** validação apenas visual, dados de exemplo e erro tratado como vazio.

### Phase 3: Edição e veículo principal
**Rationale:** edição reutiliza cadastro; principal introduz a primeira invariante multi-registro.  
**Delivers:** atualização preservando ID, principal transacional, indicação visual e ordenação.  
**Avoids:** salvamentos fora de ordem e dois principais.

### Phase 4: Inativação, recuperação e lifecycle Android
**Rationale:** soft delete atravessa persistência, domínio e UX.  
**Delivers:** confirmação, área de inativos, recuperação do mesmo registro, política explícita para principal inativado e testes de idempotência.  
**Avoids:** exclusão física, recriação de ID e perda por salvamento tardio.

### Phase 5: Hardening e validação Android
**Rationale:** widget tests não provam durabilidade real.  
**Delivers:** integration tests para abrir sem rede, cadastrar, fechar/reabrir, editar, definir principal, inativar e recuperar; validação em emulador/dispositivo, incluindo locale PT-BR, telas pequenas e erros.  
**Avoids:** declarar sucesso somente pelo caminho feliz.

## Pending Decisions / Gaps

1. Limites de ano, formato/normalização de placa e precisão/limites do odômetro.
2. Se edição pode reduzir odômetro e como distinguir inicial/atual.
3. Política quando o principal é inativado: sem principal ou outra decisão explícita; não promover automaticamente por conveniência.
4. ID estável: UUID/string ou inteiro.
5. Riverpod/Notifier versus estado mais simples.
6. Versões exatas Flutter/Dart/Drift e build Android.
7. Se busca entra na primeira entrega.
8. Confirmação de ambiente Android representativo para UAT.

## Confidence Assessment

| Area | Confidence | Notes |
|------|------------|-------|
| Stack | MEDIUM | Recomendação forte, mas versões e compatibilidade não foram confirmadas sem `pubspec.yaml`. |
| Features | HIGH | Alinhado a PROJECT.md e catálogo oficial. |
| Architecture | HIGH | Camadas, repositório, mapeamento e transações são consistentes com a documentação do projeto. |
| Pitfalls | HIGH | Riscos e prevenções concretos; detalhes dependentes do adaptador continuam condicionais. |

**Overall confidence:** HIGH para recorte e roadmap; MEDIUM para dependências e decisões funcionais pendentes.

## Sources

- `.planning/PROJECT.md`
- `.planning/research/STACK.md`
- `.planning/research/FEATURES.md`
- `.planning/research/ARCHITECTURE.md`
- `.planning/research/PITFALLS.md`
- Documentação oficial em `docs/`
- Flutter, Drift e Riverpod official documentation

---
*Research completed: 2026-12-14*
