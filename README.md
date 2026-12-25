# Laravel Boilerplate (PHP-FPM + Nginx (Unix Socket) + PostgreSQL + Redis)

Универсальный boilerplate для проектов, где **Laravel** сам отдаёт страницы: **Blade, Livewire или Inertia + Vue**. Всё работает в Docker.

## 🚀 Основные возможности

*   **Современный стек:**
    *   **Laravel 13** на **PHP 8.5** — PHP-FPM и Nginx, связаны через Unix Socket.
    *   **Node.js 24 и Vite** — правки фронтенда сразу видны в браузере (HMR).
    *   **PostgreSQL 18.7** — основная база данных.
    *   **Redis 8.12** — кеш, сессии и очередь.
*   **Любой фронтенд Laravel:** Blade, Livewire с Flux, Inertia + Vue. Официальные стартовые наборы собираются без доработок.
*   **SSR для Inertia** — по желанию: отдельный контейнер, чтобы страницы видели поисковики.
*   **Очередь и планировщик** — отдельные контейнеры.
*   **Разделение окружений:** **Development** (правки видны сразу, pgAdmin, Xdebug) и **Production** (multi-stage сборка, только рабочие зависимости, запуск не от root).
*   **Миграции отдельным шагом:** в production выполняются один раз перед запуском новой версии.
*   **Загруженные файлы не пропадают** при деплое: они лежат в отдельном томе.

## 🎯 Для каких проектов

| Что делаете | Что брать |
|---|---|
| Сайт или приложение без мобильного клиента | **`laravel-starter-nginx-uds` (этот)** |
| API нужен ещё и мобильному приложению или боту | `laravel-starter-nginx-uds-vue` |
| То же, но сайт должны находить поисковики | `laravel-starter-nginx-uds-nuxt` |

Каким будет фронтенд, решаете при создании проекта:

| Фронтенд | Кому подходит |
|---|---|
| **Blade** | Простые сайты и админки, где мало интерактивного |
| **Livewire** | Интерактивные страницы на PHP, почти без JavaScript |
| **Inertia + Vue** | Интерфейс на Vue, а маршруты и контроллеры — обычные, Laravel |

## 📂 Структура проекта

*   `docker/` — Dockerfile и настройки сервисов.
*   `docker-compose.yml` — разработка.
*   `docker-compose.prod.yml` — production на сервере.
*   `docker-compose.prod.local.yml` — добавка для запуска production на своей машине.
*   `Makefile` — главный пульт управления проектом.

Это не готовое приложение: файлы копируются в новый проект.

## 🛠 Быстрый старт (Development)

1.  Создайте проект Laravel — шаг 1 в [SETUP.md](SETUP.md).
2.  Скопируйте в папку проекта файлы boilerplate — шаг 2 в [SETUP.md](SETUP.md).
3.  Настройте окружение и запустите:
    ```bash
    cp .env.example .env
    make setup
    ```

## 💻 Основные команды (Makefile)

*   `make up` / `make down` — запустить и остановить проект.
*   `make up-prod` — запустить production локально.
*   `make artisan CMD="make:model Post -mc"` — выполнить команду artisan.
*   `make migrate` — выполнить миграции.
*   `make composer-require PACKAGE=vendor/package` — установить пакет Laravel.
*   `make npm-require PACKAGE=@vueuse/core` — установить пакет для фронтенда.
*   `make test`, `make lint` — тесты и стиль кода.
*   `make logs-app`, `make logs-node`, `make logs-queue` — логи.
*   `make shell` — войти в контейнер приложения.
*   `make validate` — проверить, что всё отвечает.
*   `make help` — все команды.

## 🔗 Доступы (Default)

*   **Сайт:** [http://localhost:8050](http://localhost:8050)
*   **pgAdmin:** [http://localhost:8080](http://localhost:8080) — `admin@example.com` / `admin`
*   **PostgreSQL:** `localhost:5432` — `postgres` / `password`
*   **Redis:** `localhost:6379` — пароль `password`

---
*Подробная инструкция по установке и настройке находится в [SETUP.md](SETUP.md).*
