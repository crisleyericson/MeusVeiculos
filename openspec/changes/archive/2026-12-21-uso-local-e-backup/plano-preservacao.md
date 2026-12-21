# Plano de preservação dos dados (executado em 2026-12-21)

Alvo: `com.meusveiculos.meus_veiculos` no Samsung da pessoa usuária.

| | Instalado | Novo (`pessoal`) |
|---|---|---|
| Versão | 1.0.0 (1) | 1.1.0 (2) |
| Depurável | sim | não |
| Assinatura SHA-256 | `51b1f93c…bf2380` | a mesma |
| Banco | schema 2 | schema 3 (migração automática) |

## Antes de instalar (não altera o aparelho além de fechar o app)

1. Anotar ou fotografar a lista de veículos (ativos e inativos).
2. Criar uma pasta fora do repositório: `D:\Backups\MeusVeiculos\<data>\`.
3. Fechar o app (`am force-stop`) e copiar `files/meus_veiculos.sqlite*` com `run-as`.
4. Conferir o SHA-256 da cópia contra o do aparelho e, numa duplicata, rodar
   `PRAGMA integrity_check` e contar os veículos.
5. Guardar na mesma pasta o APK instalado e o `~/.android/debug.keystore`.

Qualquer divergência interrompe o processo.

## Instalação

6. Conferir assinatura e versão do APK novo.
7. `adb -s <serial> install -r app-pessoal.apk`.
   Nunca `uninstall`, `pm clear` ou `-d`. Se o `install -r` falhar, parar: o app antigo continua intacto.

## Depois

8. Abrir o app e comparar a lista com o passo 1.
9. Salvar um backup pelo próprio app (BKP-01) e copiar o arquivo para a pasta do passo 2.

## Se algo der errado

O build `pessoal` não é depurável e o Android recusa voltar à versão anterior. Não desinstalar.
Procedimento ensaiado no emulador (2 veículos, linhas idênticas ao final):

1. `install -r recuperacao-depuravel-3.apk`: tipo `debug` sem sufixo, `versionCode` 3, mesma chave;
2. `adb push` do banco salvo para `/data/local/tmp` e `run-as … cp` para `files/`;
3. abrir o app, conferir, e `install -r app-pessoal-1.1.0-3.apk`.

Para gerar o APK de recuperação: tirar temporariamente o `applicationIdSuffix` do tipo `debug`.
Ligar `isDebuggable` no tipo `pessoal` **não serve**: o app aborta ao abrir, porque o motor do
Flutter é escolhido quando o tipo é criado.

A próxima versão do app precisa de `versionCode` 3 ou maior.

## Execução no Samsung (2026-12-21)

- Cópias e somas SHA-256 em `D:\Backups\MeusVeiculos\2026-12-21\`.
- Antes: schema 2, íntegro, **0 veículos** no pacote principal (`.dev` tem 4 e `.local` 3, intocados).
- `install -r` de 1.0.0 (1) para 1.1.0 (2), `firstInstallTime` mantido.
- Aberto com modo avião ligado; backup pelo app com 0 veículos, conferido.
- Como não havia veículos, a preservação de registros foi comprovada somente no emulador.
