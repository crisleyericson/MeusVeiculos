#!/bin/bash
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")/.."
root=$(mktemp -d /tmp/mv-prod-check-XXXXXX)
project=mvprod$(openssl rand -hex 5)
export COMPOSE_PROJECT_NAME=$project PROXY_NETWORK=${project}-edge API_IMAGE=${project}-api:local
export POSTGRES_IMAGE=postgres:17-alpine POSTGRES_UID_GID=70:70
cleanup() {
  docker compose -f docker-compose.production.yml -f "$root/override.yml" down --volumes --remove-orphans >/dev/null 2>&1 || true
  docker network rm "$PROXY_NETWORK" >/dev/null 2>&1 || true
  docker image rm "$API_IMAGE" >/dev/null 2>&1 || true
  rm -rf -- "$root"
}
trap cleanup EXIT
mkdir "$root/certs" "$root/tls" "$root/probe" "$root/smtp-output"
chown 1654:1654 "$root/smtp-output"
chmod 700 "$root"
export ISSUER=https://production.local/ ALLOWED_HOST=production.local
export TRUSTED_PROXY_IP=172.29.$((RANDOM % 200 + 10)).2
subnet=${TRUSTED_PROXY_IP%.*}.0/24
export SMTP_HOST=test-smtp SMTP_PORT=2525 SMTP_FROM=test@example.invalid SMTP_USER=test
export CERT_DIR=$root/certs TEST_TLS_DIR=$root/tls
for name in admin migration runtime signing-password encryption-password smtp-password; do openssl rand -hex 24 > "$root/$name"; done
migration=$(cat "$root/migration"); runtime=$(cat "$root/runtime")
printf 'Host=postgres;Database=meusveiculos;Username=mv_migrations;Password=%s' "$migration" > "$root/migration-connection"
printf 'Host=postgres;Database=meusveiculos;Username=mv_runtime;Password=%s' "$runtime" > "$root/runtime-connection"
for name in sign encrypt; do
  openssl req -x509 -newkey rsa:2048 -nodes -keyout "$root/$name.key" -out "$root/$name.crt" -days 1 -subj "/CN=$name" >/dev/null 2>&1
  if [ "$name" = sign ]; then pass=$(cat "$root/signing-password"); else pass=$(cat "$root/encryption-password"); fi
  openssl pkcs12 -export -out "$root/certs/$name.pfx" -inkey "$root/$name.key" -in "$root/$name.crt" -passout "pass:$pass" >/dev/null 2>&1
done
openssl req -new -x509 -key "$root/sign.key" -out "$root/reused.crt" -days 1 -subj '/CN=reused-key' >/dev/null 2>&1
openssl pkcs12 -export -out "$root/certs/reused.pfx" -inkey "$root/sign.key" -in "$root/reused.crt" -passout "pass:$(cat "$root/encryption-password")" >/dev/null 2>&1
printf 'not a certificate' > "$root/certs/invalid.pfx"
openssl req -new -newkey rsa:2048 -nodes -keyout "$root/expired.key" -out "$root/expired.csr" -subj '/CN=expired' >/dev/null 2>&1
openssl x509 -req -in "$root/expired.csr" -signkey "$root/expired.key" -days 0 -out "$root/expired.crt" >/dev/null 2>&1
openssl pkcs12 -export -out "$root/certs/expired.pfx" -inkey "$root/expired.key" -in "$root/expired.crt" -passout "pass:$(cat "$root/signing-password")" >/dev/null 2>&1
openssl ecparam -name prime256v1 -genkey -noout -out "$root/ec.key"
openssl req -new -x509 -key "$root/ec.key" -out "$root/ec.crt" -days 1 -subj '/CN=wrong-encryption-key' >/dev/null 2>&1
openssl pkcs12 -export -out "$root/certs/ec.pfx" -inkey "$root/ec.key" -in "$root/ec.crt" -passout "pass:$(cat "$root/encryption-password")" >/dev/null 2>&1
openssl req -x509 -newkey rsa:2048 -nodes -keyout "$root/tls/tls.key" -out "$root/tls/tls.crt" -days 1 -subj '/CN=production.local' >/dev/null 2>&1
openssl req -x509 -newkey rsa:2048 -nodes -keyout "$root/tls/smtp.key" -out "$root/tls/smtp.crt" -days 1 -subj '/CN=test-smtp' -addext 'subjectAltName=DNS:test-smtp' >/dev/null 2>&1
chmod 444 "$root/tls/tls.crt" "$root/tls/smtp.crt"
chown root:101 "$root/tls/tls.key"; chown root:1654 "$root/tls/smtp.key"
chmod 440 "$root/tls/tls.key" "$root/tls/smtp.key"
chown root:70 "$root"/{admin,migration,runtime}; chmod 440 "$root"/{admin,migration,runtime}
chown root:1654 "$root"/{migration-connection,runtime-connection,signing-password,encryption-password,smtp-password} "$root/certs/"*.pfx
chmod 440 "$root"/{migration-connection,runtime-connection,signing-password,encryption-password,smtp-password} "$root/certs/"*.pfx
chown root:1654 "$root/certs"; chmod 750 "$root/certs"
export ADMIN_PASSWORD_FILE=$root/admin MIGRATION_PASSWORD_FILE=$root/migration RUNTIME_PASSWORD_FILE=$root/runtime
export MIGRATION_CONNECTION_FILE=$root/migration-connection RUNTIME_CONNECTION_FILE=$root/runtime-connection
export SIGNING_PASSWORD_FILE=$root/signing-password ENCRYPTION_PASSWORD_FILE=$root/encryption-password SMTP_PASSWORD_FILE=$root/smtp-password
export TEST_PROBE_DIR=$root/probe TEST_SMTP_OUTPUT=$root/smtp-output
# Build a test-only process which uses the application's actual SmtpTls adapter and key ring.
docker run --rm -v "$PWD/staging/production-probe:/src:ro" -v "$TEST_PROBE_DIR:/out" mcr.microsoft.com/dotnet/sdk:10.0 sh -c 'cp -r /src /tmp/probe && dotnet publish /tmp/probe/Probe.csproj -o /out >/dev/null'
cat > "$root/override.yml" <<'EOF'
services:
  api:
    environment: {SSL_CERT_FILE: /tls/smtp.crt}
    volumes:
      - '${TEST_PROBE_DIR}:/probe:ro'
      - '${TEST_TLS_DIR}/smtp.crt:/tls/smtp.crt:ro'
  test-smtp:
    image: python:3.13-alpine
    user: '1654:1654'
    command: ['python', '/test/smtp.py']
    volumes:
      - '${PWD}/staging/production-probe/smtp.py:/test/smtp.py:ro'
      - '${TEST_TLS_DIR}:/tls:ro'
      - '${TEST_SMTP_OUTPUT}:/output'
    networks: [edge]
    cap_drop: [ALL]
    security_opt: [no-new-privileges:true]
  test-proxy:
    image: nginxinc/nginx-unprivileged:alpine
    depends_on:
      api: {condition: service_healthy}
    ports: ['127.0.0.1::8443']
    volumes:
      - '${PWD}/staging/test-proxy.conf:/etc/nginx/conf.d/default.conf:ro'
      - '${TEST_TLS_DIR}:/tls:ro'
    networks:
      edge:
        ipv4_address: ${TRUSTED_PROXY_IP}
    cap_drop: [ALL]
    security_opt: [no-new-privileges:true]
EOF
compose=(docker compose -f docker-compose.production.yml -f "$root/override.yml")
"${compose[@]}" config --quiet
docker network create --subnet "$subnet" --ip-range "${TRUSTED_PROXY_IP%.*}.128/25" "$PROXY_NETWORK" >/dev/null
docker build -q -t "$API_IMAGE" . >/dev/null
"${compose[@]}" up -d --wait --wait-timeout 180
"${compose[@]}" exec -T api printenv ASPNETCORE_ENVIRONMENT
"${compose[@]}" exec -T api sh -c 'id; stat -c "%a %u:%g %n" /run/secrets/runtime_connection /certs/sign.pfx; test -r /run/secrets/runtime_connection && test ! -w /run/secrets/runtime_connection'
"${compose[@]}" run --no-deps --rm --user 12345:12345 --entrypoint sh api -c 'test ! -r /run/secrets/runtime_connection && test ! -r /certs/sign.pfx'
echo 'Secrets and certificates denied to unrelated UID'
port=$("${compose[@]}" port test-proxy 8443); port=${port##*:}
for path in /health /.well-known/openid-configuration; do
  code=$(curl -sS --noproxy '*' --cacert "$root/tls/tls.crt" --resolve "production.local:$port:127.0.0.1" -o "$root/response" -w '%{http_code}' "https://production.local:$port$path")
  [ "$code" = 200 ] || { echo "Unexpected $path: $code"; exit 1; }
  if [ "$path" != /health ]; then python3 -c 'import json,sys; assert json.load(open(sys.argv[1]))["issuer"] == "https://production.local/"' "$root/response"; fi
  echo "$path HTTPS 200"
done
[ "$(curl -sk -o /dev/null -w '%{http_code}' -H 'Host: invalid.local' "https://127.0.0.1:$port/health")" = 400 ]
"${compose[@]}" exec -T postgres wget -S -O /dev/null --header='Host: production.local' --header='X-Forwarded-Proto: https' http://api:8080/ >"$root/untrusted" 2>&1 || true
grep -q 'HTTP/1.1 400' "$root/untrusted"
openapi=$(curl -sk -o /dev/null -w '%{http_code}' -H 'Host: production.local' "https://127.0.0.1:$port/openapi/v1.json")
case "$openapi" in 401|403|404) echo "OpenAPI denied: $openapi";; *) echo "Unexpected OpenAPI response: $openapi"; exit 1;; esac
printf '%s\n' 'DO $$ BEGIN IF has_schema_privilege(current_user, '\''public'\'', '\''CREATE'\'') OR has_table_privilege(current_user, '\''public."__EFMigrationsHistory"'\'', '\''SELECT'\'') OR EXISTS (SELECT 1 FROM pg_roles WHERE rolname=current_user AND (rolsuper OR rolcreatedb OR rolcreaterole OR rolreplication OR rolbypassrls)) THEN RAISE EXCEPTION '\''runtime overprivileged'\''; END IF; END $$;' | "${compose[@]}" exec -T -e PGPASSWORD="$runtime" postgres psql -h postgres -U mv_runtime -d meusveiculos -v ON_ERROR_STOP=1
cat <<'SQL' | "${compose[@]}" exec -T -e PGPASSWORD="$runtime" postgres psql -h postgres -U mv_runtime -d meusveiculos -v ON_ERROR_STOP=1
BEGIN;
INSERT INTO public."AspNetRoles" ("Id", "Name", "NormalizedName", "ConcurrencyStamp") VALUES ('00000000-0000-0000-0000-000000000001', 'temporary', 'TEMPORARY', 'temporary');
UPDATE public."AspNetRoles" SET "Name"='updated' WHERE "Id"='00000000-0000-0000-0000-000000000001';
DELETE FROM public."AspNetRoles" WHERE "Id"='00000000-0000-0000-0000-000000000001';
ROLLBACK;
SQL
if printf '%s\n' 'CREATE TABLE public.test_forbidden (id int);' | "${compose[@]}" exec -T -e PGPASSWORD="$runtime" postgres psql -h postgres -U mv_runtime -d meusveiculos -v ON_ERROR_STOP=1 >"$root/ddl" 2>&1; then echo 'Runtime DDL unexpectedly allowed'; exit 1; fi
echo 'Runtime query allowed, DDL denied'
negative() {
  name=$1; shift
  set +e
  timeout 15s "${compose[@]}" run --no-deps --rm "$@" api >"$root/negative.log" 2>&1
  result=$?
  set -e
  if [ "$result" -eq 0 ] || [ "$result" -eq 124 ]; then echo "Unexpected startup or timeout: $name"; exit 1; fi
  echo "Rejected: $name"
}
negative missing-secret -e SIGNING_PASSWORD_FILE=/missing-secret
negative missing-certificate -e Keys__Signing=/certs/missing.pfx
negative invalid-certificate -e Keys__Signing=/certs/invalid.pfx
negative expired-certificate -e Keys__Signing=/certs/expired.pfx
negative incompatible-encryption-certificate -e Keys__Encryption=/certs/ec.pfx
negative reused-private-key -e Keys__Encryption=/certs/reused.pfx
negative duplicate-certificates -e Keys__Signing=/certs/encrypt.pfx -e SIGNING_PASSWORD_FILE=/run/secrets/encryption_password
negative http-issuer -e Issuer=http://production.local/
negative missing-proxy -e ForwardedHeaders__TrustedProxy=
negative invalid-data-protection -e Keys__Directory=/missing/keys
"${compose[@]}" exec -T api sh -c 'echo "<key><masterKey>plaintext</masterKey></key>" > /app/keys/key-bad.xml'
negative unencrypted-key-ring
grep -q 'material nao protegido' "$root/negative.log"
"${compose[@]}" exec -T api rm /app/keys/key-bad.xml
negative invalid-smtp -e Smtp__Port=not-a-port
printf '%s\n' 'CREATE TABLE public.validation_persistence (id int); INSERT INTO public.validation_persistence VALUES (42);' | "${compose[@]}" exec -T postgres psql -U mv_admin -d meusveiculos -v ON_ERROR_STOP=1
"${compose[@]}" restart postgres >/dev/null
for i in $(seq 1 30); do if "${compose[@]}" exec -T postgres pg_isready -U mv_admin -d meusveiculos >/dev/null 2>&1; then break; fi; sleep 1; done
printf '%s\n' 'SELECT 1/(count(*)::int) FROM public.validation_persistence WHERE id=42;' | "${compose[@]}" exec -T postgres psql -U mv_admin -d meusveiculos -v ON_ERROR_STOP=1
echo 'PostgreSQL persistence verified'

"${compose[@]}" exec -T api sh -c 'grep -q encryptedSecret /app/keys/key-*.xml'
protected=$("${compose[@]}" run --no-deps --rm --entrypoint dotnet api /probe/Probe.dll protect | tail -1)
"${compose[@]}" restart api >/dev/null
printf '%s\n' "$protected" | "${compose[@]}" run --no-deps --rm -T --entrypoint dotnet api /probe/Probe.dll unprotect
"${compose[@]}" run --no-deps --rm --entrypoint dotnet api /probe/Probe.dll smtp
test -f "$TEST_SMTP_OUTPUT/delivered"
echo 'Protected data recovered after API restart; SmtpTls delivered via STARTTLS'
