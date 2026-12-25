# ==========================================
# Laravel + PHP-FPM + Nginx (Unix Socket) (Boilerplate)
# ==========================================

.PHONY: \
	help check-files check-files-prod up up-prod down down-prod restart build build-prod rebuild \
	rebuild-prod logs logs-prod logs-app logs-app-prod logs-node logs-ssr-prod logs-nginx \
	logs-nginx-prod logs-queue logs-queue-prod logs-scheduler logs-scheduler-prod logs-migrate-prod \
	logs-postgres logs-postgres-prod logs-redis logs-redis-prod logs-pgadmin status status-prod shell \
	shell-prod shell-node shell-nginx shell-nginx-prod shell-queue shell-queue-prod shell-scheduler \
	shell-scheduler-prod shell-postgres shell-postgres-prod shell-redis shell-redis-prod setup key \
	composer-install composer-update composer-require composer artisan tinker npm-install npm-require \
	npm-build npm migrate migrate-status rollback fresh test test-coverage lint permissions info \
	validate clean clean-all dev-reset clean-prod clean-all-prod prod-reset

# Цвета для вывода
YELLOW=\033[0;33m
GREEN=\033[0;32m
RED=\033[0;31m
NC=\033[0m

# Переменные Compose
COMPOSE = docker compose -f docker-compose.yml
COMPOSE_PROD = docker compose --env-file .env.production -f docker-compose.prod.yml -f docker-compose.prod.local.yml

# Прочитать значение из env-файла: $(call env,ФАЙЛ,ПЕРЕМЕННАЯ,ПО УМОЛЧАНИЮ)
env = $(or $(shell grep '^$(2)=' $(1) 2>/dev/null | cut -d '=' -f 2- | tr -d '[:space:]'),$(3))

# Проверить адрес: $(call check,НАЗВАНИЕ,АДРЕС)
check = printf "$(1) ($(2)): "; curl -s -o /dev/null -w "%{http_code}" --fail $(2) && printf " $(GREEN)✓$(NC)\n" || printf " $(RED)✗$(NC)\n"

APP_PORT := $(call env,.env,APP_PORT,8050)
VITE_PORT := $(call env,.env,VITE_PORT,5173)
PGADMIN_PORT := $(call env,.env,PGADMIN_PORT,8080)
DB_FORWARD_PORT := $(call env,.env,DB_FORWARD_PORT,5432)
REDIS_FORWARD_PORT := $(call env,.env,REDIS_FORWARD_PORT,6379)
APP_PORT_PROD := $(call env,.env.production,APP_PORT,8050)

# Сервисы (имена сервисов из compose-файлов)
SERVER_SERVICE=laravel-nginx-uds
APP_SERVICE=laravel-php-nginx-uds
NODE_SERVICE=laravel-node-nginx-uds
SSR_SERVICE=laravel-ssr-nginx-uds
QUEUE_SERVICE=laravel-queue-nginx-uds
SCHEDULER_SERVICE=laravel-scheduler-nginx-uds
MIGRATE_SERVICE=laravel-migrate-nginx-uds
POSTGRES_SERVICE=laravel-postgres-nginx-uds
REDIS_SERVICE=laravel-redis-nginx-uds
PGADMIN_SERVICE=laravel-pgadmin-nginx-uds

help: ## Показать справку
	@printf "$(YELLOW)Laravel + PHP-FPM + Nginx (Unix Socket)$(NC)\n"
	@echo "======================================"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "$(GREEN)%-22s$(NC) %s\n", $$1, $$2}'

check-files: ## Проверить наличие всех необходимых файлов
	@test -f docker-compose.yml || (printf "$(RED)✗ docker-compose.yml не найден$(NC)\n" && exit 1)
	@test -f artisan || (printf "$(RED)✗ artisan не найден. Выполните шаг 1 из SETUP.md$(NC)\n" && exit 1)
	@test -f docker/Dockerfile || (printf "$(RED)✗ docker/Dockerfile не найден. Выполните шаг 2 из SETUP.md$(NC)\n" && exit 1)
	@test -f .env || (printf "$(RED)✗ .env не найден. Создайте его: cp .env.example .env$(NC)\n" && exit 1)
	@printf "$(GREEN)✓ Все файлы на месте$(NC)\n"

check-files-prod: ## Проверить наличие файлов для production
	@test -f docker-compose.prod.yml || (printf "$(RED)✗ docker-compose.prod.yml не найден$(NC)\n" && exit 1)
	@test -f docker-compose.prod.local.yml || (printf "$(RED)✗ docker-compose.prod.local.yml не найден$(NC)\n" && exit 1)
	@test -f docker/Dockerfile || (printf "$(RED)✗ docker/Dockerfile не найден$(NC)\n" && exit 1)
	@test -f .env.production || (printf "$(RED)✗ .env.production не найден. Создайте его: cp .env.production.example .env.production$(NC)\n" && exit 1)
	@printf "$(GREEN)✓ Все файлы на месте$(NC)\n"

up: check-files ## Запустить контейнеры (Dev)
	$(COMPOSE) up -d
	@printf "$(GREEN)✓ Проект запущен на http://localhost:$(APP_PORT)$(NC)\n"

up-prod: check-files-prod ## Собрать и запустить контейнеры (Prod)
	$(COMPOSE_PROD) up -d --build
	@printf "$(GREEN)✓ Проект (Prod) запущен на http://localhost:$(APP_PORT_PROD)$(NC)\n"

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

logs-app: ## Просмотр логов приложения
	$(COMPOSE) logs -f $(APP_SERVICE)

logs-app-prod: ## Просмотр логов приложения (Prod)
	$(COMPOSE_PROD) logs -f $(APP_SERVICE)

logs-node: ## Просмотр логов Node.js (Vite)
	$(COMPOSE) logs -f $(NODE_SERVICE)

logs-ssr-prod: ## Просмотр логов SSR для Inertia (Prod)
	$(COMPOSE_PROD) logs -f $(SSR_SERVICE)

logs-nginx: ## Просмотр логов Nginx
	$(COMPOSE) logs -f $(SERVER_SERVICE)

logs-nginx-prod: ## Просмотр логов Nginx (Prod)
	$(COMPOSE_PROD) logs -f $(SERVER_SERVICE)

logs-queue: ## Просмотр логов очереди
	$(COMPOSE) logs -f $(QUEUE_SERVICE)

logs-queue-prod: ## Просмотр логов очереди (Prod)
	$(COMPOSE_PROD) logs -f $(QUEUE_SERVICE)

logs-scheduler: ## Просмотр логов планировщика
	$(COMPOSE) logs -f $(SCHEDULER_SERVICE)

logs-scheduler-prod: ## Просмотр логов планировщика (Prod)
	$(COMPOSE_PROD) logs -f $(SCHEDULER_SERVICE)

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

shell: ## Войти в контейнер приложения
	$(COMPOSE) exec $(APP_SERVICE) sh

shell-prod: ## Войти в контейнер приложения (Prod)
	$(COMPOSE_PROD) exec $(APP_SERVICE) sh

shell-node: ## Войти в контейнер Node.js
	$(COMPOSE) exec $(NODE_SERVICE) sh

shell-nginx: ## Войти в контейнер Nginx
	$(COMPOSE) exec $(SERVER_SERVICE) sh

shell-nginx-prod: ## Войти в контейнер Nginx (Prod)
	$(COMPOSE_PROD) exec $(SERVER_SERVICE) sh

shell-queue: ## Войти в контейнер очереди
	$(COMPOSE) exec $(QUEUE_SERVICE) sh

shell-queue-prod: ## Войти в контейнер очереди (Prod)
	$(COMPOSE_PROD) exec $(QUEUE_SERVICE) sh

shell-scheduler: ## Войти в контейнер планировщика
	$(COMPOSE) exec $(SCHEDULER_SERVICE) sh

shell-scheduler-prod: ## Войти в контейнер планировщика (Prod)
	$(COMPOSE_PROD) exec $(SCHEDULER_SERVICE) sh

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
	$(COMPOSE) run --rm --no-deps $(APP_SERVICE) composer install
	@grep -qE '^APP_KEY=.+' .env || $(COMPOSE) run --rm --no-deps $(APP_SERVICE) php artisan key:generate
	$(COMPOSE) run --rm --no-deps $(NODE_SERVICE) npm install
	$(COMPOSE) up -d --wait
	$(COMPOSE) exec $(APP_SERVICE) php artisan storage:link --force
	@$(MAKE) migrate
	@printf "$(GREEN)✓ Проект готов: http://localhost:$(APP_PORT)$(NC)\n"

key: ## Напечатать новый APP_KEY для .env.production
	@$(COMPOSE) run --rm --no-deps $(APP_SERVICE) php artisan key:generate --show

# --- Команды Composer и Artisan ---

composer-install: ## Установить зависимости через Composer
	$(COMPOSE) exec $(APP_SERVICE) composer install

composer-update: ## Обновить зависимости через Composer
	$(COMPOSE) exec $(APP_SERVICE) composer update

composer-require: ## Установить пакет через Composer (make composer-require PACKAGE=vendor/package)
	$(COMPOSE) exec $(APP_SERVICE) composer require $(PACKAGE)

composer: ## Запустить команду composer (make composer CMD="outdated")
	$(COMPOSE) exec $(APP_SERVICE) composer $(CMD)

artisan: ## Запустить команду artisan (make artisan CMD="make:model Post -mc")
	$(COMPOSE) exec $(APP_SERVICE) php artisan $(CMD)

tinker: ## Запустить Laravel Tinker
	$(COMPOSE) exec $(APP_SERVICE) php artisan tinker

# --- Команды NPM ---

npm-install: ## Установить NPM зависимости
	$(COMPOSE) run --rm --no-deps $(NODE_SERVICE) npm install
	$(COMPOSE) restart $(NODE_SERVICE)

npm-require: ## Установить пакет для фронтенда (make npm-require PACKAGE=@vueuse/core)
	$(COMPOSE) exec $(NODE_SERVICE) npm install $(PACKAGE)

npm-build: ## Собрать фронтенд в public/build
	$(COMPOSE) exec $(NODE_SERVICE) npm run build

npm: ## Запустить команду npm (make npm CMD="outdated")
	$(COMPOSE) exec $(NODE_SERVICE) npm $(CMD)

# --- Миграции ---

migrate: ## Запустить миграции
	$(COMPOSE) exec $(APP_SERVICE) php artisan migrate

migrate-status: ## Показать, какие миграции выполнены
	$(COMPOSE) exec $(APP_SERVICE) php artisan migrate:status

rollback: ## Откатить миграции
	$(COMPOSE) exec $(APP_SERVICE) php artisan migrate:rollback

fresh: ## Пересоздать базу и запустить сиды
	$(COMPOSE) exec $(APP_SERVICE) php artisan migrate:fresh --seed

# --- Тесты ---

test: ## Запустить тесты Laravel (PHPUnit)
	$(COMPOSE) exec $(APP_SERVICE) php artisan test

test-coverage: ## Запустить тесты с покрытием кода
	$(COMPOSE) exec -e XDEBUG_MODE=coverage $(APP_SERVICE) php artisan test --coverage

lint: ## Проверить и исправить стиль кода Laravel (Pint)
	$(COMPOSE) exec $(APP_SERVICE) vendor/bin/pint

# --- Утилиты ---

permissions: ## Исправить права на storage и bootstrap/cache
	$(COMPOSE) exec -u root $(APP_SERVICE) chown -R www-data:www-data storage bootstrap/cache

info: ## Показать информацию о проекте
	@printf "$(YELLOW)Laravel + PHP-FPM + Nginx (Unix Socket)$(NC)\n"
	@echo "======================================"
	@printf "$(GREEN)Сервисы:$(NC)\n"
	@echo "  • Nginx"
	@echo "  • Laravel, PHP-FPM 8.5"
	@echo "  • Node.js 24, Vite (dev only)"
	@echo "  • Очередь и планировщик"
	@echo "  • PostgreSQL 18.7"
	@echo "  • Redis 8.12"
	@echo "  • pgAdmin 4 (dev only)"
	@echo ""
	@printf "$(GREEN)Структура:$(NC)\n"
	@echo "  • docker/   - образы и настройки сервисов"
	@echo "  • .env      - единый файл настроек (Laravel + Docker)"
	@echo ""
	@printf "$(GREEN)Порты:$(NC)\n"
	@echo "  • $(APP_PORT) - сайт"
	@echo "  • $(VITE_PORT) - Vite, HMR (dev only)"
	@echo "  • $(DB_FORWARD_PORT) - PostgreSQL (dev forwarded)"
	@echo "  • $(REDIS_FORWARD_PORT) - Redis (dev forwarded)"
	@echo "  • $(PGADMIN_PORT) - pgAdmin (dev only)"

validate: ## Проверить доступность сервисов по HTTP
	@printf "$(YELLOW)Проверка работы сервисов...$(NC)\n"
	@$(call check,Сайт,http://localhost:$(APP_PORT)/)
	@$(call check,Laravel,http://localhost:$(APP_PORT)/up)
	@$(call check,Vite,http://localhost:$(VITE_PORT)/@vite/client)
	@$(call check,pgAdmin,http://localhost:$(PGADMIN_PORT)/misc/ping)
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
