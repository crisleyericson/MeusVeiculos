# Tasks — mobile-gestao-financeira (1.7.0+9)

> Planejamento **não aprovado**: nada abaixo foi iniciado. Sem commit, push, merge nem instalação no Samsung sem autorização. Schema 8 / backup 5 / versão só são fixados na integração, após os lembretes (schema 7 / formato 4). Dados fictícios em todos os testes.

## 0. Pré-requisitos
- [x] 0.1 Aprovação humana (22/12/2026) das decisões F1–F13, do tema escuro atual (claro global fora do escopo), do seletor pesquisável de categorias e das etapas A e A2 (**ressalvada a validação visual definitiva**). F2 opcional; F8 despesa comum sem parcelas/juros/saldo; F11 bloqueia datas futuras; F12 sem alerta de duplicidade; F13 descrição obrigatória em Outras receitas.
- [x] 0.2 Linha de base verde na `main` (`flutter analyze`, `flutter test`) antes de começar.
- [ ] 0.3 Confirmar com o responsável a ordem de integração e o estado da branch `feat/mobile-lembretes`.

## Etapa A — Domínio e cálculo (independente dos lembretes; só arquivos novos e `relatorios/dominio`)
- [x] A.1 `financeiro/dominio`: enums `CategoriaDespesa`, `CategoriaReceita`, `FormaPagamento`, `FormaRecebimento`; `DadosDespesa`, `DadosReceita`, `Despesa`, `Receita`; `CategoriaPersonalizada`; validações (valor > 0, descrição, limites). Testes unitários.
- [x] A.2 Regras de nome de categoria (normalização sem acento/caixa, unicidade por tipo, contra iniciais). Testes.
- [x] A.3 `relatorios/dominio`: `calcularGastos` com avulsas, receitas, despesas totais, saldo; sem dupla contagem. Testes incluindo propriedade (conjuntos aleatórios) e regressão dos testes atuais.
- [x] A.4 `CustoPorKm` bruto × líquido com sinal e arredondamento simétrico; herdar estados. Testes (negativo, 100 km, estimada, correção com despesa).
- [x] A.5 Distribuição por categoria (despesas em três grupos; receitas) com `percentuaisQueFecham`. Testes.
- [x] A.6 `ResumoMensal`/série mensal e comparativos (período equivalente, referência zero/negativa). Testes.
- [ ] A.7 Eventos de histórico `EventoDespesa`/`EventoReceita`, `CategoriaHistorico`, `km` anulável na **linha do tempo** (`inicio/**`, arquivo compartilhado): **movido para a Etapa C**. O extrato unificado (`financeiro/dominio/extrato.dart`) já está feito e é independente.

## Etapa A2 — UI isolada (independente dos lembretes; contra `FinanceiroRepositorio` com fake em memória)
- [x] A2.1 Interface `FinanceiroRepositorio` (domínio) + fake de teste. Sem Drift.
- [x] A2.2 `despesa_page` e `receita_page` (máscara, capitalização, seletor de categoria, "+ Nova categoria", odômetro opcional, diálogo de conflito compartilhado, excluir com desfazer). Widget tests.
- [x] A2.3 Seletor de categorias e "Gerenciar categorias" (renomear/arquivar/reativar). Widget tests.
- [x] A2.4 Histórico financeiro (extrato, filtros, busca, totais, estados vazios). Widget tests.
- [x] A2.5 Relatórios: cartões, comparativos, distribuição e gráficos (resumo textual e tabela). Widget tests, tema escuro atual, fonte 200%, semântica.
- [x] A2.7 Ajustes das decisões: F11 (data futura, domínio + formulário), F13 (`CategoriaReceita.outras.exigeDescricao`), F2 aprovada, seletor `DropdownMenu` pesquisável com "Nova categoria" sempre visível e restauração ao cancelar.
- [x] A2.8 Revisão crítica: aritmética de percentuais só com inteiros (`percentualInteiro`), desempate determinístico em `percentuaisQueFecham`, testes de regressão, tela 320 dp com fonte 200%.
- [x] A2.6 Validação visual e de teclado no emulador `Pixel8` com ambiente de demonstração isolado (`tool/demo_financeiro.dart`, repositório em memória, dados fictícios): resolução normal, 360 dp e fonte 200%; teclado (setas, Enter, Escape, Tab, foco); contraste. Defeitos corrigidos com testes de regressão (ver `uat/README.md`). Acabamento visual aprovado (22/12/2026): Data/Hora, cartões Combustível/Manutenção e rótulos/odômetro adaptam-se a fonte ampliada e 360 dp; etapas **A e A2 encerradas**; B só com nova autorização.

## Etapa B — Persistência e backup (**somente após os lembretes na `main`**; rebase obrigatório)
- [ ] B.1 Atualizar o worktree sobre a `main` com schema 7/formato 4; reler `registros_locais`, `banco_local`, `backup_local` e o hook `aoMudarOdometro`.
- [ ] B.2 Tabelas `categorias_financeiras`, `despesas`, `receitas`, coluna `despesa_id`, `OrigemLeitura.despesa`, schema 8; **regenerar** `banco_local.g.dart`. Testes de migração 7→8, 6→8, 1→8 (fixture `banco_v7`).
- [ ] B.3 `FinanceiroLocais` (despesa, receita, categorias) com transação única, leitura vinculada via `RegistrosLocais`, escopo por conta/veículo, exclusão/desfazer reavaliando a leitura. Testes: retroativo, conflito, correção, rollback, edição com adição/remoção de odômetro, desfazer sem odômetro, escopo.
- [ ] B.4 Integração com lembretes por km: despesa com odômetro dispara a mesma reavaliação. Teste de integração.
- [ ] B.5 Backup formato 5 (exportar/restaurar/prever) com D-R1 integral. Testes: v1–v5, ida e volta, cada recusa, idempotência, banco intacto, mensagem de versão não suportada.

## Etapa C — Integração de UI (arquivos compartilhados; mudanças mínimas, commits separados)
- [ ] C.1 Botão central (`inicio_page.dart`): Registrar despesa/receita; leitura/edição/exclusão com desfazer. Testes de widget e regressão.
- [ ] C.2 Linha do tempo e `detalhes_veiculo_page.dart`: categorias, filtros, acesso ao histórico financeiro. **Filtros do histórico financeiro compactos/recolhíveis** (decisão da validação A2.6): com fonte 200% em 360 dp o cabeçalho de filtros (veículo, período, tipos) ocupa mais de uma tela antes da lista; usar painel recolhível (resumo do filtro ativo + "Filtros" que expande) ou cabeçalho fixo compacto, com teste de widget em fonte 200%.
- [ ] C.3 Injeção do `FinanceiroLocais` (`main.dart`, `area_*`) no padrão dos lembretes.
- [ ] C.4 Relatórios: `CarregadorRelatorio` com despesas e receitas; troca dos rótulos ("Despesas totais registradas").

## Etapa D — Verificação e entrega
- [ ] D.1 `flutter analyze` sem problemas; `flutter test` completo; build APK debug.
- [ ] D.2 Revisão de código (`/code-review`) e de segurança (`/security-review`); corrigir achados.
- [ ] D.3 Roteiro UAT (`uat.md`) em emulador `Pixel8` (`adb -s emulator-5554`), dados fictícios; Samsung pessoal intocado.
- [ ] D.4 Versão `1.7.0+9` e changelog **somente na integração** (`pubspec.yaml`); atualizar `docs/coordenacao.md`.
- [ ] D.5 `openspec validate mobile-gestao-financeira --strict`; arquivar após conclusão verificada.

## Roteiro UAT previsto
1. Atualizar sobre a versão anterior: tudo preservado; nenhuma despesa ou receita.
2. Registrar despesa mínima e completa; categoria personalizada criada no formulário.
3. Despesa com odômetro: retroativa, conflito, correção com motivo; editar adicionando/removendo odômetro; excluir/desfazer.
4. Registrar receita; excluir/desfazer; busca e filtros na linha do tempo e no histórico financeiro.
5. Relatórios: conferir totais, saldo, custo bruto × líquido, comparativos, distribuição e evolução.
6. Backup v5, restauração em instalação limpa, arquivo inválido bloqueado, backup anterior restaurado.
7. Tema escuro atual, fonte 200%, leitor de tela, teclado (busca de categoria).
