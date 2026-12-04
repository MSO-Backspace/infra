# ADR-0003: Четыре отдельных репозитория в GitHub-организации

- Статус: accepted
- Дата: 2026-12-04

## Контекст

Код и CI/CD на GitHub (выбор владельца). Учебная цель — коммерческая структура: у каждой
команды свой репозиторий, свои checks и CODEOWNERS.

## Решение

GitHub-организация `backspace-msu`, репозитории:

- `web`, `api`, `notify` — сервисы; у каждого свой лид в CODEOWNERS, свой CI/CD workflow.
- `infra` — docker-compose (dev/prod/staging), nginx, деплой-скрипты, Makefile, `docs/`
  (CONTEXT, ADR, спеки), runbook.

Защита `main` во всех репозиториях: PR + 1 approve (CODEOWNERS), обязательные checks
(lint/test/build), linear history, запрет force-push.

## Последствия

- 4 CI-пайплайна вместо одного — дороже в настройке, зато команды не блокируют друг друга.
- Общий контракт — только через `api/openapi.json`; `web` генерирует клиент.
- `infra` — единственное место, где живут секреты окружений и деплой-скрипты; изменения в нём
  ревьюит владелец.
