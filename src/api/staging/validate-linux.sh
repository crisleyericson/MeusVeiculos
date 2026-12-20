#!/bin/bash
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")/.."
root=$(mktemp -d /tmp/mv-validation-XXXXXX)
project=mvcheck$(openssl rand -hex 5)
restore_project=${project}restore
export COMPOSE_PROJECT_NAME=$project PROXY_NETWORK=${project}-edge
cleanup() {
  COMPOSE_PROJECT_NAME="$restore_project" docker compose -f docker-compose.staging.yml down --volumes --remove-orphans >/dev/null 2>&1 || true
  COMPOSE_PROJECT_NAME="$project" docker compose -f docker-compose.staging.yml down --volumes --remove-orphans >/dev/null 2>&1 || true
  docker network rm "$PROXY_NETWORK" >/dev/null 2>&1 || true
  docker image rm "${project}-api:local" >/dev/null 2>&1 || true
  docker image rm "${restore_project}-api:local" >/dev/null 2>&1 || true
  rm -rf -- "$root"
}
trap cleanup EXIT
chmod 700 "$root"
mkdir "$root/certs" "$root/ca"
python3 - "$root" <<'PY'
import io, subprocess, sys, tarfile
from pathlib import Path
root = Path(sys.argv[1])
for index, entry in enumerate(("../escape", "/absolute", "keys/link")):
    stream = io.BytesIO()
    with tarfile.open(fileobj=stream, mode="w") as archive:
        member = tarfile.TarInfo(entry)
        if entry.endswith("link"):
            member.type = tarfile.SYMTYPE
            member.linkname = "../../escape"
        else:
            member.size = 1
        archive.addfile(member, io.BytesIO(b"x") if member.isfile() else None)
    result = subprocess.run(["python3", "staging/extract-backup.py", str(root / f"malicious-{index}")],
                            input=stream.getvalue(), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    assert result.returncode != 0 and not (root / "escape").exists()
print('Backup extraction rejected traversal, absolute path and symlink')
PY
export ISSUER=https://staging.local/ ALLOWED_HOST=staging.local TRUSTED_PROXY_IP=172.30.0.2
export SMTP_HOST=mailpit SMTP_PORT=1025 SMTP_FROM=test@example.invalid SMTP_USER=test
export CERT_DIR=$root/certs
for n in admin migration runtime signing-password encryption-password smtp-password; do openssl rand -hex 24 > "$root/$n"; done
openssl req -x509 -newkey rsa:2048 -nodes -keyout "$root/ca.key" -out "$root/ca/ca.crt" -days 1 -subj '/CN=Staging Test CA' -addext 'basicConstraints=critical,CA:TRUE' -addext 'keyUsage=critical,keyCertSign,cRLSign' >/dev/null 2>&1
openssl req -new -newkey rsa:2048 -nodes -keyout "$root/mailpit.key" -out "$root/mailpit.csr" -subj '/CN=mailpit' >/dev/null 2>&1
printf 'basicConstraints=critical,CA:FALSE\nkeyUsage=critical,digitalSignature,keyEncipherment\nsubjectAltName=DNS:mailpit\nextendedKeyUsage=serverAuth\n' > "$root/server.ext"
openssl x509 -req -in "$root/mailpit.csr" -CA "$root/ca/ca.crt" -CAkey "$root/ca.key" -CAcreateserial -out "$root/mailpit.crt" -days 1 -extfile "$root/server.ext" >/dev/null 2>&1
printf 'test:%s\n' "$(cat "$root/smtp-password")" > "$root/smtp-auth"
printf 'test:%s\n' "$(openssl rand -hex 24)" > "$root/ui-auth"
chown root:10001 "$root"/{mailpit.key,mailpit.crt,smtp-auth,ui-auth}
chmod 440 "$root"/{mailpit.key,mailpit.crt,smtp-auth,ui-auth}
export SMTP_CA_DIR=$root/ca MAILPIT_TLS_CERT_FILE=$root/mailpit.crt MAILPIT_TLS_KEY_FILE=$root/mailpit.key
export MAILPIT_SMTP_AUTH_FILE=$root/smtp-auth MAILPIT_UI_AUTH_FILE=$root/ui-auth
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
docker compose -f docker-compose.staging.yml up -d --wait --wait-timeout 180 meusveiculos-staging-api
docker compose -f docker-compose.staging.yml up -d mailpit-panel
sleep 2
if [ "$(docker inspect "$(docker compose -f docker-compose.staging.yml ps -aq mailpit)" --format '{{.State.Running}}')" != true ]; then
  docker compose -f docker-compose.staging.yml logs --no-color mailpit
  exit 1
fi
mailpit_id=$(docker compose -f docker-compose.staging.yml ps -q mailpit-panel)
smtp_id=$(docker compose -f docker-compose.staging.yml ps -q mailpit)
test "$(docker inspect "$smtp_id" --format '{{len .HostConfig.PortBindings}}')" = 0
test "$(docker network inspect "${project}_smtp" --format '{{.Internal}}')" = true
echo 'SMTP network is internal and SMTP has no published host port'
docker inspect "$mailpit_id" --format '{{json .HostConfig.PortBindings}}'
if ! docker inspect "$mailpit_id" --format '{{json .HostConfig.PortBindings}}' | grep -q '127.0.0.1.*18025'; then
  docker compose -f docker-compose.staging.yml logs --no-color mailpit
  exit 1
fi
test "$(curl --noproxy '*' -s -o /dev/null -w '%{http_code}' http://127.0.0.1:18025/)" = 401
test "$(curl --noproxy '*' -s -u "$(cat "$root/ui-auth")" -o /dev/null -w '%{http_code}' http://127.0.0.1:18025/)" = 200
echo 'Loopback UI requires authentication'
docker run --rm -i --network "${project}_smtp" -v "$root/ca/ca.crt:/ca.crt:ro" -v "$root/smtp-password:/password:ro" python:3.13-alpine python - <<'PY'
import smtplib, socket, ssl
from pathlib import Path

password = Path('/password').read_text().strip()
trusted = ssl.create_default_context(cafile='/ca.crt')
with smtplib.SMTP('mailpit', 1025, timeout=10) as smtp:
    smtp.ehlo()
    code, _ = smtp.mail('test@example.invalid')
    assert code != 250, 'SMTP accepted mail without STARTTLS'
with smtplib.SMTP('mailpit', 1025, timeout=10) as smtp:
    smtp.starttls(context=trusted)
    code, _ = smtp.mail('test@example.invalid')
    assert code != 250, 'SMTP accepted mail without authentication'
    try:
        smtp.login('test', 'invalid-password')
        raise AssertionError('SMTP accepted invalid credentials')
    except smtplib.SMTPAuthenticationError:
        pass
for host, context in [('mailpit', ssl.create_default_context()), (socket.gethostbyname('mailpit'), trusted)]:
    try:
        with smtplib.SMTP(host, 1025, timeout=10) as smtp:
            smtp.starttls(context=context)
        raise AssertionError('Invalid certificate accepted')
    except ssl.SSLCertVerificationError:
        pass
with smtplib.SMTP('mailpit', 1025, timeout=10) as smtp:
    smtp.starttls(context=trusted)
    smtp.login('test', password)
    smtp.sendmail('test@example.invalid', ['recipient@example.invalid'], 'Subject: test\r\n\r\ntest')
print('STARTTLS, authentication, trust and hostname verified')
PY
mkdir "$root/probe-src" "$root/probe"
cp staging/production-probe/* "$root/probe-src/"
sed -i 's/"test-smtp"/"mailpit"/; s/"2525"/"1025"/; s/\["Smtp:User"\] = "temporary", \["Smtp:Password"\] = "temporary"/["Smtp:User"] = "test", ["Smtp:Password"] = File.ReadAllText("\/run\/secrets\/smtp_password").Trim()/' "$root/probe-src/Program.cs"
sed -i 's/\["Smtp:Host"\] = "mailpit"/["Smtp:Host"] = Environment.GetEnvironmentVariable("TEST_SMTP_HOST") ?? "mailpit"/' "$root/probe-src/Program.cs"
docker run --rm -v "$root/probe-src:/src:ro" -v "$root/probe:/out" mcr.microsoft.com/dotnet/sdk:10.0 sh -c 'cp -r /src /tmp/probe && dotnet publish /tmp/probe/Probe.csproj -o /out >/dev/null'
docker compose -f docker-compose.staging.yml run --no-deps --rm -v "$root/probe:/probe:ro" --entrypoint dotnet meusveiculos-staging-api /probe/Probe.dll smtp
smtp_ip=$(docker inspect "$smtp_id" --format '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}')
for failure in untrusted hostname; do
  if [ "$failure" = untrusted ]; then
    overrides=(-e SSL_CERT_FILE=/dev/null -e SSL_CERT_DIR=/tmp/no-certs)
  else
    overrides=(-e "TEST_SMTP_HOST=$smtp_ip")
  fi
  if docker compose -f docker-compose.staging.yml run --no-deps --rm "${overrides[@]}" -v "$root/probe:/probe:ro" --entrypoint dotnet meusveiculos-staging-api /probe/Probe.dll smtp >"$root/tls-failure.log" 2>&1; then
    echo "API adapter accepted invalid TLS: $failure"; exit 1
  fi
  grep -Eqi 'AuthenticationException|certificate|RemoteCertificate' "$root/tls-failure.log" || { echo "Unexpected failure for $failure"; exit 1; }
done
echo 'API SMTP adapter rejected untrusted CA and hostname mismatch'
api_id=$(docker compose -f docker-compose.staging.yml ps -q meusveiculos-staging-api)
if docker run --rm --network "container:$api_id" -v "$PWD:/src:ro" \
  -v "$root/ca/ca.crt:/ca.crt:ro" -v "$root/smtp-password:/run/secrets/smtp_password:ro" \
  -v "$root/ui-auth:/run/secrets/ui_auth:ro" -e TEST_SECURE_SMTP=1 -e TEST_PG_HOST=postgres \
  -e TEST_PG_USER=mv_admin -e PG_PORT=5432 -e POSTGRES_PASSWORD="$admin" -e TEST_MAILPIT_URL=http://mailpit:8025 \
  mcr.microsoft.com/dotnet/sdk:10.0 sh -c 'mkdir /work && tar -C /src --exclude=bin --exclude=obj -cf - . | tar -C /work -xf - && dotnet restore /work/testes/MeusVeiculos.Testes.csproj >/dev/null && SSL_CERT_FILE=/ca.crt dotnet test /work/testes/MeusVeiculos.Testes.csproj --no-restore --filter FullyQualifiedName~Bootstrap_convites_confirmacao_e_recuperacao --logger "console;verbosity=minimal"' >"$root/accounts-test.log" 2>&1; then
  echo 'Outbox identity integration test passed (invite, confirmation, recovery)'
else
  echo 'Outbox identity integration test failed; sanitized diagnostics:'
  grep -E '(^\[xUnit|Failed!|Error Message:|error [A-Z]+[0-9]+:|error :)' "$root/accounts-test.log" | head -20 || true
  python3 - "$root/accounts-test.log" <<'PY'
import re, sys
text = open(sys.argv[1], encoding='utf-8').read()
print('Exception types:', ', '.join(sorted(set(re.findall(r'\b(?:System|Npgsql|Microsoft)\.[A-Za-z0-9_.]+Exception\b', text)))))
print('Test locations:', ', '.join(sorted(set(re.findall(r'(?:ApiFactory|AccountsTests|Flow)\.cs:line \d+', text)))))
for phrase in ('ConnectionStrings', 'Unable to resolve service', 'Configure PostgreSQL', 'configuration', 'certificate', 'Smtp', 'Issuer', 'environment'):
    if phrase.lower() in text.lower(): print('Diagnostic keyword:', phrase)
PY
  exit 1
fi
docker compose -f docker-compose.staging.yml exec -T meusveiculos-staging-api sh -c 'id; stat -c "%a %u:%g %n" /run/secrets/runtime_connection /certs/sign.pfx; test -r /run/secrets/runtime_connection && test ! -w /run/secrets/runtime_connection'
printf '%s\n' 'SELECT count(*) FROM public."AspNetUsers";' | docker compose -f docker-compose.staging.yml exec -T -e PGPASSWORD="$runtime" postgres psql -h postgres -U mv_runtime -d meusveiculos_staging -v ON_ERROR_STOP=1
echo 'Staging provision, migrations, grants and runtime query verified'

# Back up and restore to separate disposable database, volume and project.
export GNUPGHOME="$root/gnupg"
mkdir -m 700 "$GNUPGHOME"
gpg --batch --pinentry-mode loopback --passphrase '' --quick-generate-key 'Staging Validation <staging@example.invalid>' default default 1d >/dev/null 2>&1
fingerprint=$(gpg --batch --with-colons --list-keys | awk -F: '$1 == "fpr" {print $10; exit}')
test ${#fingerprint} = 40
python3 - <<'PY'
import os, pty, select, subprocess, time
master, slave = pty.openpty()
process = subprocess.Popen(['bash', 'staging/bootstrap-admin.sh'], stdin=slave, stdout=slave, stderr=slave)
os.close(slave)
output = b''
sent_email = sent_password = False
password = b'Synthetic-bootstrap-password-12345'
deadline = time.monotonic() + 30
while process.poll() is None and time.monotonic() < deadline:
    if select.select([master], [], [], 0.2)[0]:
        try:
            output += os.read(master, 4096)
        except OSError:
            break
    if not sent_email and b'administrador:' in output:
        os.write(master, b'backup-test@example.invalid\n'); sent_email = True
    if sent_email and not sent_password and b'Senha do administrador:' in output:
        os.write(master, password + b'\n'); sent_password = True
if process.poll() is None:
    process.kill(); process.wait()
os.close(master)
if process.returncode != 0 or not sent_password or password in output:
    raise SystemExit('Bootstrap interativo falhou ou expôs a senha')
print('Bootstrap interativo concluído sem eco da senha')
PY
if bash staging/backup-staging.sh "$root/backup-must-fail" "$fingerprint" "$fingerprint" >/dev/null 2>&1; then
  echo 'Backup aceitou API ativa'; exit 1
fi
test ! -e "$root/backup-must-fail"
docker compose -f docker-compose.staging.yml stop meusveiculos-staging-api >/dev/null
bash staging/backup-staging.sh "$root/backup" "$fingerprint" "$fingerprint"
export COMPOSE_PROJECT_NAME=$restore_project
docker compose -f docker-compose.staging.yml up -d provision >/dev/null
for _ in $(seq 1 60); do
  provision_id=$(docker compose -f docker-compose.staging.yml ps -aq provision)
  state=$(docker inspect --format '{{.State.Status}}' "$provision_id")
  [[ $state == exited ]] && break
  sleep 1
done
test "$(docker inspect --format '{{.State.ExitCode}}' "$provision_id")" = 0
docker volume create --label "com.docker.compose.project=$restore_project" --label com.docker.compose.volume=keys "${restore_project}_keys" >/dev/null
docker compose -f docker-compose.staging.yml exec -T postgres psql -U mv_admin -d meusveiculos_staging -v ON_ERROR_STOP=1 -c 'CREATE TABLE public.restore_guard_test (id integer)' >/dev/null
if bash staging/restore-staging.sh "$root/backup" "$root/nonempty-db" "$fingerprint" >/dev/null 2>&1; then
  echo 'Restauração aceitou banco não vazio'; exit 1
fi
test ! -e "$root/nonempty-db"
docker compose -f docker-compose.staging.yml exec -T postgres psql -U mv_admin -d meusveiculos_staging -v ON_ERROR_STOP=1 -c 'DROP TABLE public.restore_guard_test' >/dev/null
docker compose -f docker-compose.staging.yml exec -T postgres psql -U mv_admin -d meusveiculos_staging -v ON_ERROR_STOP=1 -c 'CREATE SCHEMA restore_guard_test' >/dev/null
if bash staging/restore-staging.sh "$root/backup" "$root/nonempty-schema" "$fingerprint" >/dev/null 2>&1; then
  echo 'Restauração aceitou schema não vazio'; exit 1
fi
test ! -e "$root/nonempty-schema"
docker compose -f docker-compose.staging.yml exec -T postgres psql -U mv_admin -d meusveiculos_staging -v ON_ERROR_STOP=1 -c 'DROP SCHEMA restore_guard_test' >/dev/null
docker compose -f docker-compose.staging.yml exec -T postgres psql -U mv_admin -d meusveiculos_staging -v ON_ERROR_STOP=1 -c 'CREATE FUNCTION public.restore_guard_test() RETURNS integer LANGUAGE sql AS '\''SELECT 1'\''' >/dev/null
if bash staging/restore-staging.sh "$root/backup" "$root/nonempty-function" "$fingerprint" >/dev/null 2>&1; then
  echo 'Restauração aceitou função existente'; exit 1
fi
test ! -e "$root/nonempty-function"
docker compose -f docker-compose.staging.yml exec -T postgres psql -U mv_admin -d meusveiculos_staging -v ON_ERROR_STOP=1 -c 'DROP FUNCTION public.restore_guard_test()' >/dev/null
if bash staging/restore-staging.sh "$root/backup" "$root/invalid-restore" 0000000000000000000000000000000000000000 >/dev/null 2>&1; then
  echo 'Restauração aceitou assinante incorreto'; exit 1
fi
test ! -e "$root/invalid-restore"
cp -a "$root/backup" "$root/tampered-backup"
printf x >> "$root/tampered-backup/postgres.dump.gpg"
if bash staging/restore-staging.sh "$root/tampered-backup" "$root/tampered-restore" "$fingerprint" >/dev/null 2>&1; then
  echo 'Restauração aceitou backup alterado'; exit 1
fi
test ! -e "$root/tampered-restore"
bash staging/restore-staging.sh "$root/backup" "$root/restored" "$fingerprint"
if bash staging/restore-staging.sh "$root/backup" "$root/nonempty-volume" "$fingerprint" >/dev/null 2>&1; then
  echo 'Restauração aceitou volume de chaves não vazio'; exit 1
fi
test ! -e "$root/nonempty-volume"
cmp "$root/certs/sign.pfx" "$root/restored/certs/sign.pfx"
cmp "$root/certs/encrypt.pfx" "$root/restored/certs/encrypt.pfx"
cmp "$root/signing-password" "$root/restored/run/secrets/signing_password"
cmp "$root/encryption-password" "$root/restored/run/secrets/encryption_password"
cmp "$root/ca/ca.crt" "$root/restored/mailpit/ca.crt"
cmp "$root/mailpit.crt" "$root/restored/mailpit/tls.crt"
cmp "$root/mailpit.key" "$root/restored/mailpit/tls.key"
cmp "$root/smtp-auth" "$root/restored/mailpit/smtp-auth"
cmp "$root/ui-auth" "$root/restored/mailpit/ui-auth"
cmp "$root/smtp-password" "$root/restored/mailpit/smtp-password"
source_keys=$(docker run --rm --network none -v "${project}_keys:/keys:ro" --entrypoint sh postgres:17-alpine -c 'cd /keys && sha256sum key-*.xml')
restored_keys=$(docker run --rm --network none -v "${restore_project}_keys:/keys:ro" --entrypoint sh postgres:17-alpine -c 'cd /keys && sha256sum key-*.xml')
test "$source_keys" = "$restored_keys"
test "$(docker compose -f docker-compose.staging.yml exec -T postgres sh -ec 'export PGPASSWORD="$(cat /run/secrets/admin_password)"; psql -U mv_admin -d meusveiculos_staging -At -c '\''SELECT count(*) FROM "AspNetUsers";'\''')" = 1
docker tag "${project}-api:local" "${restore_project}-api:local"
export CERT_DIR="$root/restored/certs" SIGNING_PASSWORD_FILE="$root/restored/run/secrets/signing_password" ENCRYPTION_PASSWORD_FILE="$root/restored/run/secrets/encryption_password"
chown root:1654 "$CERT_DIR" "$CERT_DIR"/*.pfx "$SIGNING_PASSWORD_FILE" "$ENCRYPTION_PASSWORD_FILE"
chmod 750 "$CERT_DIR"; chmod 440 "$CERT_DIR"/*.pfx "$SIGNING_PASSWORD_FILE" "$ENCRYPTION_PASSWORD_FILE"
docker compose -f docker-compose.staging.yml up -d --wait --wait-timeout 180 meusveiculos-staging-api >/dev/null
export MAILPIT_TLS_CERT_FILE="$root/restored/mailpit/tls.crt" MAILPIT_TLS_KEY_FILE="$root/restored/mailpit/tls.key"
export MAILPIT_SMTP_AUTH_FILE="$root/restored/mailpit/smtp-auth" MAILPIT_UI_AUTH_FILE="$root/restored/mailpit/ui-auth"
export SMTP_PASSWORD_FILE="$root/restored/mailpit/smtp-password"
chown root:10001 "$MAILPIT_TLS_CERT_FILE" "$MAILPIT_TLS_KEY_FILE" "$MAILPIT_SMTP_AUTH_FILE" "$MAILPIT_UI_AUTH_FILE"
chmod 440 "$MAILPIT_TLS_CERT_FILE" "$MAILPIT_TLS_KEY_FILE" "$MAILPIT_SMTP_AUTH_FILE" "$MAILPIT_UI_AUTH_FILE"
chown root:1654 "$SMTP_PASSWORD_FILE"; chmod 440 "$SMTP_PASSWORD_FILE"
mkdir "$root/restored-ca"; cp "$root/restored/mailpit/ca.crt" "$root/restored-ca/ca.crt"
export SMTP_CA_DIR="$root/restored-ca"
docker compose -f docker-compose.staging.yml up -d --wait --wait-timeout 60 mailpit >/dev/null
docker compose -f docker-compose.staging.yml run --no-deps --rm -v "$root/probe:/probe:ro" --entrypoint dotnet meusveiculos-staging-api /probe/Probe.dll smtp
docker run --rm -i --network "${restore_project}_smtp" -v "$MAILPIT_UI_AUTH_FILE:/ui:ro" python:3.13-alpine python - <<'PY'
import base64, json, urllib.request
credentials = open('/ui', encoding='utf-8').read().strip().encode()
request = urllib.request.Request('http://mailpit:8025/api/v1/messages', headers={
    'Authorization': 'Basic ' + base64.b64encode(credentials).decode()})
with urllib.request.urlopen(request, timeout=10) as response:
    assert json.load(response)['total'] >= 1
print('Restored Mailpit captured SMTP message')
PY
echo 'Encrypted backup restored to isolated PostgreSQL, key volume, certificates and Mailpit; restored API is healthy'
