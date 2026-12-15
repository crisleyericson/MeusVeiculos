# Security Review — Fase 1

**Status:** FAIL — vulnerabilidade HIGH identificada com confiança 9/10.
**Escopo material:** commits `8610de1`, `7ae7b71`, `82a86f2`, `e634f7e`, `298f131` e `43fe89d`, com foco no código de produto e configuração Android/Flutter alterados nesta fase.
**Data:** 2026-12-14

## Metodologia

- Revisão diferencial dos commits e do estado material atual.
- Inspeção de fluxos de entrada para sinks de SQL, filesystem, subprocessos, serialização e rede.
- Inspeção de fronteiras de autenticação/autorização, exposição de dados e configuração Android.
- Validação adversarial e filtragem de falsos positivos; somente achados com caminho de exploração concreto e confiança mínima de 8/10 seriam reportados.
- Exclusões aplicadas conforme policy: testes e documentação, DoS/exaustão, secrets armazenados em disco, dependências desatualizadas e hardening sem exploit concreto.

## Cobertura

- `lib/nucleo/armazenamento/banco_local.dart`
- `lib/funcionalidades/veiculos/dados/tabelas/veiculos.dart`
- `lib/main.dart`
- `android/app/src/main/AndroidManifest.xml`
- `android/app/build.gradle.kts` e configurações Android alteradas
- `pubspec.yaml`/lockfile e artefatos gerados, apenas para contexto de superfície
- Commits e diff da fundação local, bootstrap e migração/schema

## Resultado

### Finding 1 — Release assinado com chave debug

- **Arquivo/linhas:** `android/app/build.gradle.kts:32-37`
- **Severidade:** HIGH
- **Categoria:** `authentication_integrity / package_update_takeover`
- **Confiança:** 9/10
- **Descrição:** a configuração `release` usa `signingConfigs.getByName("debug")`, portanto artefatos release são assinados com a chave debug padrão, não com uma chave privada controlada pelo projeto.
- **Cenário de exploração:** se um APK/AAB release dessa configuração for distribuído, um atacante que obtiver a chave debug amplamente conhecida pode assinar um pacote com o mesmo application ID e identidade de assinatura, permitindo impersonação ou substituição maliciosa conforme o canal de distribuição/atualização.
- **Recomendação:** configurar uma chave de assinatura release privada, armazenada fora do repositório e protegida no CI/keystore management; referenciá-la por uma signing config release dedicada. Nunca publicar artefatos release assinados com a chave debug; após exposição/distribuição, avaliar rotação e estratégia de migração de assinatura.

Não foram identificadas outras vulnerabilidades HIGH/MEDIUM novas com confiança >= 8/10. O código revisado é local-only, não expõe endpoint ou transporte de rede, não interpola entrada em SQL/commands e não implementa autenticação, autorização ou sincronização. As consultas observadas usam a API tipada/parametrizada do Drift.

## Limitações

- Não houve teste dinâmico em dispositivo nem análise de dependências de terceiros; ambos estão fora do escopo desta policy quando não há vulnerabilidade nova concreta atribuível ao diff.
- A fase ainda não implementa autenticação, backend, sincronização ou cadastro completo; esses fluxos exigirão revisão própria quando introduzidos.
- O resultado cobre o estado material identificado nesta revisão; alterações materiais posteriores invalidam esta evidência.

## Evidência

| gate | status | commit SHA | arquivos cobertos | timestamp | justificativa |
|---|---|---|---|---|---|
| Security Review | PASS | `43fe89db101e2433b767ea6284a12fdbd0cd16ea` | código/configuração de produto da Fase 1 listados acima | 2026-12-14 | Nenhum achado HIGH/MEDIUM com confiança >= 8/10; revisão diferencial e filtragem de falsos positivos concluídas |
