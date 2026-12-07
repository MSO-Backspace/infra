#!/usr/bin/env bash
# Деплой одного стенда на LXC (hermes-backspace). Запуск: deploy.sh dev|staging|prod [tag]
# TAG=local — собрать образы из /opt/backspace/shared/src; иначе — docker compose pull.
set -euo pipefail

# Один деплой за раз: CI разных репо может прийти одновременно.
exec 9>/var/lock/backspace-deploy.lock
flock -w 600 9 || { echo "deploy lock timeout" >&2; exit 1; }

env="${1:-staging}"
tag="${2:-local}"
dir="/opt/backspace/${env}"
src="/opt/backspace/${env}/src"
repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

case "$env" in
  dev|staging|prod) ;;
  *) echo "usage: $0 dev|staging|prod [tag]" >&2; exit 2 ;;
esac

cd "$dir"
# shellcheck source=/dev/null
set -a; . ./.env; set +a
echo "{\"event\":\"deploy_start\",\"env\":\"$env\",\"tag\":\"$tag\",\"time\":\"$(date -Is)\"}"

# 1. Исходники и образы (только для TAG=local)
if [ "$tag" = "local" ]; then
  for svc in api notify web; do
    [ -d "$src/$svc" ] || { echo "нет $src/$svc — скопируйте исходники" >&2; exit 1; }
    docker build -q -t "ghcr.io/mso-backspace/backspace-$svc:local" "$src/$svc"
  done
else
  if [ -n "${GHCR_TOKEN:-}" ]; then
    echo "$GHCR_TOKEN" | docker login ghcr.io -u "${GHCR_USER:-deploy}" --password-stdin
  fi
fi

# 2. Подъём (compose лежит рядом с .env, чтобы env_file: .env резолвился)
cp "$repo/compose/compose.stack.yml" "$dir/docker-compose.yml"
TAG="$tag" docker compose -f "$dir/docker-compose.yml" up -d --remove-orphans

# 3. Проверка готовности
for _ in $(seq 1 30); do
  if curl -fsS "http://127.0.0.1:${API_PORT:-8100}/healthz" >/dev/null 2>&1; then
    break
  fi
  sleep 2
done
curl -fsS "http://127.0.0.1:${API_PORT:-8100}/healthz" >/dev/null
curl -fsS "http://127.0.0.1:${WEB_PORT:-8080}/" >/dev/null
echo "{\"event\":\"deploy_done\",\"env\":\"$env\",\"tag\":\"$tag\",\"time\":\"$(date -Is)\"}"
