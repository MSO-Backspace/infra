#!/usr/bin/env bash
# Бэкап Postgres обоих стендов: /opt/backspace/backups/YYYY-MM-DD/<env>.sql.gz, ротация 14 дней.
set -euo pipefail

root=/opt/backspace
day="$(date +%F)"
dest="$root/backups/$day"
mkdir -p "$dest"

for env in prod staging; do
  envfile="$root/$env/.env"
  [ -f "$envfile" ] || continue
  # shellcheck disable=SC1090
  # shellcheck source=/dev/null
  set -a; source "$envfile"; set +a
  container="$(docker ps --filter "label=com.docker.compose.project=backspace-$env" --filter "label=com.docker.compose.service=postgres" -q | head -1)"
  [ -n "$container" ] || { echo "{\"event\":\"backup_skip\",\"env\":\"$env\",\"reason\":\"no container\"}"; continue; }
  docker exec "$container" pg_dump -U "$POSTGRES_USER" "$POSTGRES_DB" \
    | gzip -9 > "$dest/$env.sql.gz"
  echo "{\"event\":\"backup_done\",\"env\":\"$env\",\"file\":\"$dest/$env.sql.gz\",\"time\":\"$(date -Is)\"}"
done

# ротация
find "$root/backups" -mindepth 1 -maxdepth 1 -type d -mtime +14 -exec rm -rf {} +
