\getenv migration_password MIGRATION_PASSWORD
\getenv runtime_password RUNTIME_PASSWORD
SELECT 'CREATE ROLE mv_migrations LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS' WHERE NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'mv_migrations') \gexec
SELECT 'CREATE ROLE mv_runtime LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS' WHERE NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'mv_runtime') \gexec
ALTER ROLE mv_migrations NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS;
ALTER ROLE mv_runtime NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS;
DO $$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_auth_members m JOIN pg_roles r ON r.oid = m.member WHERE r.rolname IN ('mv_runtime', 'mv_migrations')) THEN
    RAISE EXCEPTION 'Os papeis da aplicacao nao podem ser membros de outros papeis';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_class c JOIN pg_roles r ON r.oid = c.relowner WHERE r.rolname = 'mv_runtime') THEN
    RAISE EXCEPTION 'O papel runtime nao pode ser proprietario de objetos';
  END IF;
END $$;
SELECT format('ALTER ROLE mv_migrations PASSWORD %L', :'migration_password') \gexec
SELECT format('ALTER ROLE mv_runtime PASSWORD %L', :'runtime_password') \gexec
SELECT format('REVOKE ALL ON DATABASE %I FROM PUBLIC', current_database()) \gexec
SELECT format('GRANT CONNECT ON DATABASE %I TO mv_migrations, mv_runtime', current_database()) \gexec
REVOKE ALL ON SCHEMA public FROM PUBLIC;
ALTER SCHEMA public OWNER TO mv_migrations;
GRANT USAGE ON SCHEMA public TO mv_runtime;
