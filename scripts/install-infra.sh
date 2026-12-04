#!/usr/bin/env bash
# Установка nginx, env-файлов и systemd-юнитов на LXC. Запуск: sudo install-infra.sh
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

[[ $EUID -eq 0 ]] || { echo "нужен root" >&2; exit 1; }

# 1. nginx на LXC: выбирает стенд по Host
install -m 0644 "$repo/compose/nginx/lxc-backspace.conf" /etc/nginx/sites-available/backspace
ln -sf /etc/nginx/sites-available/backspace /etc/nginx/sites-enabled/backspace
rm -f /etc/nginx/sites-enabled/default
nginx -t
systemctl reload nginx

# 2. env-файлы стендов (не перезаписываются)
for env_dir in staging prod; do
  mkdir -p "/opt/backspace/$env_dir"
  if [ ! -f "/opt/backspace/$env_dir/.env" ]; then
    cp "$repo/compose/env/stack.env.example" "/opt/backspace/$env_dir/.env"
    sed -i "s|^STACK=.*|STACK=$env_dir|" "/opt/backspace/$env_dir/.env"
    sed -i "s|^WEB_PORT=.*|WEB_PORT=$([ "$env_dir" = prod ] && echo 8080 || echo 8081)|" "/opt/backspace/$env_dir/.env"
    sed -i "s|^API_PORT=.*|API_PORT=$([ "$env_dir" = prod ] && echo 8100 || echo 8101)|" "/opt/backspace/$env_dir/.env"
    sed -i "s|^POSTGRES_DB=.*|POSTGRES_DB=backspace_$env_dir|" "/opt/backspace/$env_dir/.env"
    sed -i "s|^POSTGRES_PASSWORD=.*|POSTGRES_PASSWORD=$(openssl rand -hex 16)|" "/opt/backspace/$env_dir/.env"
    sed -i "s|^HASH_SALT=.*|HASH_SALT=$(openssl rand -hex 16)|" "/opt/backspace/$env_dir/.env"
    [ "$env_dir" = staging ] && sed -i "s|^DRY_RUN=.*|DRY_RUN=1|;s|^ALLOW_DRY_RUN=.*|ALLOW_DRY_RUN=1|" "/opt/backspace/$env_dir/.env"
    chown root:deploy "/opt/backspace/$env_dir/.env"
    chmod 0640 "/opt/backspace/$env_dir/.env"
  fi
done

# 3. Ключ туннеля
[ -f /opt/backspace/shared/id_tunnel ] || ssh-keygen -t ed25519 -N '' -f /opt/backspace/shared/id_tunnel -q
chmod 0600 /opt/backspace/shared/id_tunnel

# 4. tunnel.env
if [ ! -f /opt/backspace/shared/tunnel.env ]; then
  cp "$repo/compose/env/tunnel.env.example" /opt/backspace/shared/tunnel.env
  sed -i "s|^VPS_HOST=.*|VPS_HOST=${VPS_HOST:-168.113.172.81}|" /opt/backspace/shared/tunnel.env
  chmod 0644 /opt/backspace/shared/tunnel.env
fi

# 5. Скрипты бэкапа рядом с env-файлами (юниты ссылаются на /opt/backspace/shared)
install -m 0755 "$repo/scripts/backup.sh" /opt/backspace/shared/backup.sh
install -m 0755 "$repo/scripts/backup-offsite.sh" /opt/backspace/shared/backup-offsite.sh

# 6. systemd-юниты
install -m 0644 "$repo/systemd/backspace-tunnel.service" /etc/systemd/system/
install -m 0644 "$repo/systemd/backspace-mail-tunnel.service" /etc/systemd/system/
install -m 0644 "$repo/systemd/backspace-backup.service" /etc/systemd/system/
install -m 0644 "$repo/systemd/backspace-backup.timer" /etc/systemd/system/
systemctl daemon-reload
systemctl enable --now backspace-tunnel.service backspace-mail-tunnel.service backspace-backup.timer

echo "ok: nginx, env, туннели, таймер бэкапа"
echo "не забудьте: cat /opt/backspace/shared/id_tunnel.pub >> /root/.ssh/authorized_keys на VPS"
