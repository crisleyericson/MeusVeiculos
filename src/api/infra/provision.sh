#!/bin/sh
set -eu
export PGPASSWORD="$(cat /run/secrets/admin_password)"
export MIGRATION_PASSWORD="$(cat /run/secrets/migration_password)"
export RUNTIME_PASSWORD="$(cat /run/secrets/runtime_password)"
psql -v ON_ERROR_STOP=1 -f /scripts/provision.sql
