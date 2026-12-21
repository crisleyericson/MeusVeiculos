# Design

- **Validação pura** (`avaliarLeitura`, domínio): recebe as leituras, km, data e id ignorado; devolve o conflito (anterior, posterior, sugestão) ou nulo. Regra inalterada: sem correção, a leitura fica entre a anterior e a posterior por data; correção posterior não limita. Regressão real continua exigindo motivo.
- **Sugestão de data inicial**: só quando a leitura posterior é a `inicial` e `km >= inicial.km`; a data sugerida é o início do dia da nova leitura (ou do dia da primeira outra leitura, o que for anterior). Só é oferecida se, com a data ajustada, a leitura passaria (simulação).
- **Data da inicial**: `RegistrosLocais.ajustarDataLeituraInicial` altera `data_hora` da leitura `inicial-<id>`, revalidando a sequência; não pode ser futura. `CadastroVeiculo.dataLeituraInicial` (nulo = agora) alimenta o cadastro e a edição.
- **Migração**: nenhuma; leituras iniciais existentes mantêm a data (criado_em) e podem ser editadas. Nada é corrigido automaticamente.
- **Backup**: formato 2 inalterado (já grava `dataHora` da leitura). Backups antigos restauram como antes.
- **Duplicidade**: `PossivelDuplicidade` lançada por `salvarAbastecimento` quando existe outro abastecimento do veículo com mesmo dia, km, combustível e total, salvo `confirmouDuplicidade`.
- **Formatação**: `CampoNumero` (FocusNode + `lerInteiro`/`lerDecimal`) normaliza ao perder o foco; prefixos/sufixos na decoração, para o texto continuar numérico.
- **Alternativas rejeitadas**: coluna `data_leitura_inicial` em `veiculos` (duplica a fonte da verdade); migração que reescreve a data das iniciais (altera histórico sem consentimento); bloquear mesmo km (rejeitado pela pessoa).
