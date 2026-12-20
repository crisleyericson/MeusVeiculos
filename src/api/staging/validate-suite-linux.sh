#!/bin/bash
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")/.."
name=mv-suite-$(openssl rand -hex 6)
mail=${name}-mail
password=$(openssl rand -hex 24)
cleanup() { docker rm -f "$mail" "$name" >/dev/null 2>&1 || true; }
trap cleanup EXIT
docker run -d --name "$name" -e POSTGRES_USER=meusveiculos -e "POSTGRES_PASSWORD=$password" postgres:17-alpine >/dev/null
docker run -d --name "$mail" --network "container:$name" axllent/mailpit:v1.35.0 >/dev/null
for _ in $(seq 1 60); do
  if docker exec "$name" pg_isready -U meusveiculos >/dev/null 2>&1; then ready=true; break; fi
  sleep 1
done
test "${ready:-false}" = true
docker run --rm --network "container:$name" -v "$PWD:/src:ro" \
  -e PG_PORT=5432 -e SMTP_PORT=1025 -e MAIL_PORT=8025 -e "POSTGRES_PASSWORD=$password" \
  mcr.microsoft.com/dotnet/sdk:10.0 sh -c '
    set -e
    mkdir /work
    tar -C /src --exclude=bin --exclude=obj -cf - . | tar -C /work -xf -
    dotnet build /work/MeusVeiculos.Api.slnx
    dotnet test /work/MeusVeiculos.Api.slnx --no-build --logger "console;verbosity=minimal"
  '
