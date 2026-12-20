#!/bin/bash
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")/.."
root=$(mktemp -d /tmp/mv-validation-XXXXXX)
project=mvcheck$(openssl rand -hex 5)
export COMPOSE_PROJECT_NAME=$project PROXY_NETWORK=${project}-edge
cleanup() {
  docker compose -f docker-compose.staging.yml down --volumes --remove-orphans >/dev/null 2>&1 || true
  docker compose -f docker-compose.production.yml down --volumes --remove-orphans >/dev/null 2>&1 || true
  docker network rm "$PROXY_NETWORK" >/dev/null 2>&1 || true
  docker image rm "${project}-api:local" >/dev/null 2>&1 || true
  rm -rf -- "$root"
}
trap cleanup EXIT
chmod 700 "$root"
mkdir "$root/certs"
export ISSUER=https://staging.local/ ALLOWED_HOST=staging.local TRUSTED_PROXY_IP=172.30.0.2
export SMTP_HOST=smtp.invalid SMTP_PORT=587 SMTP_FROM=test@example.invalid SMTP_USER=test
export CERT_DIR=$root/certs
for n in admin migration runtime signing-password encryption-password smtp-password; do openssl rand -hex 24 > "$root/$n"; done
admin=$(cat "$root/admin"); migration=$(cat "$root/migration"); runtime=$(cat "$root/runtime")
printf 'Host=postgres;Database=meusveiculos_staging;Username=mv_migrations;Password=%s' "$migration" > "$root/migration-connection"
printf 'Host=postgres;Database=meusveiculos_staging;Username=mv_runtime;Password=%s' "$runtime" > "$root/runtime-connection"
for name in sign encrypt; do
  openssl req -x509 -newkey rsa:2048 -nodes -keyout "$root/$name.key" -out "$root/$name.crt" -days 1 -subj "/CN=$name" >/dev/null 2>&1
  if [ "$name" = sign ]; then pass=$(cat "$root/signing-password"); else pass=$(cat "$root/encryption-password"); fi
  openssl pkcs12 -export -out "$root/certs/$name.pfx" -inkey "$root/$name.key" -in "$root/$name.crt" -passout "pass:$pass" >/dev/null 2>&1
done
chown root:1654 "$root"/{migration-connection,runtime-connection,signing-password,encryption-password,smtp-password} "$root/certs/"*.pfx
chmod 440 "$root"/{migration-connection,runtime-connection,signing-password,encryption-password,smtp-password} "$root/certs/"*.pfx
chown root:1654 "$root/certs"; chmod 750 "$root/certs"
chmod 400 "$root"/{admin,migration,runtime}
export ADMIN_PASSWORD_FILE=$root/admin MIGRATION_PASSWORD_FILE=$root/migration RUNTIME_PASSWORD_FILE=$root/runtime
export MIGRATION_CONNECTION_FILE=$root/migration-connection RUNTIME_CONNECTION_FILE=$root/runtime-connection
export SIGNING_PASSWORD_FILE=$root/signing-password ENCRYPTION_PASSWORD_FILE=$root/encryption-password SMTP_PASSWORD_FILE=$root/smtp-password
export API_IMAGE=meusveiculos-api:latest POSTGRES_IMAGE=postgres:17-alpine POSTGRES_UID_GID=70:70
docker compose -f docker-compose.staging.yml config --quiet
docker compose -f docker-compose.production.yml config --quiet
echo 'Compose configs valid'
docker network create "$PROXY_NETWORK" >/dev/null
docker compose -f docker-compose.staging.yml build --quiet
docker compose -f docker-compose.staging.yml up -d --wait --wait-timeout 180 api
docker compose -f docker-compose.staging.yml exec -T api sh -c 'id; stat -c "%a %u:%g %n" /run/secrets/runtime_connection /certs/sign.pfx; test -r /run/secrets/runtime_connection && test ! -w /run/secrets/runtime_connection'
if docker compose -f docker-compose.staging.yml run --no-deps --rm -e ASPNETCORE_ENVIRONMENT=Production api >"$root/block.log" 2>&1; then echo 'Production unexpectedly started'; exit 1; fi
grep -q 'Perfil publicado bloqueado' "$root/block.log"
echo 'Production startup blocked'
printf '%s\n' 'DO $$ BEGIN IF has_schema_privilege(current_user, '\''public'\'', '\''CREATE'\'') OR has_table_privilege(current_user, '\''public."__EFMigrationsHistory"'\'', '\''SELECT'\'') OR EXISTS (SELECT 1 FROM pg_roles WHERE rolname=current_user AND (rolsuper OR rolcreatedb OR rolcreaterole OR rolreplication OR rolbypassrls)) THEN RAISE EXCEPTION '\''runtime overprivileged'\''; END IF; END $$;' | docker compose -f docker-compose.staging.yml exec -T -e PGPASSWORD="$runtime" postgres psql -h postgres -U mv_runtime -d meusveiculos_staging -v ON_ERROR_STOP=1
printf '%s\n' 'SELECT count(*) FROM public."AspNetUsers";' | docker compose -f docker-compose.staging.yml exec -T -e PGPASSWORD="$runtime" postgres psql -h postgres -U mv_runtime -d meusveiculos_staging -v ON_ERROR_STOP=1
echo 'Staging provision, migrations, grants and runtime privileges verified'

docker compose -f docker-compose.staging.yml down --volumes --remove-orphans >/dev/null
chown root:70 "$root"/{admin,migration,runtime}; chmod 440 "$root"/{admin,migration,runtime}
export API_IMAGE="${project}-api:local"
docker compose -f docker-compose.production.yml up -d --wait --wait-timeout 90 postgres
docker compose -f docker-compose.production.yml run --rm provision
echo 'Production composition PostgreSQL and provision completed'
if docker compose -f docker-compose.production.yml run --no-deps --rm migrations >"$root/block-migrations.log" 2>&1; then echo 'Production migrations unexpectedly started'; exit 1; fi
grep -q 'Perfil publicado bloqueado' "$root/block-migrations.log"
echo 'Production migrations blocked as expected'
