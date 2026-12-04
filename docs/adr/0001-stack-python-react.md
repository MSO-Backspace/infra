# ADR-0001: Стек — Python (FastAPI) + React (Vite, TypeScript)

- Статус: accepted
- Дата: 2026-12-04
- Контекст: 12 кандидатов без опыта, 2–3 ч/нед, 3 лида, владелец связывает сервисы.

## Контекст

Нужен стек, который: (а) знаком студентам МГУ (Python в программе), (б) даёт рыночный опыт
фронтенда, (в) позволяет трём командам работать параллельно по контракту, (г) не требует
экзотики в деплое.

Рассматривали: TypeScript-монолит (Next.js + Fastify), Python + React, сплит Next.js + FastAPI.

## Решение

- **Бэкенд:** Python 3.12, FastAPI, Pydantic v2, SQLAlchemy 2 (sync), Alembic.
- **Фронтенд:** React 19, Vite, TypeScript, React Router, CSS Modules.
- **Контракт:** FastAPI отдаёт `/openapi.json`; фронт генерирует типы (`openapi-typescript`)
  и клиент (`openapi-fetch`).

Стек выбрал владелец (вариант «Python: FastAPI + React»), несмотря на рекомендацию
одноязычного TypeScript — причина: Python ближе кандидатам и лидам.

## Последствия

- Два языка (Python + TypeScript) → стык команд только через OpenAPI; ручные типы запрещены.
- Инструменты: `uv` для Python (системный python3 без pip), `pnpm` для фронта.
- TypeScript на фронте — с прагматичным `strict: false` на старте; ужесточаем по мере роста.
- Тесты: `pytest` + `vitest`; e2e — Playwright, если успеваем.
