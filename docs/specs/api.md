# Спека сервиса `api`

- Владелец: лид `api`; команда: 4 кандидата
- Репозиторий: `backspace-msu/api`
- Статус: v1, черновик к старту

## Назначение

Приём заявок кандидатов: валидация, защита от спама и дублей, запись в Postgres, постановка
событий в outbox. Единственный сервис, который пишет в БД.

## Эндпоинты

| Метод | Путь | Назначение |
|---|---|---|
| POST | `/api/v1/applications` | Принять заявку |
| GET | `/healthz` | Liveness |
| GET | `/readyz` | Readiness (проверка БД) |
| GET | `/openapi.json` | Контракт (генерирует FastAPI) |

### POST `/api/v1/applications`

Тело (JSON):
```json
{
  "full_name": "Иван Иванов",
  "email": "ivan@example.com",
  "phone": "+79991234567",
  "telegram": "@ivan",
  "faculty": "ВМК",
  "course": 2,
  "direction": "web",
  "motivation": "Хочу научиться делать сайты и попасть в отряд",
  "consent": true,
  "turnstile_token": "...",
  "honeypot": ""
}
```

Правила: те же, что в [`web.md`](web.md), плюс серверная проверка Turnstile
(`https://challenges.cloudflare.com/turnstile/v0/siteverify`), honeypot обязан быть пустым.
`direction` — enum: `web`, `api`, `notify`, `design`, `media`, `other`.

Ответы:
- `201 {"id": "uuid"}` — заявка сохранена, события в outbox.
- `400/422` — `application/problem+json` с `errors[]` (поле, код, сообщение).
- `409` — дубль: заявка с этим email уже была сегодня.
- `429` — превышен лимит (5/час на IP, 20/день на IP; in-memory `slowapi`).
- `503` — БД/внешняя проверка недоступны.

Служебное: заголовок `X-Dry-Run: 1` разрешён только при `ALLOW_DRY_RUN=1` (staging) —
заявка сохраняется, outbox не наполняется; используется smoke-тестом деплоя.

## Модель данных

`applications`: `id uuid pk`, `created_at timestamptz`, `full_name`, `email citext`,
`phone`, `telegram`, `faculty`, `course smallint`, `direction`, `motivation text`,
`consent boolean`, `consent_at timestamptz`, `source varchar(64)`, `status` (default `new`),
`ip_hash bytea`, `ua_hash bytea`, `is_dry_run boolean default false`.

`outbox`: `id bigserial pk`, `topic varchar(64)`, `payload jsonb`, `attempts int default 0`,
`next_attempt_at timestamptz default now()`, `status` (`pending|processing|processed|dead`),
`last_error text`, `processed_at timestamptz`, `created_at`.

Индексы: `unique (lower(email), (created_at::date))` (дедуп), `outbox (status, next_attempt_at)`.
Миграции — Alembic.

## События outbox (в одной транзакции с INSERT)

| topic | кому | назначение |
|---|---|---|
| `confirmation_email` | кандидат | письмо «заявка принята» |
| `application_created` | КС | issue в Plane + сообщение в Telegram |

## Middleware-стек

`request-id` (echo/лог), JSON-access-log, CORS (только домены сайта), security headers,
лимит тела 32 KB, rate-limit, глобальный error handler → `problem+json`. Настройки — через
`pydantic-settings` (`API_*`).

## Конфигурация

`DATABASE_URL`, `TURNSTILE_SECRET_KEY`, `ALLOWED_ORIGINS`, `ALLOW_DRY_RUN`, `LOG_LEVEL`,
`RATE_LIMIT_*`.

## Наблюдаемость

Structlog JSON в stdout (→ VictoriaLogs), `request_id` во всех записях, `/healthz` без БД,
`/readyz` с `SELECT 1`. Метрики Prometheus — вне v1.

## Тесты

`pytest`: валидация полей, honeypot, Turnstile-мок, дубль → 409, лимит → 429, outbox в одной
транзакции, `X-Dry-Run` не создаёт outbox, `/readyz` при упавшей БД. Postgres — service-контейнер.

## Вне v1

Авторизация, админ-эндпоинты, аналитика, экспорт, загрузка файлов.
