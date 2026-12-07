.PHONY: dev-up dev-down infra-check
STACK ?= staging
TAG ?= local

dev-up:
	docker compose -f compose/compose.dev.yml up -d

dev-down:
	docker compose -f compose/compose.dev.yml down

# Проверка config всех compose-файлов на фиктивных значениях
infra-check:
	cp -f compose/env/stack.env.example /tmp/bs-stack.env
	cp -f compose/env/stack.env.example compose/.env
	docker compose --env-file /tmp/bs-stack.env -f compose/compose.stack.yml config -q
	rm -f compose/.env
	docker compose -f compose/compose.dev.yml config -q
	bash -n scripts/*.sh
	echo "ok"
