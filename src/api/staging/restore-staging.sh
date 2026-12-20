#!/usr/bin/env bash
set -euo pipefail
umask 077
cd "$(dirname "$(readlink -f "$0")")/.."
if [[ $# != 3 || ! $3 =~ ^[[:xdigit:]]{40}$ || -z ${COMPOSE_PROJECT_NAME:-} ]]; then
  echo 'Uso: COMPOSE_PROJECT_NAME=projeto restore-staging.sh BACKUP DIRETORIO_NOVO FINGERPRINT_ASSINANTE' >&2
  exit 2
fi
backup=$1 destination=$2 signer=${3^^}
compose=(docker compose -f docker-compose.staging.yml)
api_id=$("${compose[@]}" ps -aq meusveiculos-staging-api)
if [[ -n $api_id && $(docker inspect --format '{{.State.Running}}' "$api_id") != false ]]; then
  echo 'A API deve estar parada antes da restauração.' >&2; exit 1
fi
postgres_id=$("${compose[@]}" ps -q postgres)
[[ -n $postgres_id ]] || { echo 'PostgreSQL indisponível.' >&2; exit 1; }
docker inspect --format '{{range .Config.Env}}{{println .}}{{end}}' "$postgres_id" | grep -Fx 'POSTGRES_DB=meusveiculos_staging' >/dev/null || {
  echo 'O banco selecionado não é o PostgreSQL de Staging.' >&2; exit 1;
}
volume="${COMPOSE_PROJECT_NAME}_keys"
[[ $(docker volume inspect --format '{{index .Labels "com.docker.compose.project"}}' "$volume") == "$COMPOSE_PROJECT_NAME" ]] || {
  echo 'Volume de chaves não pertence ao projeto indicado.' >&2; exit 1;
}
image=$(docker inspect --format '{{.Image}}' "$postgres_id")
docker run --rm --network none --read-only --mount "type=volume,source=$volume,target=/keys,readonly" --entrypoint sh "$image" -ec 'test -z "$(ls -A /keys)"' || {
  echo 'Volume de chaves não está vazio.' >&2; exit 1;
}
count=$("${compose[@]}" exec -T postgres sh -ec '
  export PGPASSWORD="$(cat /run/secrets/admin_password)"
  exec psql -U mv_admin -d meusveiculos_staging -At -v ON_ERROR_STOP=1
' <<'SQL'
SELECT
  (SELECT count(*) FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
   WHERE n.nspname='public' AND c.relkind IN ('r','p','v','m','S','f')) +
  (SELECT count(*) FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace WHERE n.nspname='public') +
  (SELECT count(*) FROM pg_type t JOIN pg_namespace n ON n.oid=t.typnamespace WHERE n.nspname='public') +
  (SELECT count(*) FROM pg_namespace WHERE nspname NOT IN ('public','information_schema') AND nspname NOT LIKE 'pg\_%' ESCAPE '\') +
  (SELECT count(*) FROM pg_extension WHERE extname <> 'plpgsql') +
  (SELECT count(*) FROM pg_largeobject_metadata) +
  (SELECT count(*) FROM pg_event_trigger);
SQL
)
[[ $count == 0 ]] || { echo 'Banco de destino não está vazio.' >&2; exit 1; }
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
for file in README.txt README.txt.sig SHA256SUMS SHA256SUMS.sig postgres.dump.gpg materiais.tar.gpg mailpit.tar.gpg; do
  cp -- "$backup/$file" "$scratch/$file"
done
backup=$scratch
status="$scratch/gpg-status"
gpg --quiet --batch --status-file "$status" --verify "$backup/SHA256SUMS.sig" "$backup/SHA256SUMS" 2>/dev/null || { echo 'Falha ao verificar assinatura do manifesto.' >&2; exit 1; }
awk -v signer="$signer" '$1 == "[GNUPG:]" && $2 == "VALIDSIG" && (toupper($3) == signer || toupper($NF) == signer) {found=1} END {exit !found}' "$status" || {
  echo 'Assinatura do manifesto não corresponde ao fingerprint esperado.' >&2; exit 1;
}
(cd "$backup" && sha256sum --strict --check SHA256SUMS)
: > "$status"
gpg --quiet --batch --status-file "$status" --verify "$backup/README.txt.sig" "$backup/README.txt" 2>/dev/null || { echo 'Falha ao verificar assinatura dos metadados.' >&2; exit 1; }
awk -v signer="$signer" '$1 == "[GNUPG:]" && $2 == "VALIDSIG" && (toupper($3) == signer || toupper($NF) == signer) {found=1} END {exit !found}' "$status" || {
  echo 'Assinatura dos metadados não corresponde ao fingerprint esperado.' >&2; exit 1;
}
for file in postgres.dump.gpg materiais.tar.gpg mailpit.tar.gpg; do
  : > "$status"
  gpg --quiet --batch --status-file "$status" --decrypt "$backup/$file" >/dev/null 2>/dev/null || { echo "Falha ao verificar $file." >&2; exit 1; }
  awk -v signer="$signer" '$1 == "[GNUPG:]" && $2 == "VALIDSIG" && (toupper($3) == signer || toupper($NF) == signer) {found=1} END {exit !found}' "$status" || {
    echo 'Assinatura do backup não corresponde ao fingerprint esperado.' >&2; exit 1;
  }
done
gpg --quiet --batch --decrypt "$backup/materiais.tar.gpg" 2>/dev/null | python3 staging/extract-backup.py "$destination"
gpg --quiet --batch --decrypt "$backup/mailpit.tar.gpg" 2>/dev/null | python3 staging/extract-backup.py "$destination/mailpit" mailpit
tar -C "$destination/keys" -cf - . | docker run --rm -i --network none --read-only \
  --cap-drop ALL --cap-add CHOWN --mount "type=volume,source=$volume,target=/keys" \
  --entrypoint sh "$image" -ec 'tar -xf - -C /keys && chown -R 1654:1654 /keys'
gpg --quiet --batch --decrypt "$backup/postgres.dump.gpg" 2>/dev/null | "${compose[@]}" exec -T postgres sh -ec '
  export PGPASSWORD="$(cat /run/secrets/admin_password)"
  exec pg_restore -U mv_admin -d meusveiculos_staging --exit-on-error --single-transaction
'
echo 'Banco e volume de chaves restaurados. Configure certificados e senhas do diretório restaurado com permissões adequadas antes de iniciar a API.'
