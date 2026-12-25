# Инструкция по работе с Laravel Boilerplate

Boilerplate для быстрого старта проекта на **Laravel + PHP-FPM + Nginx (Unix Socket) + PostgreSQL 18.7 + Redis 8.12**.

---

## Содержание

1. [Для каких приложений подходит](#для-каких-приложений-подходит)
2. [Структура проекта](#структура-проекта)
3. [Быстрый старт (Development)](#быстрый-старт-development)
4. [Работа с окружениями](#работа-с-окружениями)
5. [Фронтенд: Blade, Livewire, Inertia + Vue](#фронтенд-blade-livewire-inertia--vue)
6. [SSR для Inertia](#ssr-для-inertia)
7. [Очередь и расписание](#очередь-и-расписание)
8. [Команды Makefile](#команды-makefile)
9. [Тестирование](#тестирование)
10. [Production-деплой](#production-деплой)
11. [Архитектура Docker](#архитектура-docker)
12. [Конфигурация сервисов](#конфигурация-сервисов)
13. [Troubleshooting](#troubleshooting)

---

## Для каких приложений подходит

- **Сайты и приложения, где страницы отдаёт сам Laravel:** Blade, Livewire, Inertia + Vue.
- **Админки, CRM, личные кабинеты, SaaS.**
- **Публичные сайты:** Blade и Livewire поисковики видят сразу, для Inertia включите SSR.

Если API нужен ещё и мобильному приложению, берите `laravel-starter-nginx-uds-vue` или `laravel-starter-nginx-uds-nuxt`: там Laravel и сайт разделены.

---

## Структура проекта

```text
├── config/trustedproxy.php           # Доверие к прокси: https и адрес посетителя
├── docker/
│   ├── Dockerfile                    # Все образы: PHP, Node, SSR и Nginx
│   ├── nginx/conf.d/laravel.conf     # Настройки Nginx
│   └── php/                          # php.ini, php.prod.ini, www.conf (PHP-FPM)
├── docker-compose.yml                # Разработка
├── docker-compose.prod.yml           # Production (сервер, Dokploy)
├── docker-compose.prod.local.yml     # Добавка к prod: открытый порт на своей машине
├── .dockerignore                     # Что не попадает в образы
├── .env.example                      # Готовый .env для разработки
├── .env.docker                       # Docker-переменные, если .env в проекте уже есть
├── .env.production.example           # Пример production-переменных
├── Makefile                          # Все команды
└── README.md / SETUP.md              # Документация
```

---

## Быстрый старт (Development)

### Предварительные требования

- **Docker** и **Docker Compose** >= 2.24
- **PHP 8.3+** и **Composer** — только чтобы создать проект (шаг 1)
- **Make** и **Git**

### Шаг 1. Создание проекта Laravel

Выберите фронтенд и выполните одну из трёх команд:

```bash
# Blade: чистый Laravel
composer create-project laravel/laravel my-project

# Inertia + Vue: вход, регистрация и профиль уже готовы
composer create-project --stability=dev laravel/vue-starter-kit my-project dev-main

# Livewire + Flux: вход, регистрация и профиль уже готовы
composer create-project --stability=dev laravel/livewire-starter-kit my-project dev-main
```

Затем:

```bash
cd my-project
composer config platform.php 8.5.14
composer update
rm -rf database/database.sqlite node_modules
git init
```

- **`dev-main` обязательно:** без него Composer поставит старую версию набора, для Laravel 12.
- `composer config platform.php` и `composer update` подбирают пакеты под PHP из контейнера, даже если на компьютере другая версия.
- `rm` убирает SQLite (база здесь PostgreSQL) и пакеты npm, установленные для вашей системы: в контейнере они свои.

### Шаг 2. Копирование файлов boilerplate

Выполните в папке проекта:

```bash
rsync -a --exclude .git --exclude .gitignore --exclude .idea --exclude .claude --exclude .DS_Store \
  --exclude .env --exclude .env.production --exclude '/*.md' \
  ~/WorkSpace/boilerplates/laravel/laravel-starter-nginx-uds/ ./
```

Команда добавит новые файлы и заменит один файл Laravel — `.env.example`.

### Шаг 3. Настройка .env

```bash
cp .env.example .env
```

Файл один на всё: его читают и Laravel, и Docker Compose. Значения для разработки уже готовы. Если порт занят другим проектом, поменяйте его в начале файла.

### Шаг 4. Запуск

```bash
make setup
```

Эта команда:
1. соберёт образы и установит зависимости Composer и npm;
2. создаст `APP_KEY`, если его ещё нет;
3. запустит контейнеры и дождётся их готовности;
4. выполнит `storage:link` и миграции.

**Готово!** Проект доступен:
- **Сайт:** http://localhost:8050
- **pgAdmin:** http://localhost:8080

В наборах Inertia и Livewire после регистрации нужно подтвердить почту. В разработке письма не отправляются: ссылку ищите в конце `storage/logs/laravel.log`.

В pgAdmin при добавлении сервера укажите host `laravel-postgres-nginx-uds`, порт `5432`, а логин и пароль — из `.env`.

---

## Работа с окружениями

### Development

```bash
make up          # Запустить
make down        # Остановить
make logs        # Логи всех сервисов
```

- Код монтируется с хоста: правка PHP видна при следующем запросе, а правка CSS, JS и Vue — сразу, без перезагрузки страницы (HMR).
- Очередь и расписание тоже замечают правки сами.
- **Vite запускать не нужно:** он работает в контейнере `laravel-node-nginx-uds`. Порт 5173 нужен ему, сайт открывайте на 8050.
- `node_modules` живут в томе Docker, а не в папке проекта. Новый пакет ставьте через `make npm-require PACKAGE=...`. После `git pull` с новыми зависимостями выполните `make composer-install` и `make npm-install`.
- Чтобы редактор видел типы, выполните на хосте `npm install`.
- Порты Vite, PostgreSQL, Redis и pgAdmin открыты только для вашей машины.
- После правки `.env` выполните `make up`.

**Xdebug.** Поставьте в `.env` `XDEBUG_MODE=debug` и `XDEBUG_START=yes`, затем `make up`. В PhpStorm слушайте порт 9003 и сопоставьте папку проекта с `/var/www/laravel`.

### Production на своей машине

```bash
make down
cp .env.production.example .env.production
make key         # напечатает ключ: впишите его в APP_KEY
make up-prod
```

- Код и собранный фронтенд лежат внутри образа, пакетов для разработки в нём нет, процесс работает не от root.
- `make up-prod` сам пересобирает образы после правок кода.
- Миграции выполняет отдельный контейнер `laravel-migrate-nginx-uds` и завершается. Приложение ждёт его.
- Наружу открыт только порт сайта.
- Данные лежат в отдельных томах, с базой разработки они не смешиваются.
- Laravel видит только переменные, перечисленные в начале `docker-compose.prod.yml`. Нужна новая — допишите её туда.

---

## Фронтенд: Blade, Livewire, Inertia + Vue

### Blade

Страницы — в `resources/views/`, стили и скрипты — в `resources/css` и `resources/js`. Подключаются в шаблоне через `@vite(['resources/css/app.css', 'resources/js/app.js'])`.

### Livewire

В стартовом наборе Livewire и компоненты Flux уже установлены. В чистый проект Laravel Livewire добавляется одной командой:

```bash
make composer-require PACKAGE=livewire/livewire
make artisan CMD="make:livewire counter"
```

### Inertia + Vue

Маршруты и контроллеры — обычные, но вместо Blade контроллер возвращает страницу Vue:

```php
return Inertia::render('posts/Index', ['posts' => Post::latest()->get()]);
```

Страница — файл `resources/js/pages/posts/Index.vue`, данные приходят в `props`. API и `fetch` не нужны.

**Wayfinder** создаёт функции TypeScript для маршрутов Laravel, чтобы не писать адреса руками. Файлы появляются сами в `resources/js/routes` и `resources/js/actions`, в git они не попадают. Для этого в контейнере Node есть ещё и PHP.

### Переменные `VITE_*`

Vite вписывает их в код при сборке, и их видит любой посетитель: секреты в них не кладите. `VITE_APP_NAME` уже настроена. Новую для production добавьте в три места: `ARG` в стадии `frontend-build` файла `docker/Dockerfile`, `args` в `docker-compose.prod.yml` и значение в `.env.production`.

---

## SSR для Inertia

Без SSR страницы Inertia рисует браузер, и в исходном HTML их нет. Для кабинета и админки это не важно, а для публичных страниц, которые должны находить поисковики, включите SSR: HTML будет готовить отдельный сервер на Node. Blade и Livewire это не нужно.

1. В `config/inertia.php` удалите весь блок `'ssr' => [...]`. Тогда настройки SSR будут браться из `.env`.
2. Для разработки поставьте в `.env` `INERTIA_SSR_ENABLED=true` и выполните `make up`.
3. Для production уберите `#` перед двумя строками в `.env.production` и выполните `make up-prod`:

```dotenv
COMPOSE_PROFILES=ssr
INERTIA_SSR_ENABLED=true
```

Проверка: в исходном коде страницы (`curl -s http://localhost:8050/login`) есть её текст.

- **`window` и `localStorage`** на сервере нет: обращайтесь к ним в `onMounted`.
- **Если сервер SSR упал,** сайт продолжает работать: страницу нарисует браузер.
- Логи — `make logs-ssr-prod`, в разработке — `make logs-node`.

---

## Очередь и расписание

Очередь (`laravel-queue-nginx-uds`) и планировщик (`laravel-scheduler-nginx-uds`) — отдельные контейнеры с тем же образом, что и приложение. Запускать `queue:work` и `schedule:work` руками не нужно.

- **В production после ошибки** задача повторяется до трёх раз, на одну попытку даётся 50 секунд. Нужно больше — поднимите в `docker-compose.prod.yml` `--timeout` и `stop_grace_period` очереди и `retry_after` в `config/queue.php`. Порядок такой: `--timeout` меньше `retry_after`.
- **Не хватает одной очереди** — запустите несколько копий в Dokploy или через `docker compose up --scale`. Планировщик держите в одной копии.

---

## Команды Makefile

`make` или `make help` покажет весь список.

### Управление контейнерами

| Команда | Описание |
|---|---|
| `make setup` | Полная инициализация проекта с нуля |
| `make key` | Напечатать новый APP_KEY для .env.production |
| `make up` | Запустить контейнеры (Dev) |
| `make up-prod` | Собрать и запустить контейнеры (Prod) |
| `make down` | Остановить контейнеры |
| `make down-prod` | Остановить контейнеры (Prod) |
| `make restart` | Перезапустить контейнеры |
| `make build` | Собрать образы (Dev) |
| `make build-prod` | Собрать образы (Prod) |
| `make rebuild` | Пересобрать образы без кэша (Dev) |
| `make rebuild-prod` | Пересобрать prod образы без кэша |
| `make status` | Статус контейнеров |
| `make status-prod` | Статус контейнеров (Prod) |
| `make clean` | Удалить контейнеры и тома |
| `make clean-all` | Полная очистка (контейнеры, образы, тома) |
| `make clean-prod` | Удалить prod контейнеры и тома |
| `make clean-all-prod` | Полная очистка prod (контейнеры, образы, тома) |
| `make dev-reset` | Сброс среды разработки |
| `make prod-reset` | Сброс prod среды |

### Логи

| Команда | Описание |
|---|---|
| `make logs` | Показать логи всех сервисов |
| `make logs-prod` | Показать логи всех сервисов (Prod) |
| `make logs-app` | Просмотр логов приложения |
| `make logs-app-prod` | Просмотр логов приложения (Prod) |
| `make logs-node` | Просмотр логов Node.js (Vite) |
| `make logs-ssr-prod` | Просмотр логов SSR для Inertia (Prod) |
| `make logs-nginx` | Просмотр логов Nginx |
| `make logs-nginx-prod` | Просмотр логов Nginx (Prod) |
| `make logs-queue` | Просмотр логов очереди |
| `make logs-queue-prod` | Просмотр логов очереди (Prod) |
| `make logs-scheduler` | Просмотр логов планировщика |
| `make logs-scheduler-prod` | Просмотр логов планировщика (Prod) |
| `make logs-migrate-prod` | Просмотр логов миграций (Prod) |
| `make logs-postgres` | Просмотр логов PostgreSQL |
| `make logs-postgres-prod` | Просмотр логов PostgreSQL (Prod) |
| `make logs-redis` | Просмотр логов Redis |
| `make logs-redis-prod` | Просмотр логов Redis (Prod) |
| `make logs-pgadmin` | Просмотр логов pgAdmin |

### Shell-доступ

| Команда | Описание |
|---|---|
| `make shell` | Войти в контейнер приложения |
| `make shell-prod` | Войти в контейнер приложения (Prod) |
| `make shell-node` | Войти в контейнер Node.js |
| `make shell-nginx` | Войти в контейнер Nginx |
| `make shell-nginx-prod` | Войти в контейнер Nginx (Prod) |
| `make shell-queue` | Войти в контейнер очереди |
| `make shell-queue-prod` | Войти в контейнер очереди (Prod) |
| `make shell-scheduler` | Войти в контейнер планировщика |
| `make shell-scheduler-prod` | Войти в контейнер планировщика (Prod) |
| `make shell-postgres` | Подключиться к PostgreSQL CLI |
| `make shell-postgres-prod` | Подключиться к PostgreSQL CLI (Prod) |
| `make shell-redis` | Подключиться к Redis CLI |
| `make shell-redis-prod` | Подключиться к Redis CLI (Prod) |

### Laravel, фронтенд и миграции

| Команда | Описание |
|---|---|
| `make composer-install` | Установить зависимости через Composer |
| `make composer-update` | Обновить зависимости через Composer |
| `make composer-require` | Установить пакет через Composer (make composer-require PACKAGE=vendor/package) |
| `make composer` | Запустить команду composer (make composer CMD="outdated") |
| `make artisan` | Запустить команду artisan (make artisan CMD="make:model Post -mc") |
| `make tinker` | Запустить Laravel Tinker |
| `make npm-install` | Установить NPM зависимости |
| `make npm-require` | Установить пакет для фронтенда (make npm-require PACKAGE=@vueuse/core) |
| `make npm-build` | Собрать фронтенд в public/build |
| `make npm` | Запустить команду npm (make npm CMD="outdated") |
| `make migrate` | Запустить миграции |
| `make migrate-status` | Показать, какие миграции выполнены |
| `make rollback` | Откатить миграции |
| `make fresh` | Пересоздать базу и запустить сиды |
| `make test` | Запустить тесты Laravel (PHPUnit) |
| `make test-coverage` | Запустить тесты с покрытием кода |
| `make lint` | Проверить и исправить стиль кода Laravel (Pint) |
| `make permissions` | Исправить права на storage и bootstrap/cache |
| `make info` | Показать информацию о проекте |
| `make validate` | Проверить доступность сервисов по HTTP |

---

## Тестирование

```bash
make test           # папка tests/
make test-coverage
make lint           # стиль кода (Pint)
```

Тесты работают с SQLite в памяти (`phpunit.xml`), базу разработки они не трогают. В наборе Inertia есть ещё проверки для Vue: `make npm CMD="run check"` и `make npm CMD="run types:check"`.

---

## Production-деплой

Перед деплоем проверьте:
- `APP_KEY` создан для этого сервера и сохранён в надёжном месте: без него не расшифровать данные;
- `APP_URL` — настоящий адрес сайта с `https://`;
- `DB_PASSWORD` и `REDIS_PASSWORD` длинные и случайные. Пустые compose не примет;
- `MAIL_*` заполнены, если проект отправляет письма. Значение `log` письма не отправляет;
- `package-lock.json` добавлен в git: тогда на сервере соберутся те же версии пакетов;
- настроены резервные копии томов `postgres-data-prod` и `storage-app-prod` (загруженные файлы).

### Dokploy

1. Создайте сервис типа **Compose** и укажите файл `docker-compose.prod.yml`.
2. Перенесите значения из `.env.production` в **Environment**. `APP_PORT` не нужен: порты наружу не открываются.
3. В **Domains** выберите сервис `laravel-nginx-uds` и порт `80`. HTTPS и домен берёт на себя Traefik.
4. Если на сервере несколько проектов из этого boilerplate, включите **Isolated Deployments**: имена сервисов у них одинаковые.

Миграции запускаются при каждом деплое сами.

**Если миграция упала,** новая версия не запустится, а старая к этому моменту уже остановлена: сайт не работает до исправления. Посмотрите `make logs-migrate-prod` или логи в Dokploy, исправьте миграцию или верните прошлую версию кода и повторите деплой. Рискованную миграцию сначала проверяйте через `make up-prod`.

---

## Архитектура Docker

```text
                 ┌─────────────┐
                 │   Client    │
                 └──────┬──────┘
                        │ :8050
                 ┌──────▼──────┐
                 │    Nginx    │
                 └──────┬──────┘
                        │ Unix Socket
┌─────────────┐  ┌──────▼──────┐  кладёт задачи   ┌────────────┐
│     SSR     │◄─│   Laravel   │─────────────────►│ Redis 8.12 │
│  (Inertia,  │  │   PHP-FPM   │                  └─────┬──────┘
│ по желанию) │  └──────┬──────┘                        │ забирает
└─────────────┘         │                               │ задачи
                 ┌──────▼──────────┐              ┌─────▼──────┐
                 │ PostgreSQL 18.7 │◄─────────────│  очередь   │
                 └──────▲──────────┘              └────────────┘
                        │
              ┌─────────┴─────────┐
       ┌──────┴──────┐     ┌──────┴──────┐
       │   migrate   │     │ планировщик │
       └─────────────┘     └─────────────┘
      один раз перед
      запуском (prod)
```

В разработке рядом работает ещё контейнер Node с Vite.

---

## Конфигурация сервисов

- **Nginx** (`laravel-nginx-uds`). Отдаёт файлы из `public/` и `/storage`, остальные запросы передаёт в PHP-FPM.
- **Приложение** (`laravel-php-nginx-uds`). PHP-FPM. Число процессов и таймауты — в `docker/php/www.conf`.
- **Node** (`laravel-node-nginx-uds`). Только разработка: Vite. В production фронтенд собирается внутри образа.
- **SSR** (`laravel-ssr-nginx-uds`). Только production и только если включён.
- **Очередь и планировщик** (`laravel-queue-nginx-uds`, `laravel-scheduler-nginx-uds`). Если процесс упадёт, Docker перезапустит контейнер.
- **Миграции** (`laravel-migrate-nginx-uds`). Только production. Статус `Exited (0)` для него нормальный.
- **PostgreSQL.** Данные в томе `postgres-data`, в production — `postgres-data-prod`.
- **Redis.** Кеш, сессии и очередь. Сохраняет данные на диск.
- **pgAdmin.** Только разработка.

При запуске в production приложение выполняет `php artisan optimize`: запоминает настройки и маршруты, и запросы обрабатываются быстрее. Поэтому `env()` вызывайте только в файлах `config/`, а в остальном коде берите `config()`.

**Адрес для проверки:** `/up` — Laravel запущен.

---

## Troubleshooting

### Сайт не открывается
- `make status`, затем `make logs-nginx` и `make logs-app`.
- `port is already allocated` — порт занят. Поменяйте его в `.env`.
- Подробности ошибки Laravel — в `storage/logs/laravel.log`, в production — `make logs-app-prod`.

### Страница без стилей, или правки фронтенда не видны
- `make logs-node`. После установки пакетов — `make npm-install`.
- Остался файл `public/hot`, хотя Vite не работает: запустите `make up` или удалите файл.

### `php: not found` или `Error generating types` при сборке
Сборка идёт не в контейнере, а на компьютере без PHP. Выполните `make npm-build`.

### `password authentication failed`
PostgreSQL запоминает пароль при первом запуске. Если поменяли `DB_PASSWORD` позже, верните прежний или удалите данные: `make clean`, затем `make setup`.

### `NOAUTH Authentication required`
Пароль Redis в `.env` поменялся, а контейнер остался старый: `make up`.

### Задачи не выполняются
`make logs-queue`. В production очередь помнит старый код до перезапуска, при деплое она перезапускается сама.

### `relation "..." does not exist`
Миграции не выполнены: `make migrate`.

### Нет прав на запись в `storage`
`make permissions`.

### Загрузка файла отдаёт 413
Запрос больше 20 МБ. Поднимите предел в `php.ini` и `php.prod.ini` (`upload_max_filesize`, `post_max_size`), в `docker/nginx/conf.d/laravel.conf` (`client_max_body_size`).
