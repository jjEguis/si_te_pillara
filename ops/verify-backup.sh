#!/usr/bin/env bash
set -euo pipefail

project=${1:?Indica el proyecto Docker Compose de prueba}
umask 077
scratch=$(mktemp -d)
destination="restore_probe_${BASHPID}_${RANDOM}"
created=false

db() {
  docker compose -p "$project" exec -T db "$@"
}

cleanup() {
  if "$created"; then
    db dropdb -U pillara "$destination"
  fi
  rm -rf -- "$scratch"
}
trap cleanup EXIT

fingerprint() {
  db psql -X -A -t -v ON_ERROR_STOP=1 -U pillara -d "$1" <<'SQL'
SELECT jsonb_build_object(
  'migration', (SELECT max(version_id) FROM goose_db_version WHERE is_applied),
  'categories', (SELECT count(*) FROM categories),
  'questions', (SELECT count(*) FROM questions),
  'users', (SELECT count(*) FROM users),
  'activeCouples', (SELECT count(*) FROM couples WHERE status='active'),
  'games', (SELECT count(*) FROM games),
  'answers', (SELECT count(*) FROM answers),
  'gameVersions', (SELECT coalesce(sum(version),0) FROM games)
);
SQL
}

before=$(fingerprint pillara)
db pg_dump -U pillara -d pillara --format=custom > "$scratch/pillara.dump"
db createdb -U pillara --template=template0 "$destination"
created=true
db pg_restore -U pillara -d "$destination" --no-owner --no-privileges \
  --exit-on-error --single-transaction < "$scratch/pillara.dump"
after=$(fingerprint "$destination")
if [[ "$before" != "$after" ]]; then
  echo "La base restaurada difiere de la base de prueba." >&2
  exit 1
fi
printf 'Restauración verificada (%s bytes)\n%s\n' "$(wc -c < "$scratch/pillara.dump")" "$after"
