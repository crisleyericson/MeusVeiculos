# Design

## Context

O NPM compartilha uma rede que já tem um alias `api`. A aplicação aceita bootstrap por configuração, e os dados Data Protection dependem de certificados externos. Consulte a proposta e as specs.

## Goals / Non-Goals

**Goals:** validar recuperação real, backup, restauração, bootstrap protegido e isolamento de nomes.

**Non-Goals:** alterar contratos, Production, Development ou Flutter; implantar ou alterar infraestrutura remota.

## Decisions

- Aliases explícitos na rede externa; NPM usa exclusivamente esses nomes. Nome genérico foi rejeitado por colisão observada.
- Bootstrap deve ler material de arquivo protegido, evitando argumentos, variáveis persistentes no Docker e logs. Preservar a transação e bloqueio existentes.
- Backup consistente do PostgreSQL, anel e certificados com controle de acesso; restaurar em destino explicitamente indicado. Não presumir compatibilidade reversa de migrations.
- Validação em ambientes descartáveis, com dados sintéticos e SMTP autenticado. A VPS será somente inspecionada.

## Risks / Trade-offs

- [Conteúdo sensível no backup] → acesso restrito, criptografia e armazenamento externo sob controle operacional.
- [Schema incompatível] → restauração coordenada com a versão de imagem correspondente e teste isolado.
- [Rotação de chaves simultânea] → coordenar janela operacional e capturar materiais associados.

## Migration Plan

Após aprovação separada de implantação, verificar rede, DNS, permissões, backups e recursos; usar imagem identificada. Rollback requer compatibilidade comprovada ou restauração coordenada de banco e chaves, considerando perda posterior ao backup.
