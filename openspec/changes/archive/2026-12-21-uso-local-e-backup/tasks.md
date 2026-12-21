# Tasks

## 1. Modo local (FUN-01)
- [x] 1.1 Abrir a garagem local sem sessão, com sessão expirada ou ilegível; login opcional.
- [x] 1.2 Testes de widget: acesso direto, isolamento após logout, vínculo com confirmação.

## 2. Atualização (FUN-02, FUN-03)
- [x] 2.1 Build `pessoal` e versão `1.1.0+2`.
- [x] 2.2 Teste de migração 2 → 3 com o DDL do app instalado.

## 3. Backup (BKP-01)
- [x] 3.1 Serialização, validação e restauração no escopo aberto, com testes.
- [x] 3.2 Tela de backup com seletor de arquivos e testes de widget.

## 4. Verificação
- [x] 4.1 `flutter analyze`, `flutter test` e builds das variantes afetadas.
- [x] 4.2 Ensaio no emulador: APK instalado → dados → build `pessoal` → exportar e restaurar.
- [x] 4.3 Revisão de código e segurança; `openspec validate --strict`.
- [x] 4.4 Plano de preservação apresentado.
- [x] 4.5 Atualizar o app original no Samsung (**somente após aprovação**).

## Evidências

- Revisão final em 21/12/2026: `flutter analyze` sem apontamentos e `flutter test` com 140 testes aprovados.
- Instalação no Samsung e resultado: ver `plano-preservacao.md`. A preservação de registros foi comprovada somente no emulador, porque o pacote principal não tinha veículos.
- Versão pessoal 1.1.0 aprovada pela pessoa usuária em 21/12/2026.
- Decisão de 21/12/2026: os veículos dos pacotes `.dev` e `.local` são de teste e não serão migrados.
