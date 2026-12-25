# ==========================================
# NestJS + TypeORM + Vue + PostgreSQL (Boilerplate)
# ==========================================
.PHONY: \
	help check-files check-files-prod \
	up up-prod down down-prod restart build build-prod rebuild rebuild-prod \
	logs logs-prod logs-web logs-web-prod logs-app logs-app-prod logs-worker logs-worker-prod logs-migrate-prod logs-postgres logs-postgres-prod logs-redis logs-redis-prod logs-pgadmin \
	status status-prod \
	shell-web shell-web-prod shell shell-prod shell-worker shell-worker-prod shell-postgres shell-postgres-prod shell-redis shell-redis-prod \
	setup npm-install npm-require npm nest npm-web npm-web-require \
	migrate migrate-status migration-generate migration-create rollback fresh \
	test test-e2e test-coverage lint test-web lint-web \
	info validate \
	clean clean-all dev-reset clean-prod clean-all-prod prod-reset

# Цвета для вывода
YELLOW=\033[0;33m
GREEN=\033[0;32m
RED=\033[0;31m
NC=\033[0m

# Переменные Compose
COMPOSE = docker compose -f docker-compose.yml
COMPOSE_PROD = docker compose --env-file .env.production -f docker-compose.prod.yml -f docker-compose.prod.local.yml

# Команда миграций: сначала компиляция, чтобы увидеть только что созданные файлы.
# Старые скомпилированные миграции удаляем: иначе выполнилась бы и та, чей файл уже удалён
MIGRATION = $(COMPOSE) exec $(APP_SERVICE) npm run -s migration:build && $(COMPOSE) exec $(APP_SERVICE) npm run -s

# Прочитать значение из env-файла: $(call env,ФАЙЛ,ПЕРЕМЕННАЯ,ПО УМОЛЧАНИЮ)
env = $(or $(shell grep '^$(2)=' $(1) 2>/dev/null | cut -d '=' -f 2- | tr -d '[:space:]'),$(3))

WEB_PORT := $(call env,.env,WEB_PORT,3000)
APP_PORT := $(call env,.env,APP_PORT,3001)
PGADMIN_PORT := $(call env,.env,PGADMIN_PORT,8080)
DB_FORWARD_PORT := $(call env,.env,DB_FORWARD_PORT,5432)
REDIS_FORWARD_PORT := $(call env,.env,REDIS_FORWARD_PORT,6379)
DEBUG_PORT := $(call env,.env,DEBUG_PORT,9229)
WEB_PORT_PROD := $(call env,.env.production,WEB_PORT,3000)

# Сервисы (имена сервисов из compose-файлов)
WEB_SERVICE=nestjs-web-typeorm-vue
APP_SERVICE=nestjs-app-typeorm-vue
WORKER_SERVICE=nestjs-worker-typeorm-vue
MIGRATE_SERVICE=nestjs-migrate-typeorm-vue
POSTGRES_SERVICE=nestjs-postgres-typeorm-vue
REDIS_SERVICE=nestjs-redis-typeorm-vue
PGADMIN_SERVICE=nestjs-pgadmin-typeorm-vue

help: ## Показать справку
	@printf "$(YELLOW)NestJS + TypeORM + Vue Docker Boilerplate$(NC)\n"
	@echo "======================================"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "$(GREEN)%-22s$(NC) %s\n", $$1, $$2}'

check-files: ## Проверить наличие всех необходимых файлов
	@test -f docker-compose.yml || (printf "$(RED)✗ docker-compose.yml не найден$(NC)\n" && exit 1)
	@test -f api/docker/node.Dockerfile || (printf "$(RED)✗ api/docker/node.Dockerfile не найден$(NC)\n" && exit 1)
	@test -f .env || (printf "$(RED)✗ .env не найден. Создайте его: cp .env.example .env$(NC)\n" && exit 1)
	@test -f api/package-lock.json || (printf "$(RED)✗ api/package-lock.json не найден. Скопируйте boilerplate в проект NestJS$(NC)\n" && exit 1)
	@test -f api/src/worker.ts || (printf "$(RED)✗ api/src/worker.ts не найден. Выполните шаг 4 из SETUP.md$(NC)\n" && exit 1)
	@test -f api/src/database/data-source.ts || (printf "$(RED)✗ api/src/database/data-source.ts не найден. Выполните шаг 4 из SETUP.md$(NC)\n" && exit 1)
	@test -f web/package-lock.json || (printf "$(RED)✗ web/package-lock.json не найден. Выполните шаг 1 из SETUP.md$(NC)\n" && exit 1)
	@test -f web/docker/node.Dockerfile || (printf "$(RED)✗ web/docker/node.Dockerfile не найден. Выполните шаг 2 из SETUP.md$(NC)\n" && exit 1)
	@printf "$(GREEN)✓ Все файлы на месте$(NC)\n"

check-files-prod: ## Проверить наличие файлов для production
	@test -f docker-compose.prod.yml || (printf "$(RED)✗ docker-compose.prod.yml не найден$(NC)\n" && exit 1)
	@test -f docker-compose.prod.local.yml || (printf "$(RED)✗ docker-compose.prod.local.yml не найден$(NC)\n" && exit 1)
	@test -f api/docker/node.Dockerfile || (printf "$(RED)✗ api/docker/node.Dockerfile не найден$(NC)\n" && exit 1)
	@test -f web/docker/nginx.Dockerfile || (printf "$(RED)✗ web/docker/nginx.Dockerfile не найден$(NC)\n" && exit 1)
	@test -f .env.production || (printf "$(RED)✗ .env.production не найден. Создайте его: cp .env.production.example .env.production$(NC)\n" && exit 1)
	@printf "$(GREEN)✓ Все файлы на месте$(NC)\n"

up: check-files ## Запустить контейнеры (Dev)
	$(COMPOSE) up -d
	@printf "$(GREEN)✓ Проект запущен на http://localhost:$(WEB_PORT)$(NC)\n"

up-prod: check-files-prod ## Собрать и запустить контейнеры (Prod)
	$(COMPOSE_PROD) up -d --build
	@printf "$(GREEN)✓ Проект (Prod) запущен на http://localhost:$(WEB_PORT_PROD)$(NC)\n"

down: ## Остановить контейнеры
	$(COMPOSE) down

down-prod: ## Остановить контейнеры (Prod)
	$(COMPOSE_PROD) down

restart: ## Перезапустить контейнеры
	$(COMPOSE) restart

build: ## Собрать образы (Dev)
	$(COMPOSE) build

build-prod: ## Собрать образы (Prod)
	$(COMPOSE_PROD) build

rebuild: ## Пересобрать образы без кэша (Dev)
	$(COMPOSE) build --no-cache

rebuild-prod: ## Пересобрать prod образы без кэша
	$(COMPOSE_PROD) build --no-cache

logs: ## Показать логи всех сервисов
	$(COMPOSE) logs -f

logs-prod: ## Показать логи всех сервисов (Prod)
	$(COMPOSE_PROD) logs -f

logs-web: ## Просмотр логов сайта (Vue)
	$(COMPOSE) logs -f $(WEB_SERVICE)

logs-web-prod: ## Просмотр логов сайта (Prod)
	$(COMPOSE_PROD) logs -f $(WEB_SERVICE)

logs-app: ## Просмотр логов приложения
	$(COMPOSE) logs -f $(APP_SERVICE)

logs-app-prod: ## Просмотр логов приложения (Prod)
	$(COMPOSE_PROD) logs -f $(APP_SERVICE)

logs-worker: ## Просмотр логов Worker
	$(COMPOSE) logs -f $(WORKER_SERVICE)

logs-worker-prod: ## Просмотр логов Worker (Prod)
	$(COMPOSE_PROD) logs -f $(WORKER_SERVICE)

logs-migrate-prod: ## Просмотр логов миграций (Prod)
	$(COMPOSE_PROD) logs -f $(MIGRATE_SERVICE)

logs-postgres: ## Просмотр логов PostgreSQL
	$(COMPOSE) logs -f $(POSTGRES_SERVICE)

logs-postgres-prod: ## Просмотр логов PostgreSQL (Prod)
	$(COMPOSE_PROD) logs -f $(POSTGRES_SERVICE)

logs-redis: ## Просмотр логов Redis
	$(COMPOSE) logs -f $(REDIS_SERVICE)

logs-redis-prod: ## Просмотр логов Redis (Prod)
	$(COMPOSE_PROD) logs -f $(REDIS_SERVICE)

logs-pgadmin: ## Просмотр логов pgAdmin
	$(COMPOSE) logs -f $(PGADMIN_SERVICE)

status: ## Статус контейнеров
	$(COMPOSE) ps

status-prod: ## Статус контейнеров (Prod)
	$(COMPOSE_PROD) ps -a

shell-web: ## Войти в контейнер сайта (Vue)
	$(COMPOSE) exec $(WEB_SERVICE) bash

shell-web-prod: ## Войти в контейнер сайта (Prod)
	$(COMPOSE_PROD) exec $(WEB_SERVICE) sh

shell: ## Войти в контейнер приложения
	$(COMPOSE) exec $(APP_SERVICE) bash

shell-prod: ## Войти в контейнер приложения (Prod)
	$(COMPOSE_PROD) exec $(APP_SERVICE) bash

shell-worker: ## Войти в контейнер Worker
	$(COMPOSE) exec $(WORKER_SERVICE) bash

shell-worker-prod: ## Войти в контейнер Worker (Prod)
	$(COMPOSE_PROD) exec $(WORKER_SERVICE) bash

shell-postgres: ## Подключиться к PostgreSQL CLI
	$(COMPOSE) exec $(POSTGRES_SERVICE) sh -c 'PGPASSWORD="$$POSTGRES_PASSWORD" psql -U "$$POSTGRES_USER" -d "$$POSTGRES_DB"'

shell-postgres-prod: ## Подключиться к PostgreSQL CLI (Prod)
	$(COMPOSE_PROD) exec $(POSTGRES_SERVICE) sh -c 'PGPASSWORD="$$POSTGRES_PASSWORD" psql -U "$$POSTGRES_USER" -d "$$POSTGRES_DB"'

shell-redis: ## Подключиться к Redis CLI
	$(COMPOSE) exec $(REDIS_SERVICE) redis-cli

shell-redis-prod: ## Подключиться к Redis CLI (Prod)
	$(COMPOSE_PROD) exec $(REDIS_SERVICE) redis-cli

# --- Установка ---

setup: check-files ## Полная инициализация проекта с нуля
	$(COMPOSE) build
	$(COMPOSE) up -d --wait
	@$(MAKE) migrate
	@printf "$(GREEN)✓ Проект готов: http://localhost:$(WEB_PORT)$(NC)\n"

# --- Команды NPM и Nest CLI ---

npm-install: ## Установить NPM зависимости (api и web)
	$(COMPOSE) exec $(APP_SERVICE) npm install
	$(COMPOSE) exec $(WEB_SERVICE) npm install
	$(COMPOSE) restart $(APP_SERVICE) $(WORKER_SERVICE) $(WEB_SERVICE)

npm-require: ## Установить пакет в api (make npm-require PACKAGE=argon2)
	$(COMPOSE) exec $(APP_SERVICE) npm install $(PACKAGE)

npm: ## Запустить команду npm в api (make npm CMD="outdated")
	$(COMPOSE) exec $(APP_SERVICE) npm $(CMD)

nest: ## Запустить Nest CLI (make nest CMD="g resource users")
	$(COMPOSE) exec $(APP_SERVICE) npx nest $(CMD)

npm-web-require: ## Установить пакет в web (make npm-web-require PACKAGE=@vueuse/core)
	$(COMPOSE) exec $(WEB_SERVICE) npm install $(PACKAGE)

npm-web: ## Запустить команду npm в web (make npm-web CMD="outdated")
	$(COMPOSE) exec $(WEB_SERVICE) npm $(CMD)

# --- Миграции ---

migrate: ## Запустить миграции
	$(MIGRATION) migration:run

migrate-status: ## Показать, какие миграции выполнены
	$(MIGRATION) migration:show

migration-generate: ## Создать миграцию по изменениям в entity (make migration-generate NAME=AddUsers)
	@test -n "$(NAME)" || (printf "$(RED)✗ Укажите имя: make migration-generate NAME=AddUsers$(NC)\n" && exit 1)
	$(MIGRATION) migration:generate -- src/database/migrations/$(NAME)

migration-create: ## Создать пустую миграцию (make migration-create NAME=FillRoles)
	@test -n "$(NAME)" || (printf "$(RED)✗ Укажите имя: make migration-create NAME=FillRoles$(NC)\n" && exit 1)
	$(COMPOSE) exec $(APP_SERVICE) npm run migration:create -- src/database/migrations/$(NAME)

rollback: ## Откатить последнюю миграцию
	$(MIGRATION) migration:revert

fresh: ## Удалить все таблицы и выполнить миграции заново
	$(MIGRATION) schema:drop
	@$(MAKE) migrate

# --- Тесты ---

test: ## Запустить unit-тесты (Vitest)
	$(COMPOSE) exec $(APP_SERVICE) npm test

test-e2e: ## Запустить e2e-тесты
	$(COMPOSE) exec $(APP_SERVICE) npm run test:e2e

test-coverage: ## Запустить тесты с покрытием кода
	$(COMPOSE) exec $(APP_SERVICE) npm run test:cov

lint: ## Проверить код линтером
	$(COMPOSE) exec $(APP_SERVICE) npm run lint

test-web: ## Запустить тесты сайта (Vitest)
	$(COMPOSE) exec $(WEB_SERVICE) npm run test:unit -- --run

lint-web: ## Проверить и исправить код сайта линтером
	$(COMPOSE) exec $(WEB_SERVICE) npm run lint

# --- Утилиты ---

info: ## Показать информацию о проекте
	@printf "$(YELLOW)NestJS + TypeORM + Vue Development Environment$(NC)\n"
	@echo "======================================"
	@printf "$(GREEN)Сервисы:$(NC)\n"
	@echo "  • Vue 3 + Vite (сайт)"
	@echo "  • Node.js 24 + NestJS 12"
	@echo "  • Worker (очередь и расписание)"
	@echo "  • PostgreSQL 18.7"
	@echo "  • Redis 8.12"
	@echo "  • pgAdmin 4 (dev only)"
	@echo ""
	@printf "$(GREEN)Структура:$(NC)\n"
	@echo "  • api/docker/node.Dockerfile - образы для разработки и production"
	@echo "  • api/src/main.ts            - запуск приложения"
	@echo "  • api/src/worker.ts          - запуск worker"
	@echo "  • api/src/database/          - подключение к базе и миграции"
	@echo "  • web/                       - сайт на Vue"
	@echo "  • .env                       - единый файл настроек (NestJS + Docker)"
	@echo ""
	@printf "$(GREEN)Порты:$(NC)\n"
	@echo "  • $(WEB_PORT) - сайт (Vue)"
	@echo "  • $(APP_PORT) - NestJS напрямую (dev only)"
	@echo "  • $(DEBUG_PORT) - отладчик Node (dev only)"
	@echo "  • $(DB_FORWARD_PORT) - PostgreSQL (dev forwarded)"
	@echo "  • $(REDIS_FORWARD_PORT) - Redis (dev forwarded)"
	@echo "  • $(PGADMIN_PORT) - pgAdmin (dev only)"

validate: ## Проверить доступность сервисов по HTTP
	@printf "$(YELLOW)Проверка работы сервисов...$(NC)\n"
	@printf "Сайт (http://localhost:$(WEB_PORT)): "
	@curl -sf -o /dev/null -w "%{http_code}" http://localhost:$(WEB_PORT)/health \
		&& printf " $(GREEN)✓$(NC)\n" \
		|| printf " $(RED)✗$(NC)\n"
	@printf "API через сайт (http://localhost:$(WEB_PORT)/api/health/ready): "
	@curl -sf -o /dev/null -w "%{http_code}" http://localhost:$(WEB_PORT)/api/health/ready \
		&& printf " $(GREEN)✓$(NC)\n" \
		|| printf " $(RED)✗$(NC)\n"
	@printf "NestJS, база и Redis (http://localhost:$(APP_PORT)/health/ready): "
	@curl -sf -o /dev/null -w "%{http_code}" http://localhost:$(APP_PORT)/health/ready \
		&& printf " $(GREEN)✓$(NC)\n" \
		|| printf " $(RED)✗$(NC)\n"
	@printf "pgAdmin (http://localhost:$(PGADMIN_PORT)): "
	@curl -sf -o /dev/null -w "%{http_code}" http://localhost:$(PGADMIN_PORT)/misc/ping \
		&& printf " $(GREEN)✓$(NC)\n" \
		|| printf " $(RED)✗$(NC)\n"
	@echo ""
	@printf "$(YELLOW)Статус контейнеров:$(NC)\n"
	@$(COMPOSE) ps --format "table {{.Name}}\t{{.Status}}\t{{.Ports}}"

clean: ## Удалить контейнеры и тома
	$(COMPOSE) down -v
	@printf "$(RED)! Контейнеры и данные БД удалены$(NC)\n"

clean-all: ## Полная очистка (контейнеры, образы, тома)
	$(COMPOSE) down -v --rmi all
	@printf "$(GREEN)✓ Выполнена полная очистка$(NC)\n"

dev-reset: clean-all setup ## Сброс среды разработки
	@printf "$(GREEN)✓ Среда разработки сброшена и перезапущена!$(NC)\n"

clean-prod: ## Удалить prod контейнеры и тома
	$(COMPOSE_PROD) down -v
	@printf "$(RED)! Prod контейнеры и данные БД удалены$(NC)\n"

clean-all-prod: ## Полная очистка prod (контейнеры, образы, тома)
	$(COMPOSE_PROD) down -v --rmi all
	@printf "$(GREEN)✓ Выполнена полная очистка prod$(NC)\n"

prod-reset: clean-all-prod rebuild-prod up-prod ## Сброс prod среды
	@printf "$(GREEN)✓ Prod среда сброшена и перезапущена!$(NC)\n"

.DEFAULT_GOAL := help
