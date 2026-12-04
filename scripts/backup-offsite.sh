#!/usr/bin/env bash
# Оффсайт-копия последнего бэкапа на VPS. Запуск по cron на LXC: 03:40.
set -euo pipefail

root=/opt/backspace
latest="$(find "$root/backups" -mindepth 1 -maxdepth 1 -type d | sort | tail -1)"
[ -n "$latest" ] || { echo "нет бэкапов"; exit 1; }

# shellcheck disable=SC1091
source "$root/shared/tunnel.env"
tar -czf - -C "$root/backups" "$(basename "$latest")" \
  | ssh -i "$root/shared/id_tunnel" -o StrictHostKeyChecking=accept-new "root@$VPS_HOST" \
      "mkdir -p /var/backups/backspace && tar -xzf - -C /var/backups/backspace && find /var/backups/backspace -mindepth 1 -maxdepth 1 -type d -mtime +14 -exec rm -rf {} +"

echo "{\"event\":\"backup_offsite_ok\",\"dir\":\"$(basename "$latest")\",\"time\":\"$(date -Is)\"}"
