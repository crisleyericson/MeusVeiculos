$ErrorActionPreference = 'Continue'
$id = [guid]::NewGuid().ToString('N').Substring(0, 12)
$project = "mv-stage-$id"
$root = Join-Path ([IO.Path]::GetTempPath()) $project
$network = "$project-edge"
$subnet = "10.222.$(Get-Random -Minimum 1 -Maximum 254).0/24"
$proxyIp = $subnet.Replace('0/24', '2')
$dynamicRange = $subnet.Replace('0/24', '128/25')
$openssl = 'C:\Program Files\Git\usr\bin\openssl.exe'
$networkCreated = $false
$imageBuilt = $false
if (Test-Path -LiteralPath $root) { throw 'Temporary directory already exists' }
New-Item -ItemType Directory -Force $root, "$root/certs", "$root/tls", "$root/ca" | Out-Null
function Write-Secret($name, $value) { [IO.File]::WriteAllText("$root/$name", $value) }
function Invoke-Checked([string[]] $arguments) { & docker @arguments; if ($LASTEXITCODE -ne 0) { throw "docker failed: $($arguments[0..1] -join ' ')" } }
try {
  $admin = [guid]::NewGuid().ToString('N')
  $migration = [guid]::NewGuid().ToString('N')
  $runtime = [guid]::NewGuid().ToString('N')
  $certpass = [guid]::NewGuid().ToString('N')
  Write-Secret 'admin' $admin
  Write-Secret 'migration' $migration
  Write-Secret 'runtime' $runtime
  Write-Secret 'migration-connection' "Host=postgres;Database=meusveiculos_staging;Username=mv_migrations;Password=$migration"
  Write-Secret 'runtime-connection' "Host=postgres;Database=meusveiculos_staging;Username=mv_runtime;Password=$runtime"
  Write-Secret 'signing-password' $certpass
  Write-Secret 'encryption-password' $certpass
  Write-Secret 'smtp-password' ([guid]::NewGuid().ToString('N'))
  foreach ($name in @('sign','encrypt')) {
    & $openssl req -x509 -newkey rsa:2048 -nodes -keyout "$root/$name.key" -out "$root/$name.crt" -days 1 -subj "/CN=$name" 2>$null
    if ($LASTEXITCODE -ne 0) { throw 'Certificate generation failed' }
    & $openssl pkcs12 -export -out "$root/certs/$name.pfx" -inkey "$root/$name.key" -in "$root/$name.crt" -passout "pass:$certpass" 2>$null
    if ($LASTEXITCODE -ne 0) { throw 'PKCS12 generation failed' }
  }
  & $openssl req -x509 -newkey rsa:2048 -nodes -keyout "$root/tls/tls.key" -out "$root/tls/tls.crt" -days 1 -subj '/CN=staging.local' 2>$null
  if ($LASTEXITCODE -ne 0) { throw 'TLS certificate generation failed' }
  # CA e certificado do Mailpit (SAN=mailpit), exigidos pela composição desde a introducao do Mailpit privado.
  # A chave privada da CA fica fora de $root/ca: esse diretorio vira contexto de build e deve conter somente ca.crt.
  & $openssl req -x509 -newkey rsa:2048 -nodes -keyout "$root/ca.key" -out "$root/ca/ca.crt" -days 1 -subj '/CN=Staging Test CA' 2>$null
  if ($LASTEXITCODE -ne 0) { throw 'CA generation failed' }
  & $openssl req -newkey rsa:2048 -nodes -keyout "$root/mailpit.key" -out "$root/mailpit.csr" -subj '/CN=mailpit' 2>$null
  if ($LASTEXITCODE -ne 0) { throw 'Mailpit key generation failed' }
  Set-Content -LiteralPath "$root/server.ext" -Value @('subjectAltName=DNS:mailpit', 'extendedKeyUsage=serverAuth') -NoNewline:$false
  & $openssl x509 -req -in "$root/mailpit.csr" -CA "$root/ca/ca.crt" -CAkey "$root/ca.key" -CAcreateserial -out "$root/mailpit.crt" -days 1 -extfile "$root/server.ext" 2>$null
  if ($LASTEXITCODE -ne 0) { throw 'Mailpit certificate signing failed' }
  $mailpitPassword = [guid]::NewGuid().ToString('N')
  Write-Secret 'smtp-password' $mailpitPassword
  Write-Secret 'mailpit-smtp-auth' "test:$mailpitPassword"
  $uiPassword = [guid]::NewGuid().ToString('N')
  Write-Secret 'mailpit-ui-auth' "test:$uiPassword"
  $env:COMPOSE_PROJECT_NAME=$project; $env:PROXY_NETWORK=$network; $env:TRUSTED_PROXY_IP=$proxyIp
  $env:ISSUER='https://staging.local/'; $env:ALLOWED_HOST='staging.local'
  $env:SMTP_FROM='test@staging.local'; $env:SMTP_USER='test'
  $env:CERT_DIR="$root/certs"; $env:TEST_TLS_DIR="$root/tls"
  $env:ADMIN_PASSWORD_FILE="$root/admin"; $env:MIGRATION_PASSWORD_FILE="$root/migration"; $env:RUNTIME_PASSWORD_FILE="$root/runtime"
  $env:MIGRATION_CONNECTION_FILE="$root/migration-connection"; $env:RUNTIME_CONNECTION_FILE="$root/runtime-connection"
  $env:SIGNING_PASSWORD_FILE="$root/signing-password"; $env:ENCRYPTION_PASSWORD_FILE="$root/encryption-password"; $env:SMTP_PASSWORD_FILE="$root/smtp-password"
  $env:SMTP_CA_DIR="$root/ca"
  $env:MAILPIT_TLS_CERT_FILE="$root/mailpit.crt"; $env:MAILPIT_TLS_KEY_FILE="$root/mailpit.key"
  $env:MAILPIT_SMTP_AUTH_FILE="$root/mailpit-smtp-auth"; $env:MAILPIT_UI_AUTH_FILE="$root/mailpit-ui-auth"
  $compose = @('compose','-f','docker-compose.staging.yml','-f','staging/test.override.yml')
  Invoke-Checked ($compose + @('config','--quiet'))
  Invoke-Checked @('network','create','--subnet',$subnet,'--ip-range',$dynamicRange,$network)
  $networkCreated = $true
  Invoke-Checked ($compose + @('build'))
  $imageBuilt = $true
  Invoke-Checked ($compose + @('up','-d','--wait','--wait-timeout','180'))
  Invoke-Checked ($compose + @('ps','-a'))
  foreach ($pair in @(@('meusveiculos-staging-api','meusveiculos-staging-api'), @('meusveiculos-staging-app-links','meusveiculos-staging-app-links'))) {
    $containerId = (& docker @compose ps -q $pair[0]).Trim()
    $inspection = & docker inspect $containerId | ConvertFrom-Json
    $aliases = $inspection[0].NetworkSettings.Networks.$network.Aliases
    if ($LASTEXITCODE -ne 0 -or $aliases -notcontains $pair[1]) { throw "Alias ausente: $($pair[1])" }
    if ($aliases -contains 'api' -or $aliases -contains 'app-links') { throw 'Alias genérico presente na rede compartilhada' }
  }
  Invoke-Checked ($compose + @('exec','-T','test-proxy','getent','hosts','meusveiculos-staging-app-links'))
  Write-Output 'Exclusive Staging aliases present on proxy network'
  # Exercita a API no container, PostgreSQL, Outbox e SMTP TLS real, sem imprimir token ou senha.
  $bootstrapScript = @'
set -eu
umask 077
IFS= read -r password
file=$(mktemp /tmp/bootstrap.XXXXXXXX)
trap 'rm -f "$file"' EXIT HUP INT TERM
printf '%s' "$password" > "$file"
unset password
export Admin__Email=review@staging.local ADMIN_BOOTSTRAP_PASSWORD_FILE="$file"
dotnet MeusVeiculos.Api.dll bootstrap
'@
  $testPassword = 'Test-' + [guid]::NewGuid().ToString('N')
  $testPassword | & docker @compose exec -T meusveiculos-staging-api sh -c $bootstrapScript
  if ($LASTEXITCODE -ne 0) { throw 'Bootstrap failed' }
  $endpoint = (& docker @compose port test-proxy 8443).Trim()
  $port = ($endpoint -split ':')[-1]
  [IO.File]::WriteAllText("$root/recovery.json", '{"email":"review@staging.local"}')
  $recoveryStatus = & curl.exe -sk -o NUL -w '%{http_code}' -H 'Host: staging.local' -H 'Content-Type: application/json' --data-binary "@$root/recovery.json" "https://127.0.0.1:$port/v1/conta/recuperar"
  if ($recoveryStatus -ne '202') { throw "Recovery returned $recoveryStatus" }
  $headers = @{Authorization = 'Basic ' + [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes("test:$uiPassword"))}
  $captured = $null
  for ($attempt = 0; $attempt -lt 30; $attempt++) {
    Start-Sleep -Seconds 2
    try {
      $messages = Invoke-RestMethod -Uri 'http://127.0.0.1:18025/api/v1/messages' -Headers $headers
      if ($messages.total -gt 0) { $captured = $messages.messages[0]; break }
    } catch { }
  }
  if (-not $captured) { throw 'No recovery message in Mailpit' }
  $message = Invoke-RestMethod -Uri "http://127.0.0.1:18025/api/v1/message/$($captured.ID)" -Headers $headers
  $env:PGPASSWORD = $runtime
  $sent = 0
  for ($attempt = 0; $attempt -lt 15; $attempt++) {
    $sent = 'SELECT count(*) FROM "Outbox" WHERE "Estado" = ''Enviada'';' | & docker @compose exec -T -e PGPASSWORD postgres psql -At -v ON_ERROR_STOP=1 -h postgres -U mv_runtime -d meusveiculos_staging
    if ($LASTEXITCODE -ne 0) { throw 'Outbox query failed' }
    if ([int]$sent -ge 2) { break }
    Start-Sleep -Seconds 1
  }
  Remove-Item Env:PGPASSWORD -ErrorAction SilentlyContinue
  if ([int]$sent -lt 2) { throw 'Outbox did not finish both recovery messages' }
  $reset = @{email='review@staging.local'; token=$message.Text.Trim(); senha=('New-' + [guid]::NewGuid().ToString('N'))} | ConvertTo-Json -Compress
  [IO.File]::WriteAllText("$root/reset.json", $reset)
  $resetStatus = & curl.exe -sk -o NUL -w '%{http_code}' -H 'Host: staging.local' -H 'Content-Type: application/json' --data-binary "@$root/reset.json" "https://127.0.0.1:$port/v1/conta/redefinir"
  if ($resetStatus -ne '204') { throw "Reset returned $resetStatus" }
  Write-Output "Real Staging recovery HTTP=$recoveryStatus Outbox sent=$sent Mailpit=captured reset HTTP=$resetStatus"
  Invoke-Checked ($compose + @('logs','--no-color','meusveiculos-staging-api','migrations','provision','grants'))
  Invoke-Checked ($compose + @('exec','-T','meusveiculos-staging-api','printenv','ASPNETCORE_ENVIRONMENT'))
  Invoke-Checked ($compose + @('exec','-T','meusveiculos-staging-api','sh','-c','test -r /run/secrets/runtime_connection && test -r /certs/sign.pfx && stat -c %a:%u:%g:%n /run/secrets/runtime_connection /certs/sign.pfx'))
  $missing = & docker @compose run --no-deps --rm -e SIGNING_PASSWORD_FILE=/missing-secret meusveiculos-staging-api 2>&1
  if ($LASTEXITCODE -eq 0 -or ($missing -join ' ') -notmatch 'missing-secret') { throw 'Missing secret was not rejected' }
  Write-Output 'Missing signing secret rejected'
  $missingCert = & docker @compose run --no-deps --rm -e Keys__Signing=/certs/missing.pfx meusveiculos-staging-api 2>&1
  if ($LASTEXITCODE -eq 0 -or ($missingCert -join ' ') -notmatch 'missing.pfx') { throw 'Missing certificate was not rejected' }
  $sameCert = & docker @compose run --no-deps --rm -e Keys__Signing=/certs/encrypt.pfx meusveiculos-staging-api 2>&1
  if ($LASTEXITCODE -eq 0 -or ($sameCert -join ' ') -notmatch 'distintos') { throw 'Identical certificates were not rejected' }
  $insecureIssuer = & docker @compose run --no-deps --rm -e Issuer=http://staging.local/ meusveiculos-staging-api 2>&1
  if ($LASTEXITCODE -eq 0 -or ($insecureIssuer -join ' ') -notmatch 'Issuer HTTPS') { throw 'Insecure issuer was not rejected' }
  Write-Output 'Missing certificate, duplicate certificates and HTTP issuer rejected'
  $staticResponse = & docker @compose exec -T meusveiculos-staging-app-links wget -S -O /dev/null http://127.0.0.1:8080/.well-known/assetlinks.json 2>&1
  if ($LASTEXITCODE -ne 0 -or ($staticResponse -join ' ') -notmatch 'Content-Type: application/json') { throw 'App Links response invalid' }
  Write-Output 'App Links: HTTP 200 application/json'
  $endpoint = (& docker @compose port test-proxy 8443).Trim()
  $port = ($endpoint -split ':')[-1]
  foreach ($path in @('/health','/.well-known/openid-configuration')) {
    $httpResult = & curl.exe -sk -H 'Host: staging.local' -w "`nHTTP=%{http_code}`n" "https://127.0.0.1:$port$path"
    if ($LASTEXITCODE -ne 0) { throw "HTTP check failed: $path" }
    $httpResult | Write-Output
    if ($httpResult[-1] -ne 'HTTP=200') { throw "Unexpected HTTP response: $path" }
  }
  $openApiStatus = & curl.exe -sk -o NUL -w '%{http_code}' -H 'Host: staging.local' "https://127.0.0.1:$port/openapi/v1.json"
  if ($openApiStatus -notin @('401', '403', '404')) { throw "OpenAPI unexpectedly returned $openApiStatus" }
  $badHostStatus = & curl.exe -sk -o NUL -w '%{http_code}' -H 'Host: untrusted.invalid' "https://127.0.0.1:$port/health"
  if ($badHostStatus -ne '400') { throw "Unexpected host response $badHostStatus" }
  Write-Output "OpenAPI=$openApiStatus invalid-host=$badHostStatus"
  $untrusted = & docker @compose exec -T postgres wget -S -O /dev/null --header='Host: staging.local' --header='X-Forwarded-Proto: https' http://meusveiculos-staging-api:8080/ 2>&1
  if (($untrusted -join ' ') -notmatch 'HTTP/1.1 400') { throw 'Untrusted forwarded header rejection was not observed' }
  Write-Output 'Untrusted forwarded proto: HTTP 400'
  'SELECT count(*) AS migrations FROM "__EFMigrationsHistory";' | & docker @compose exec -T postgres psql -v ON_ERROR_STOP=1 -U mv_admin -d meusveiculos_staging
  if ($LASTEXITCODE -ne 0) { throw 'Migration verification failed' }
  Invoke-Checked ($compose + @('exec','-T','meusveiculos-staging-api','sh','-c','id && grep -q encryptedSecret /app/keys/*.xml'))
  $before = & docker @compose exec -T meusveiculos-staging-api sh -c 'sha256sum /app/keys/*.xml'
  if ($LASTEXITCODE -ne 0) { throw 'Key ring unavailable' }
  Write-Output "Before restart: $before"
  Invoke-Checked ($compose + @('restart','meusveiculos-staging-api'))
  Start-Sleep -Seconds 5
  $after = & docker @compose exec -T meusveiculos-staging-api sh -c 'sha256sum /app/keys/*.xml'
  if ($LASTEXITCODE -ne 0 -or $before -ne $after) { throw 'Key ring changed after restart' }
  Write-Output "After restart: $after"
  Invoke-Checked ($compose + @('exec','-T','meusveiculos-staging-api','dotnet','MeusVeiculos.Api.dll','healthcheck'))
  $env:PGPASSWORD=$runtime
  'SELECT current_user; SELECT count(*) FROM public."AspNetUsers";' | & docker @compose exec -T -e PGPASSWORD postgres psql -v ON_ERROR_STOP=1 -h postgres -U mv_runtime -d meusveiculos_staging
  if ($LASTEXITCODE -ne 0) { throw 'Runtime query failed' }
  @'
BEGIN;
INSERT INTO public."AspNetRoles" ("Id", "Name", "NormalizedName", "ConcurrencyStamp") VALUES ('00000000-0000-0000-0000-000000000001', 'validation', 'VALIDATION', 'temporary');
UPDATE public."AspNetRoles" SET "Name" = 'validated' WHERE "Id" = '00000000-0000-0000-0000-000000000001';
DELETE FROM public."AspNetRoles" WHERE "Id" = '00000000-0000-0000-0000-000000000001';
ROLLBACK;
SELECT bool_and(has_table_privilege(current_user, c.oid, 'SELECT,INSERT,UPDATE,DELETE')) AS all_runtime_table_grants FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='public' AND c.relkind='r' AND c.relname NOT IN ('__EFMigrationsHistory','RefreshTokensLegado');
SELECT rolsuper, rolcreatedb, rolcreaterole, rolreplication, rolbypassrls FROM pg_roles WHERE rolname=current_user;
DO $$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='public' AND c.relkind='r' AND c.relname NOT IN ('__EFMigrationsHistory','RefreshTokensLegado') AND NOT has_table_privilege(current_user, c.oid, 'SELECT,INSERT,UPDATE,DELETE')) THEN RAISE EXCEPTION 'Missing runtime table grants'; END IF;
  IF EXISTS (SELECT 1 FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='public' AND c.relkind='S' AND NOT has_sequence_privilege(current_user, c.oid, 'USAGE')) THEN RAISE EXCEPTION 'Missing runtime sequence grants'; END IF;
  IF has_table_privilege(current_user, 'public."__EFMigrationsHistory"', 'SELECT') OR has_table_privilege(current_user, 'public."RefreshTokensLegado"', 'SELECT') THEN RAISE EXCEPTION 'Sensitive legacy or migration history exposed'; END IF;
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname=current_user AND (rolsuper OR rolcreatedb OR rolcreaterole OR rolreplication OR rolbypassrls)) THEN RAISE EXCEPTION 'Runtime role has administrative privileges'; END IF;
  IF EXISTS (SELECT 1 FROM pg_class c JOIN pg_roles r ON r.oid=c.relowner WHERE r.rolname=current_user) THEN RAISE EXCEPTION 'Runtime owns database objects'; END IF;
END $$;
'@ | & docker @compose exec -T -e PGPASSWORD postgres psql -v ON_ERROR_STOP=1 -h postgres -U mv_runtime -d meusveiculos_staging
  if ($LASTEXITCODE -ne 0) { throw 'Runtime DML failed' }
  'CREATE TABLE public.runtime_ddl_must_fail (id integer);' | & docker @compose exec -T -e PGPASSWORD postgres psql -v ON_ERROR_STOP=1 -h postgres -U mv_runtime -d meusveiculos_staging
  if ($LASTEXITCODE -eq 0) { throw 'Runtime unexpectedly has DDL privileges' }
  Write-Output 'Runtime DDL denied as expected'
  Remove-Item Env:PGPASSWORD -ErrorAction SilentlyContinue
} finally {
  if ($env:COMPOSE_PROJECT_NAME -eq $project) { & docker @compose down --volumes --remove-orphans 2>$null | Out-Null }
  if ($networkCreated) { & docker network rm $network 2>$null | Out-Null }
  if ($imageBuilt) { & docker image rm "${project}-api:local" 2>$null | Out-Null }
  Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue
}
