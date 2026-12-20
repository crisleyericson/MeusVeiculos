#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")/.."
if [[ ! -t 0 ]]; then
  echo 'Execute em terminal interativo seguro.' >&2
  exit 1
fi
read -r -p 'E-mail do administrador: ' admin_email
read -r -s -p 'Senha do administrador: ' admin_password
printf '\n' >&2
if [[ -z $admin_email || -z $admin_password || $admin_email == *$'\n'* || $admin_password == *$'\n'* ]]; then
  echo 'Dados inválidos.' >&2
  exit 1
fi
printf '%s\n%s\n' "$admin_email" "$admin_password" |
  docker compose -f docker-compose.staging.yml exec -T meusveiculos-staging-api sh -ec '
    umask 077
    IFS= read -r email
    IFS= read -r password
    file=$(mktemp /tmp/bootstrap.XXXXXXXX)
    trap '\''rm -f "$file"'\'' EXIT HUP INT TERM
    printf "%s" "$password" > "$file"
    unset password
    export Admin__Email="$email" ADMIN_BOOTSTRAP_PASSWORD_FILE="$file"
    dotnet MeusVeiculos.Api.dll bootstrap
  '
unset admin_password
echo 'Bootstrap concluído ou administrador preexistente preservado.'
