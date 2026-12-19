-- Modelo para revisão em banco isolado, após migrations; NÃO executado.
-- Executar como administrador conectado ao banco dedicado meusveiculos.
-- Criar previamente o papel mv_api como LOGIN, NOSUPERUSER, NOCREATEDB,
-- NOCREATEROLE, NOREPLICATION, NOBYPASSRLS e sem membros ou ownership;
-- provisionar sua credencial de forma segura fora deste arquivo.
-- O papel de migrations deve ser distinto e proprietário dos objetos.
-- Revisar também privilégios herdados e grupos antes de liberar acesso.
BEGIN;
REVOKE CONNECT ON DATABASE meusveiculos FROM PUBLIC;
GRANT CONNECT ON DATABASE meusveiculos TO mv_api;
REVOKE CREATE ON SCHEMA public FROM PUBLIC;
GRANT USAGE ON SCHEMA public TO mv_api;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE
  public."AspNetRoles", public."AspNetUsers", public."AspNetRoleClaims",
  public."AspNetUserClaims", public."AspNetUserLogins", public."AspNetUserRoles",
  public."AspNetUserTokens", public."OpenIddictApplications",
  public."OpenIddictScopes", public."OpenIddictAuthorizations",
  public."OpenIddictTokens", public."Veiculos", public."Sessoes",
  public."Convites", public."Eventos", public."Outbox"
TO mv_api;
GRANT USAGE ON SEQUENCE public."AspNetRoleClaims_Id_seq", public."AspNetUserClaims_Id_seq" TO mv_api;
COMMIT;
-- Revisar os privilégios em banco isolado antes de executar este modelo.
-- Nenhum privilégio automático é concedido a tabelas futuras ou a
-- __EFMigrationsHistory/RefreshTokensLegado.
