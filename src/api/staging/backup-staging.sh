#!/usr/bin/env bash
set -euo pipefail
umask 077
cd "$(dirname "$(readlink -f "$0")")/.."
if [[ $# != 3 || ! $2 =~ ^[[:xdigit:]]{40}$ || ! $3 =~ ^[[:xdigit:]]{40}$ ]]; then
  echo 'Uso: backup-staging.sh DIRETORIO_NOVO FINGERPRINT_DESTINATARIO FINGERPRINT_ASSINANTE' >&2
  exit 2
fi
destination=$1 recipient=$2 signer=$3
compose=(docker compose -f docker-compose.staging.yml)
api_id=$("${compose[@]}" ps -aq meusveiculos-staging-api)
[[ -n $api_id && $(docker inspect --format '{{.State.Running}}' "$api_id") == false ]] || {
  echo 'Pare a API e confira a janela de manutenção antes do backup.' >&2; exit 1;
}
docker inspect --format '{{range .Config.Env}}{{println .}}{{end}}' "$api_id" | grep -Fx 'ASPNETCORE_ENVIRONMENT=Staging' >/dev/null || {
  echo 'A API selecionada não é de Staging.' >&2; exit 1;
}
[[ $("${compose[@]}" ps --status running -q postgres | wc -l) -eq 1 ]] || {
  echo 'O PostgreSQL de Staging precisa estar em execução.' >&2; exit 1;
}
postgres_id=$("${compose[@]}" ps -q postgres)
docker inspect --format '{{range .Config.Env}}{{println .}}{{end}}' "$postgres_id" | grep -Fx 'POSTGRES_DB=meusveiculos_staging' >/dev/null || {
  echo 'O banco selecionado não é o PostgreSQL de Staging.' >&2; exit 1;
}
gpg --quiet --batch --list-keys "$recipient" >/dev/null
gpg --quiet --batch --list-secret-keys "$signer" >/dev/null
mkdir -m 700 -- "$destination"
printf '%s\n' 'Staging backup v1' > "$destination/README.txt"
printf 'imagem_api=%s\n' "$(docker inspect --format '{{.Image}}' "$api_id")" >> "$destination/README.txt"
printf 'criado_utc=%s\n' "$(date -u +%FT%TZ)" >> "$destination/README.txt"
gpg --quiet --batch --yes --local-user "$signer" --detach-sign --output "$destination/README.txt.sig" "$destination/README.txt"
encrypt() { gpg --no-options --no-encrypt-to --quiet --batch --yes --local-user "$signer" --recipient "$recipient" --sign --encrypt --output "$1"; }
"${compose[@]}" exec -T postgres sh -ec '
  export PGPASSWORD="$(cat /run/secrets/admin_password)"
  exec pg_dump -U mv_admin -d meusveiculos_staging -Fc
' | encrypt "$destination/postgres.dump.gpg"
"${compose[@]}" run --no-deps --rm -T --entrypoint tar meusveiculos-staging-api \
  -cf - -C /app keys -C / certs run/secrets/signing_password run/secrets/encryption_password \
  | encrypt "$destination/materiais.tar.gpg"
python3 staging/package-mailpit.py | encrypt "$destination/mailpit.tar.gpg"
(cd "$destination" && sha256sum README.txt postgres.dump.gpg materiais.tar.gpg mailpit.tar.gpg > SHA256SUMS)
gpg --quiet --batch --yes --local-user "$signer" --detach-sign --output "$destination/SHA256SUMS.sig" "$destination/SHA256SUMS"
printf '%s\n' 'Backup criado; confirme assinatura, restauração e cópia externa antes de confiar nele.'
