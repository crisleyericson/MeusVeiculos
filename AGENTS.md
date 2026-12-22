# MeusVeiculos — regras compartilhadas de desenvolvimento

## Escopo dos workflows

- O workstream `api-sincronizacao` usa OpenSpec como workflow padrão para diagnóstico, planejamento, implementação e verificação.
- O planejamento legado em `.planning/workstreams/api-sincronizacao/` permanece disponível para consulta e rollback; não o trate como evidência de implementação.
- O planejamento do aplicativo mobile permanece temporariamente no workflow existente e não é alterado por mudanças exclusivas da API.
- Antes de mudanças relevantes, diagnostique o estado do repositório e leia a documentação/artefatos aplicáveis.
- O planejamento deve ser proporcional à complexidade. Pequenos ajustes não devem receber burocracia desnecessária.

## Regras de implementação

- Novas features exigem aprovação humana explícita da mudança OpenSpec antes da implementação.
- Não invente requisitos, regras de negócio, valores padrão ou contratos.
- Não altere contratos públicos sem avaliar impactos e registrar a mudança.
- Prefira código simples, legível e sustentável; aplique SOLID, DRY, KISS e YAGNI pragmaticamente.
- Mantenha separação de responsabilidades e evite abstrações ou dependências especulativas.
- Escreva testes unitários e de integração conforme aplicabilidade ao risco e ao módulo afetado.
- Execute revisão de código, revisão de segurança quando aplicável, testes e build antes de concluir uma mudança.
- Preserve alterações preexistentes do usuário; não sobrescreva nem descarte trabalho sem autorização.
- Nunca exponha credenciais, tokens, dados pessoais desnecessários ou secrets.

## Git e operações externas

- Não execute commits sem autorização explícita do usuário.
- Não execute operações Git destrutivas, force-push, deploy, promoção ou publicação sem autorização específica.
- Registre claramente qualquer bloqueio, falha de ambiente ou decisão necessária.

## API e mobile

- A API e a sincronização são desenvolvidas incrementalmente por módulos.
- Segurança desde a concepção, isolamento multiusuário, offline-first, baixo custo operacional e manutenção simples são restrições permanentes da API.
- Não implemente sincronização, migração, backup, MFA ou biometria antes da mudança correspondente e aprovação.
- Não altere o aplicativo Flutter em uma mudança exclusiva da API.

## Testes no Samsung físico via USB

- Antes de iniciar, salve a configuração original (`adb shell settings get global stay_on_while_plugged_in`).
- Execute `adb shell svc power stayon usb` e mantenha a tela ligada durante toda a execução.
- Ao finalizar, restaure o valor original (`adb shell settings put global stay_on_while_plugged_in <valor>`).
- Nunca altere PIN, biometria ou bloqueio de segurança do aparelho.

### Proteção de dados no aparelho (inclui builds debug)

- Antes de qualquer desinstalação, limpeza de dados (`pm clear`, "limpar armazenamento") ou teste destrutivo, gere um backup atualizado do aplicativo afetado, inclusive do debug, e valide sua integridade.
- Antes de prosseguir, verifique e registre as alterações feitas no aplicativo desde o último backup; se houver, gere novo backup antes de continuar.
- Nunca desinstale um aplicativo com dados existentes sem autorização explícita do usuário para aquela operação; autorização anterior não vale para outras.
- Prefira instalar por cima (`adb install -r`) a desinstalar. Se a assinatura impedir, pare e peça autorização.
- Nunca reconstrua ou reaplique dados perdidos por estimativa; peça confirmação ao usuário.
