#!/usr/bin/env bash
# Смоук staging: страница, healthz, dry-run заявка. Запуск на LXC (или через VPS).
set -euo pipefail
host_header="${1:-staging.backspace-msu.ru}"
base="${2:-http://127.0.0.1}"

curl -fsS -o /dev/null -H "Host: ${host_header}" "${base}/"
curl -fsS -o /dev/null -H "Host: ${host_header}" "${base}/healthz"

resp="$(curl -fsS -X POST -H "Host: ${host_header}" -H 'Content-Type: application/json' -H 'X-Dry-Run: 1' \
  -d '{"full_name":"Смоук Тест","email":"smoke@example.com","course":1,"direction":"web","motivation":"Автоматический смоук после деплоя проверяет весь путь заявки.","consent":true}' \
  "${base}/api/applications")"
echo "application: ${resp}"
echo "smoke ok"
