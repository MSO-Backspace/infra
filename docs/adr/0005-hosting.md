# ADR-0005: Хостинг — LXC на pve, nginx на spb-ru, SSH-туннель, домен на Cloudflare

- Статус: accepted
- Дата: 2026-12-04

## Контекст

Домашний Proxmox (pve) уже держит Plane и десяток сервисов; VPS `spb-ru`
(1 vCPU, ~1 GB RAM, 21 GB) — только edge. Домен `backspace-msu.ru` покупает владелец.
Нужно: HTTPS, staging + прод, логи, бэкапы, без открытых портов из LAN.

## Решение

- **Приложение:** новый LXC `hermes-backspace` на pve (2 vCPU, 2–4 GB, 20 GB, Debian 12,
  Docker + compose). Наружу не смотрит.
- **Edge:** nginx на `spb-ru` терминирует TLS (Let's Encrypt certbot) для
  `backspace-msu.ru`, `www`, `staging.backspace-msu.ru` и проксирует через SSH reverse-туннели
  на LXC (порты 8080/8081). Схема уже работает на Plane и minichat.
- **DNS:** зона `backspace-msu.ru` в Cloudflare (делегирование NS регистратором), записи
  `A @`, `A www`, `A staging` → IP spb-ru, `proxied=false` (certbot и почта проще).
- **Почта:** отправка через postfix `spb-ru` по SSH-туннелю (127.0.0.1:2525 → :25), From
  `noreply@backspace-msu.ru`; домен добавляется в OpenDKIM + SPF
  (`v=spf1 a:mail.egorm-swertik.ru ~all`) + DMARC `p=none`. Fallback From —
  `invites@egorm-swertik.ru` (уже с валидными SPF/DKIM/PTR).
- **Бэкапы:** `pg_dump` ежедневно, оффсайт-зеркало на VPS, ротация 14/8.
- **Логи:** journald → vlagent/rsyslog → VictoriaLogs CT103, `app_name=backspace/*`.

Отвергнуто: Cloudflare Tunnel (внешняя зависимость, медленнее отладка), прямой port-forward
(нет публичного IP), размещение на spb-ru (не хватит RAM под Postgres + два стека).

## Последствия

- Один LXC = общий ресурс: staging и прод разделены директориями compose и разными БД,
  падение LXC роняет оба.
- Туннели — systemd-юниты на LXC и VPS; при рестарте хоста поднимаются автоматически.
- Секреты окружений — `.env` на LXC (0600), не в git и не в CI.
