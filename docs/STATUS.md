# Статус каркаса (M0)

Обновлено: 2026-12-11. Цель M0 — всё готово к старту обучения 11.01.2027.

## Готово и проверено

| Что | Где | Проверка |
|---|---|---|
| Контекст, ADR, спеки | `infra/CONTEXT.md`, `infra/docs/adr/`, `infra/docs/specs/` | — |
| api (FastAPI, форма заявки, outbox) | `/home/hermes_user/BackSpace/api` | 10 тестов, ruff, mypy, alembic |
| notify (воркер outbox, smtp/plane) | `/home/hermes_user/BackSpace/notify` | 8 тестов, dry-run лог |
| web (лендинг + форма, RU) | `/home/hermes_user/BackSpace/web` | lint, 3 теста, build |
| LXC hermes-backspace | 192.168.1.80, VMID 120 | docker, nginx, systemd |
| staging | `https://staging.backspace-msu.ru` | HTTPS 200, `/healthz` 200, POST заявки 201 |
| prod | `https://backspace-msu.ru`, `https://www.backspace-msu.ru` | HTTPS 200, HTTP→301, заявка 201 |
| Почта | tunnel → VPS postfix + OpenDKIM | DKIM-подпись `s=backspace d=backspace-msu.ru`, `opendkim-testmsg` = OK; SPF и DMARC в DNS |
| Деплой | `/opt/backspace/shared/infra/scripts/deploy.sh` | staging и prod подняты с `TAG=local` |
| CI-деплой | `deploy-staging.yml` в 4 репо: push в main → rsync в `/opt/backspace/staging/src` → `sudo deploy.sh staging local` | прогон 07.12: все 4 зелёные, staging пересобран, `/healthz` ok |
| Туннели | systemd `backspace-tunnel`, `backspace-mail-tunnel` | active, VPS `127.0.0.1:18120` и `0.0.0.0:2232` (только ключ, пароли в sshd LXC выключены) |
| Бэкап | `backspace-backup.timer` 03:30 + cron 03:40 оффсайт | `staging.sql.gz` создан |
| Логи | VictoriaLogs CT103: tag `backspace-staging/*`, время UTC | curl-запрос в VL вернул строки api/notify |
| Бэкап/рестор | `staging.sql.gz` → scratch-БД | строка `Restore Test` найдена после восстановления |
| Онбординг и Plane-инструкция | `infra/docs/onboarding.md`, `infra/docs/plane-setup.md` | — |
| Проект в реестре | `devops_projects` → `backspace-site` | set |

Защиты заявки проверены через VPS: повтор того же email в тот же день → `409` problem+json,
6 быстрых запросов с одного IP → `429` (сначала на VPS `limit_req`, затем в api), nginx-лимит
не пускает флуд до приложения. На staging лимиты подняты до 100/час, на prod — 5/час.
Локальный прогон CI-команд: api 10 тестов, notify 5, web 3 — всё зелёное, дерево чистое.

Визуальная проверка (2026-12-04): staging снят живым Chromium — главная и `/join` рендерятся
корректно (`/home/hermes_user/BackSpace/.tmp/shots/home.png`, `join.png`).
Бэкап: `backup-offsite.sh` вручную — дамп в `/var/backups/backspace/2026-12-04` на VPS.
Прод-заголовки: nosniff, X-Frame-Options DENY, Referrer-Policy. 40 КБ тело → 413.
На VPS стоковый default-vhost заменён catch-all `return 444`: неизвестные Host не получают
ни сайт, ни страницу nginx (prod/staging/plane при этом 200/200/301).

Прод-контур с почтой (Plane ещё не подключён) проверен по-настоящему (2026-12-04): заявка на
`backspace-msu.ru` → `201`, outbox `done`, письмо `noreply@backspace-msu.ru → invites@` доставлено
(`status=sent (delivered to maildir)`), в логах notify — `plane_skipped_unconfigured`. Канал Plane
пропускается, пока нет токена (коммит notify `ed831b8`); Telegram-канал удалён как не входивший в ТЗ. Замечание: OpenDKIM пока не подписывает новый домен — ключ и DNS
добавляются вместе с покупкой домена.

Домен и TLS (2026-12-11): `backspace-msu.ru` в Cloudflare (NS делегированы, зона active);
A `@`, `www`, `staging` → `168.113.172.81`, proxied=false. Certbot (nginx) выпустил один
сертификат на три имени, HTTP редиректит на HTTPS. DKIM: selector `backspace`, ключ
`/etc/opendkim/keys/backspace-msu.ru/backspace.private`; в DNS — TXT `backspace._domainkey`
(v=DKIM1…), SPF `v=spf1 ip4:168.113.172.81 -all`, DMARC `p=none rua=invites@egorm-swertik.ru`.
Тестовое письмо прошло с валидной подписью.

GitHub (2026-12-07): организация `MSO-Backspace` (Free), четыре публичных репо
`api`, `notify`, `web`, `infra`, ветка `main`; защита: PR + 1 approve, обязательные
проверки (`checks`, для сервисов ещё `image`), линейная история, запрет force-push.
CI зелёный. CI-деплой включён: секреты `STAGING_SSH_KEY/HOST/SSH_PORT` заданы, GitHub
ходит на LXC через VPS `:2232` (ключ только для `deploy`, sudo разрешён ровно на
`deploy.sh staging local`; пароли в sshd LXC выключены). Деплой идёт rsync'ом исходников
и локальной сборкой образов на LXC (GHCR-образы CI собирает, но LXC их пока не тянет —
для pull нужен токен пакетов). Параллельные пуш�� в разные репо сериализуются flock.

Смоук целиком (2026-12-04): `curl -H 'Host: staging.backspace-msu.ru' -X POST .../api/applications` → 201,
запись в БД, notify в DRY_RUN пишет письмо/телеграм/Plane в лог. Письма и Plane реально не отправлялись.

## Блокеры (нужно от Егора)

1. ~~**Plane**: создать проект `Website`~~ — сделано 2026-12-12: проект `Website`
   (`d1186ed7-6cf4-445a-90e5-bf1daf566903`) в workspace `trud-crut`, токен выпущен
   и прописан в `/opt/backspace/{prod,staging}/.env` + `~/.env/plane.env`, notify перезапущен;
   API-смоук create/delete issue прошёл. Внимание: slug workspace — `trud-crut`, не `backspace-ks`.
2. **Turnstile**: site key в `web/.env` (VITE_TURNSTILE_SITE_KEY), secret в `.env` стенда.
3. **Контент**: тексты, лого, фото (из VK), контакты, девиз — к концу января.
4. **15 почт** (12 кандов + 3 лида) — для Plane/GitHub-аккаунтов и онбординга.

## Что осталось до M0

- push в GitHub + реальный CI — сделано. Для CI-деплоя по SSH решить:
  открывать `GatewayPorts` на VPS:2232 или ходить двойным прыжком — порт наружу не открываю без просьбы;
- prod-стенд поднят (https://backspace-msu.ru) и вместе со staging отдаёт **скелет** `web`
  (коммит `d1f3072`): роутер, пустые страницы, API-клиент. Вёрстку, тексты и форму пишут канды
  по `../brandbook/`;
- онбординг-док и шаблон issue в Plane (пишется после проекта Website);
- подключить логи LXC в VictoriaLogs (CT103:5140) — см. `infra/README.md`.

## Следующие шаги для меня

1. Дождаться домена и Plane-токена → DNS + TLS + prod deploy; настроить секреты деплоя.
2. Onboarding (`infra/docs/onboarding.md`) + Plane-проект и шаблон issue.
3. Реальный тест письма через postfix VPS (без DRY_RUN) и чистая заявка на staging.
