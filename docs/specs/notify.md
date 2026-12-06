# Спека сервиса `notify`

- Владелец: лид `notify`; команда: 4 кандидата
- Репозиторий: `backspace-msu/notify`
- Статус: v1, черновик к старту

## Назначение

Доставка уведомлений по событиям из outbox: письмо кандидату и issue в Plane.
Единственный сервис с доступом во внешний мир.

## Цикл обработки

- FastAPI-процесс, фоновый поллер в `lifespan`: каждые **5 с** забирает до 10 строк
  `outbox WHERE status='pending' AND next_attempt_at <= now() ORDER BY id FOR UPDATE SKIP LOCKED`,
  переводит в `processing`, обрабатывает, пишет `processed` / ошибку.
- Ретраи: `attempts+1`, backoff 10 с → 1 мин → 5 мин → 30 мин → 2 ч → 6 ч → 12 ч → 24 ч;
  после 8-й неудачи — `status='dead'` (виден в `/readyz`-логе и в БД).
- Идемпотентность: повтор письма допустим; Plane — проверка существующего issue по `external_id`.

## Темы и адаптеры

| topic | адаптер | детали |
|---|---|---|
| `confirmation_email` | SMTP | `127.0.0.1:2525` (SSH-туннель на postfix spb-ru), From `noreply@backspace-msu.ru`; plain text, тема «BackSpace: заявка получена» |
| `application_created` | Plane API | `POST /api/v1/workspaces/{slug}/projects/{uuid}/issues/` (`X-API-Key`), name «Заявка: {full_name}», label `application`, `description_html` из полей, `external_id` = application id |

Каналы внутри `application_created`: письмо кандидату и Plane. Сбой одного не отменяет другой;
если Plane ещё не настроен — канал пропускается с warning, событие не заваливается в ретраи.

## Конфигурация

`DATABASE_URL`, `SMTP_HOST/PORT/FROM/REPLY_TO`,
`PLANE_BASE_URL`, `PLANE_WORKSPACE_SLUG`, `PLANE_PROJECT_ID`, `PLANE_API_KEY`,
`POLL_INTERVAL_SECONDS`, `DRY_RUN` (staging: письма/Plane не отправляются, только лог).

## Наблюдаемость

`/healthz` (процесс жив), `/readyz` (БД доступна), structlog JSON, счётчик pending/dead в логе
каждого цикла.

## Тесты

`pytest` с моками SMTP/httpx: успешная отправка, ретрай при 5xx, backoff-расписание,
dead-letter после 8 попыток, идемпотентность Plane (второй вызов не создаёт дубль),
DRY_RUN ничего не отправляет, `/readyz` при упавшей БД.

## Вне v1

Очереди-брокеры, планировщик рассылок, шаблоны в БД, веб-админка, SMS.
