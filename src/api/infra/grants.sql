GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE
  public."AspNetRoles", public."AspNetUsers", public."AspNetRoleClaims",
  public."AspNetUserClaims", public."AspNetUserLogins", public."AspNetUserRoles",
  public."AspNetUserTokens", public."OpenIddictApplications", public."OpenIddictScopes",
  public."OpenIddictAuthorizations", public."OpenIddictTokens", public."Veiculos",
  public."Sessoes", public."Convites", public."Eventos", public."Outbox"
TO mv_runtime;
GRANT USAGE ON SEQUENCE public."AspNetRoleClaims_Id_seq", public."AspNetUserClaims_Id_seq" TO mv_runtime;
