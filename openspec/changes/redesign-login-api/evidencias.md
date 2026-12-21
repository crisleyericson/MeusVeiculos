# Evidências

## 21/12/2026 — PC

- `dotnet test`: 91 aprovados, 0 falhas (PostgreSQL e Mailpit descartáveis).
- Chrome com emulação de celular, antes dos três ajustes: fluxo com PKCE até o callback com código, após redefinir a senha pela web; sem recursos externos nem erros no console. Capturas `capturas/folha-*.png`.
- Visual aprovado pelo usuário.
- Três ajustes implementados. 400/429 cobertos por teste; capturas `capturas/11-erro-400.png` e `11-erro-429.png`. No Chrome do PC: no reenvio o erro some e o botão carrega; o e-mail aparece em Recuperar e Redefinir, continua editável e não vai na URL.

## 21/12/2026 — Samsung SM-S938B

API local em `https://localhost:7443` via `adb reverse`, banco descartável, app `.local`, Samsung Internet (aba personalizada). CA de Development (SHA-256 `488641B48CEE0769784FC45029930E7904006C2D17E57949C6A63605426402B8`) instalada pelo usuário; cadeado sem aviso.

| Item | Resultado |
|---|---|
| Login e callback | Aprovado: entrada com a senha redefinida abriu "Minha garagem" e o perfil da conta sintética |
| Cancelamento | Aprovado: fechar o navegador volta ao app com "Entrada cancelada" |
| Teclado | Aprovado: ilustração recolhe, campos e botão visíveis, layout volta ao fechar |
| Ver senha | Aprovado no login |
| Erro de login e reenvio | Aprovado: mensagem única; no reenvio some e aparece "Entrando…" (banco pausado para observar) |
| E-mail reaproveitado | Aprovado: preenchido em Recuperar, Redefinir e na volta ao login, na mesma aba |
| Recuperação e redefinição | Aprovado: código do Mailpit, senha nova aceita |
| 400 e 429 | Aprovado: páginas personalizadas |
| Paisagem | Funciona; o botão exige rolagem |

Capturas: `capturas/samsung-*.png`.

Corrigido durante o teste: com o erro na tela o botão "Entrar" ficava cortado; o login com erro passou a usar a capa compacta (reverificado no aparelho).

Observação: o Samsung Internet aplica o próprio escurecimento e altera as cores (marca mais clara, botão mais escuro, emenda discreta sob a ilustração). `color-scheme: only dark` não teve efeito e foi revertido.

Não exercitado no aparelho: redefinição com código inválido ou senha fraca (coberta por teste e Chrome) e ver senha na tela de redefinição.

Encerramento: sessão do app `.local` encerrada, `adb reverse` e arquivo da CA removidos, contêineres descartáveis apagados. A CA instalada no aparelho precisa ser removida pelo usuário.

## 21/12/2026 — Suíte final

Uma execução após o teste no aparelho teve 90 aprovados e 1 falha em `Recuperacao_web_nao_enumera_redefine_uma_vez_e_revoga_sessoes` (9 s); a mensagem não foi capturada. Seis execuções seguintes, com o mesmo código, tiveram 91 aprovados. Causa não confirmada; hipótese: o limite de 5 s da espera pelo e-mail no helper `Flow.Message`. Tratar como teste intermitente até ser investigado.

