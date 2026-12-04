# Инфраструктура BackSpace

Один репозиторий на всё, что не код: хосты, туннели, nginx, деплой, бэкапы, systemd.

## Стенды

| Стенд | Где | Как попасть | База |
|---|---|---|---|
| local | ноутбук | `make dev` + `uv run uvicorn` | SQLite или docker postgres + Mailpit |
| staging | LXC hermes-backspace | http://staging.backspace-msu.ru | postgres (docker), DRY_RUN=1 |
| prod | LXC hermes-backspace | http://backspace-msu.ru | postgres (docker), DRY_RUN=0 |

## Как это собрано

```
интернет → Cloudflare DNS (proxied=false)
         → VPS spb-ru: nginx :80/:443 (TLS через certbot)
         → SSH reverse tunnel 127.0.0.1:18080 → LXC:80
         → LXC nginx (слушает 80, выбирает стенд по Host)
         → docker: web:8080|8081, api:8100|8101 (только 127.0.0.1)
```

- Отдельный Postgres в каждом стенде (два compose-проекта), сеть docker у каждого своя.
- Почта: notify → `127.0.0.1:2525` → SSH-туннель на VPS → postfix :25 (свой домен, без ESP).
  Второй туннель на VPS держит reverse-порты сайта и SSH для CI (`2222`).
- Образы: `ghcr.io/backspace-msu/backspace-{api,notify,web}:sha-<commit>`.
  До публичного GitHub-org деплой staging работает на локально собранных образах с тегом `local`.

## Установка LXC (разово)

```bash
apt update && apt install -y nginx docker.io docker-compose-v2 rsync
systemctl enable --now nginx
useradd -m -s /bin/bash deploy && usermod -aG docker deploy
mkdir -p /opt/backspace/{prod,staging,shared/src}
```

Ключ туннеля (на LXC):
```bash
ssh-keygen -t ed25519 -N '' -f /opt/backspace/shared/id_tunnel
cat /opt/backspace/shared/id_tunnel.pub   # добавить на VPS в /root/.ssh/authorized_keys
```

## Деплой

```bash
# на LXC, из корня репозитория
sudo ./scripts/install-infra.sh          # nginx + systemd-юниты туннелей + env-файлы
sudo ./scripts/deploy.sh staging local    # собрать/поднять staging
curl -s http://127.0.0.1/ -H 'Host: staging.backspace-msu.ru' | head -5
```

На VPS: `./scripts/install-vps.sh` кладёт nginx-конфиг `compose/nginx/vps-backspace.conf`
и делает `nginx -t && systemctl reload nginx`.

## Секреты

- `/opt/backspace/{prod,staging}/.env` — 0600, `deploy` + root. В git только `*.env.example`.
- Пароль Postgres генерируется при установке: `scripts/install-infra.sh`.
- Внутренние сервисы (api, notify, postgres) не публикуются наружу — только 127.0.0.1.

## Бэкап

`scripts/backup.sh` — `pg_dump` всех стендов, gzip в `/opt/backspace/backups`, ротация 14 дней,
оффсайт-копия на VPS (`backup-offsite.sh`, cron 03:40). Бэкап без оффсайта не считается бэкапом.

## Логи

docker logs → journald; VictoriaLogs: syslog с LXC на CT103:5140 (настраивается на LXC,
см. README планировки). В deploy.sh и backup.sh — JSON-строки с `app_name=backspace/*`.

## Правила

- Никаких ручных правок в `/opt/backspace/*/.env` без записи в этот README.
- Изменение nginx-конфига — через репозиторий и `install-*.sh`, не на хосте.
- Порты наружу — только через VPS-nginx; прямой доступ к LXC из интернета запрещён.
