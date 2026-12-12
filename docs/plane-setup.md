# Настройка проекта Website в Plane (10 минут, делает Егор)

Plane: https://plane.egorm-swertik.ru, workspace `Backspace_KS`.

## 1. Проект

Создать проект **Website** (identifier `BS`), добавить мемберов: 3 лида + позже кандидаты.

## 2. States (воркфлоу)

`Backlog → Todo → In Progress → In Review → Done`, плюс `Cancelled` и `Blocked`.
Все переходы — вручную, из PR ссылаемся на issue ключом (например `BS-12`).

## 3. Модули

- `web` — сайт (лид web)
- `api` — форма, БД, контракт (лид api)
- `notify` — письма/Plane (лид notify)
- `infra` — деплой, туннели, домен (Егор + лид infra)

## 4. Метки

`good first issue`, `spec`, `bug`, `infra`, `size:S`, `size:M`, `size:L`.

## 5. Циклы

2 недели, начиная с 11.01.2027 (8 циклов до 02.05.2027).

## 6. Шаблон issue

Скопировать из `plane/issue-template.md` (рядом) в Description шаблона проекта.

## 7. Интеграция с сайтом

1. Project Settings → API tokens → создать токен (scope: issues).
2. Записать в `/opt/backspace/prod/.env`:
   `PLANE_PROJECT_ID=d1186ed7-6cf4-445a-90e5-bf1daf566903` (проект Website), `PLANE_API_KEY=<токен>`, `PLANE_WORKSPACE_SLUG=trud-crut`.
3. На staging то же самое (там креды не обязательны — стоит DRY_RUN=1).
4. Проверка: заявка на staging → в логах notify `dry_run_plane`; на prod → issue в проекте
   с `external_id = application-<id>` (повторная отправка не создаёт дубль).

## 8. Приглашения

Почты 12 кандидатов + 3 лида → Workspace settings → Members → Invite.
Почта уходит с `invites@egorm-swertik.ru`. Новые аккаунты — только так (регистрация закрыта).

## Что нужно от Егора

- [ ] проект Website + токен (пункт 7)
- [ ] 15 email-адресов кандидатов и лидов
- [ ] решить, кто из лидов получает доступ админа к deployment (пока только Егор)
