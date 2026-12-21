# Diagnóstico remoto somente leitura

Inspeção autorizada em 20/12/2026; nenhuma alteração ou implantação remota foi realizada. Os resultados são instantâneos e devem ser conferidos novamente durante uma implantação autorizada.

- TCP 18025 não apareceu em escuta. A rede `proxy-network` existe; o NPM estava em `172.16.2.7`.
- Um serviço existente possui o alias genérico `api`. Não foram encontrados os aliases específicos propostos nos participantes inspecionados. Os nomes dos serviços Staging foram tornados específicos para evitar registrar os nomes genéricos na rede externa.
- Os dois domínios propostos resolveram para o IPv4 público observado na VPS. Não foram encontrados nas configurações geradas do NPM nem nas entradas não excluídas, ativas ou inativas, das tabelas de proxy, redirecionamento e hosts mortos consultadas em modo somente leitura.
- A VPS apresentou 4 CPUs, aproximadamente 10 GiB de memória disponível e 147 GiB livres no filesystem examinado. Não há swap. Valores variam com a carga.
- O diretório de Staging proposto não existia; sua criação, posse, permissões, certificados e secrets não puderam ser verificados. O diretório pai tinha acesso restrito ao proprietário/grupo.
- Docker e Compose estão disponíveis; `gpg` e `python3` também. Não havia projeto Compose Staging com o nome proposto na listagem. Há um container não relacionado em reinício, que não foi modificado.

Antes de implantar, reconferir disponibilidade de porta, participantes e aliases da rede, IP do NPM, hosts cadastrados no NPM, DNS e TLS, permissões Linux e recursos. Preparar material seguro, rotina de armazenamento externo e teste de restauração; não usar dados reais antes das proteções aplicáveis. A autorização desta inspeção não autoriza implantação.
