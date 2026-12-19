$ErrorActionPreference = 'Stop'
$env:CERT_DIR = Join-Path $env:TEMP 'mv-local-dev01'
$env:PG_PORT = 55439
$env:MAIL_PORT = 18025
$env:SMTP_PORT = 11025
$env:API_PORT = 17443
$env:COMPOSE_PROJECT_NAME = 'mv-dev01'
$openssl = 'C:/Program Files/Git/usr/bin/openssl.exe'
if (!(Test-Path $env:CERT_DIR)) {
    New-Item -ItemType Directory -Path $env:CERT_DIR | Out-Null
    foreach ($key in 'POSTGRES_PASSWORD','PFX_PASSWORD') {
        $secret = & $openssl rand -hex 32
        ConvertTo-SecureString $secret -AsPlainText -Force | ConvertFrom-SecureString | Set-Content (Join-Path $env:CERT_DIR $key)
    }
}
foreach ($key in 'POSTGRES_PASSWORD','PFX_PASSWORD') {
    $value = Get-Content (Join-Path $env:CERT_DIR $key) | ConvertTo-SecureString
    [Environment]::SetEnvironmentVariable($key,[Net.NetworkCredential]::new('', $value).Password)
}
$env:CERT_DIR = Join-Path $env:CERT_DIR 'certs'
New-Item -ItemType Directory -Path $env:CERT_DIR -Force | Out-Null
foreach ($name in 'sign','encrypt','https') {
    $file = Join-Path $env:CERT_DIR $name
    if (!(Test-Path "$file.pfx")) {
        & $openssl req -quiet -x509 -newkey rsa:3072 -keyout "$file.key" -passout env:PFX_PASSWORD -out "$file.crt" -days 365 -subj "/CN=localhost" -addext "subjectAltName=DNS:localhost"
        & $openssl pkcs12 -export -out "$file.pfx" -inkey "$file.key" -in "$file.crt" -passin env:PFX_PASSWORD -passout env:PFX_PASSWORD
        if ($LASTEXITCODE) { throw 'Falha ao gerar certificado local' }
    }
}
$ErrorActionPreference = "Continue"
