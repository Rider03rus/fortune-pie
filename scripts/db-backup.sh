#!/usr/bin/env bash
set -euo pipefail
umask 077

if (($# != 1)) || [[ -z $1 ]]; then
  printf 'Usage: %s OUTPUT.sql.zst.gpg\n' "${0##*/}" >&2
  exit 2
fi

: "${GPG_RECIPIENT:?Set GPG_RECIPIENT to a GPG encryption key}"
output=$1
output_dir=$(dirname -- "$output")
mkdir -p -- "$output_dir"

if [[ -e $output || -L $output ]]; then
  printf 'File already exists: %s\n' "$output" >&2
  exit 1
fi

tmpdir=$(mktemp -d -- "$output_dir/.db-backup.XXXXXXXX")
cleanup() {
  rm -f -- "$tmpdir/backup.gpg"
  rmdir -- "$tmpdir"
}
trap cleanup EXIT

# PostgreSQL connection settings come from the PG* environment variables.
pg_dump --format=plain --no-owner --no-privileges |
  zstd -T0 -3 |
  gpg --batch --compress-algo none --encrypt \
    --recipient "$GPG_RECIPIENT" \
    --output "$tmpdir/backup.gpg"

# Publish on the same filesystem without replacing a competing backup.
ln --no-target-directory -- "$tmpdir/backup.gpg" "$output"
printf 'Saved encrypted backup: %s\n' "$output"
