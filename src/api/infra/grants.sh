#!/bin/sh
set -eu
export PGPASSWORD="$(cat /run/secrets/admin_password)"
psql -v ON_ERROR_STOP=1 -f /scripts/grants.sql
