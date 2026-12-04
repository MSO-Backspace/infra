#!/usr/bin/env bash
# Установка nginx-конфига домена на VPS. Запуск: sudo install-vps.sh
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

install -m 0644 "$repo/compose/nginx/vps-backspace.conf" /etc/nginx/sites-available/backspace
ln -sf /etc/nginx/sites-available/backspace /etc/nginx/sites-enabled/backspace
# заменить стоковый default на catch-all 444
install -m 0644 "$repo/compose/nginx/vps-default.conf" /etc/nginx/sites-available/default
nginx -t
systemctl reload nginx

echo "ok: vhost backspace-msu.ru + staging.backspace-msu.ru → 127.0.0.1:18120"
echo "TLS: после DNS — certbot --nginx -d backspace-msu.ru -d www.backspace-msu.ru -d staging.backspace-msu.ru"
