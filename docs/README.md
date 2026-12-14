# Documentação — MeusVeiculos

Fonte de verdade do projeto. Nenhum código de produto foi escrito ainda — esta é a fase de descoberta e especificação (ver restrições no final).

## Diretriz de entrega

O produto será desenvolvido completo por módulos, em entregas incrementais com integração contínua. PostgreSQL é a tecnologia de persistência planejada/indicada; a exclusividade dessa tecnologia continua pendente de decisão.

## Ordem de leitura recomendada

1. **`analise-app-referencia.md`** — análise estática do aplicativo de referência (Drivvo), só pesquisa funcional. FATO/INFERÊNCIA/NÃO DETERMINADO.
2. **`catalogo-funcionalidades-e-requisitos.md`** — fonte única do roadmap detalhado (seção 8) e da definição do produto: o que entra (essencial/complementar/descartado), requisitos, histórias, regras, critérios de aceite e **perguntas de produto pendentes**.
3. **`modelo-de-dominio.md`** — bounded contexts, entidades, value objects, agregados, serviços de domínio, casos de uso, eventos de domínio.
4. **`arquitetura.md`** — arquitetura técnica (Flutter, ASP.NET Core/.NET 11, PostgreSQL, API REST, offline/sync, segurança, testabilidade).
5. **`convencoes.md`** — nomenclatura PT-BR sem acentuação para código, banco, API e testes.

## Estado atual

- Fase de descoberta e especificação em andamento. Nenhuma linha de código de produto foi escrita.
- Há **perguntas de produto em aberto** (`catalogo-funcionalidades-e-requisitos.md`, seção 7) que precisam de decisão do usuário antes de iniciar a implementação.
- Nenhum asset, texto, marca, ícone ou código do aplicativo de referência foi ou será reproduzido.
