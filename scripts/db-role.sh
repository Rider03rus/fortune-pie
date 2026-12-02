#!/usr/bin/env bash
set -euo pipefail

: "${PGSOCKET:?Run inside devenv}"
: "${PGDATABASE:?Run inside devenv}"
: "${PGPASSWORD:?Run through SecretSpec}"

psql -X --host "$PGSOCKET" --dbname "$PGDATABASE" --set ON_ERROR_STOP=on <<'SQL'
BEGIN;
SELECT 'CREATE ROLE pies LOGIN' WHERE NOT EXISTS (
    SELECT 1 FROM pg_roles WHERE rolname = 'pies'
)
\gexec
\getenv password PGPASSWORD
SET LOCAL password_encryption = 'scram-sha-256';
ALTER ROLE pies PASSWORD :'password';
GRANT USAGE ON SCHEMA public TO pies;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO pies;
COMMIT;
SQL
