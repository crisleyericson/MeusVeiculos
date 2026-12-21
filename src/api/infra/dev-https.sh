#!/usr/bin/env bash
# Gera o HTTPS local de Development: uma CA restrita ao nome localhost e o
# certificado do servidor. A chave privada da CA é destruída ao final, portanto a
# CA instalada no aparelho não consegue assinar mais nada. Sem restrição por IP:
# o BoringSSL do Dart recusa esse tipo de name constraint.
#
# Uso: PFX_PASSWORD=... dev-https.sh <diretorio-novo> <ca-publica.pem>
set -euo pipefail

destino=${1:?Informe um diretorio novo para os certificados}
ca_publica=${2:?Informe o arquivo de saida da CA publica}
: "${PFX_PASSWORD:?Defina PFX_PASSWORD}"
[ ! -e "$destino" ] || { echo "Destino ja existe; nada foi alterado." >&2; exit 1; }

temporario=$(mktemp -d)
trap 'rm -rf "$temporario"' EXIT
# Git Bash converteria "/CN=..." em caminho do Windows.
export MSYS2_ARG_CONV_EXCL='/CN='

cat > "$temporario/ca.cnf" <<'CNF'
[req]
distinguished_name=dn
x509_extensions=ca
[dn]
[ca]
basicConstraints=critical,CA:TRUE,pathlen:0
keyUsage=critical,keyCertSign
subjectKeyIdentifier=hash
nameConstraints=critical,permitted;DNS:localhost
CNF
cat > "$temporario/leaf.cnf" <<'CNF'
basicConstraints=critical,CA:FALSE
keyUsage=critical,digitalSignature,keyEncipherment
extendedKeyUsage=serverAuth
subjectAltName=DNS:localhost
authorityKeyIdentifier=keyid
CNF

(
  cd "$temporario"
  openssl req -quiet -x509 -newkey rsa:3072 -nodes -keyout ca.key -out ca.pem \
    -days 365 -subj "/CN=MeusVeiculos Development CA (somente localhost)" -config ca.cnf
  openssl req -quiet -newkey rsa:3072 -nodes -keyout leaf.key -out leaf.csr -subj "/CN=localhost"
  openssl x509 -req -in leaf.csr -CA ca.pem -CAkey ca.key -CAcreateserial \
    -days 365 -extfile leaf.cnf -out leaf.pem 2>/dev/null
  openssl pkcs12 -export -out https.pfx -inkey leaf.key -in leaf.pem -certfile ca.pem \
    -passout env:PFX_PASSWORD
)

mkdir -p "$destino"
cp "$temporario/https.pfx" "$destino/https.pfx"
cp "$temporario/ca.pem" "$ca_publica"
openssl x509 -in "$ca_publica" -noout -fingerprint -sha256 -enddate
