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

## Dispositivos e emuladores Android

### Samsung físico (serial RXCY603D0CB)

- Reservado exclusivamente ao aplicativo pessoal oficial `com.meusveiculos.meus_veiculos` (release assinado, hoje 1.4.0+6).
- Proibido instalar builds `debug`, `dev`, `local`, `staging` ou qualquer variante de teste no Samsung.
- Nenhuma operação destrutiva no aparelho pessoal: sem `pm clear`, desinstalação, limpeza de dados, reinstalação ou testes com dados fictícios.
- Atualizações oficiais no Samsung exigem autorização explícita da pessoa, backup validado (formato atual, íntegro, com duas cópias) e preservação dos dados (`adb install -r`; se a assinatura impedir, pare e peça autorização).
- Importações ou restaurações reais no aparelho só com autorização específica e backup validado imediatamente antes.
- Nunca altere PIN, biometria ou bloqueio. Se mudar `stay_on_while_plugged_in`, salve o valor original e restaure-o ao final.
- Só um agente usa o aparelho por vez.

### Emuladores (desenvolvimento, debug, homologação e UAT)

- Todo desenvolvimento, debug, UAT, teste de migração, restauração, interface, instalação limpa e teste destrutivo roda em emulador Android.
- AVDs: `Pixel8` (Claude, `-port 5554`, serial `emulator-5554`) e `MV_Antigravity` (Antigravity, `-port 5556`, serial `emulator-5556`). Ambos: Pixel 8, Android 35 x86_64, Google APIs Play Store. O Codex usa um dos dois mediante coordenação.
- Iniciar: `emulator -avd <AVD> -port <porta> -no-audio -no-boot-anim` (acrescente `-no-window` se não precisar da tela).
- **Todo comando ADB deve levar `-s <serial>` explícito** (nunca `adb` sem `-s`, nunca `-d`/`-e`). Confira o serial antes de instalar ou limpar dados.
- Cada agente usa apenas o seu emulador; usar o de outro exige combinar antes e nunca em paralelo na mesma instância.
- Use dados fictícios. Cópias de dados reais só com autorização e nunca no Git.
- Dados reais ou backups pessoais não devem ser guardados no repositório.
- Antes de qualquer desinstalação, limpeza de dados ou teste destrutivo sobre dados reais, gere um backup atualizado e valide sua integridade; autorização anterior não vale para outras operações.
- Nunca reconstrua ou reaplique dados perdidos por estimativa; peça confirmação.
