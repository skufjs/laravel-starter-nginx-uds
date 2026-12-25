# ==============================================================================
# Все образы проекта: PHP-FPM + Nginx (Unix Socket), PHP 8.5
# ==============================================================================
# Context: корень проекта (.)
# Stages:
#   php-base         — общая база: PHP, расширения, Composer
#   development      — dev-среда: Xdebug, код монтируется с хоста
#   node             — PHP и Node.js: Vite в разработке и сборка фронтенда
#   vendor           — рабочие пакеты Composer
#   frontend-build   — собранные CSS и JS
#   production       — prod-образ: код, пакеты и CSS с JS внутри
#   ssr              — сервер SSR для Inertia (по желанию)
#   nginx-*          — Nginx для разработки и production
# ==============================================================================

FROM php:8.5.14-fpm-alpine3.25 AS php-base

# PIE — установщик расширений PHP
COPY --from=ghcr.io/php/pie:1.6.4-bin /pie /usr/bin/pie

# Расширения PHP. Пакеты для сборки удаляем в том же слое, чтобы образ был меньше
RUN set -eux; \
    apk add --no-cache \
      curl git unzip fcgi \
      icu-libs libzip libpng libjpeg-turbo freetype postgresql-libs; \
    apk add --no-cache --virtual .build-deps \
      $PHPIZE_DEPS linux-headers \
      icu-dev libzip-dev libpng-dev libjpeg-turbo-dev freetype-dev postgresql-dev; \
    docker-php-ext-configure gd --with-freetype --with-jpeg; \
    docker-php-ext-install -j"$(nproc)" \
      pdo_pgsql pgsql gd bcmath zip intl sockets pcntl; \
    pie install phpredis/phpredis; \
    apk del .build-deps; \
    rm -rf /tmp/* /root/.config/pie /root/.cache

COPY --from=composer:2.11.4 /usr/bin/composer /usr/bin/composer

# Настройки PHP-FPM: наш файл вместо стандартных
RUN cd /usr/local/etc/php-fpm.d && rm -f www.conf www.conf.default zz-docker.conf
COPY docker/php/www.conf /usr/local/etc/php-fpm.d/www.conf

# Папка сокета: общий том с Nginx
RUN mkdir -p /var/run/php && chown www-data:www-data /var/run/php

WORKDIR /var/www/laravel
RUN chown www-data:www-data /var/www/laravel

# По этому сигналу PHP-FPM доделывает начатые запросы
STOPSIGNAL SIGQUIT

# ==============================================================================
# Development образ: код и vendor приходят с хоста
# ==============================================================================
FROM php-base AS development

# Xdebug включается через XDEBUG_MODE в .env
RUN set -eux; \
    apk add --no-cache --virtual .xdebug-build-deps $PHPIZE_DEPS linux-headers; \
    pie install xdebug/xdebug; \
    apk del .xdebug-build-deps; \
    rm -rf /tmp/* /root/.config/pie /root/.cache

COPY docker/php/php.ini /usr/local/etc/php/conf.d/local.ini

USER www-data

CMD ["php-fpm", "-F"]

# ==============================================================================
# Node.js вместе с PHP: некоторые плагины Vite вызывают php artisan
# ==============================================================================
FROM node:24.24.0-alpine3.25 AS node-image

FROM php-base AS node

RUN apk add --no-cache libstdc++
COPY --from=node-image /usr/local/bin/node /usr/local/bin/node
COPY --from=node-image /usr/local/lib/node_modules /usr/local/lib/node_modules
RUN ln -s ../lib/node_modules/npm/bin/npm-cli.js /usr/local/bin/npm; \
    ln -s ../lib/node_modules/npm/bin/npx-cli.js /usr/local/bin/npx; \
    mkdir node_modules; \
    chown www-data:www-data node_modules

# Кеш npm: домашняя папка www-data доступна не во всех образах
ENV HOME=/tmp

USER www-data

CMD ["npm", "run", "dev"]

# ==============================================================================
# Зависимости отдельным слоем: он не пересобирается при правках кода
# ==============================================================================
FROM php-base AS vendor

COPY composer.json composer.lock ./
RUN composer install --no-dev --no-interaction --no-scripts --no-autoloader --no-progress

# ==============================================================================
# Сборка фронтенда. vendor нужен стилям Flux (Livewire) и пагинации,
# PHP — плагину Wayfinder (Inertia)
# ==============================================================================
FROM node AS frontend-build

USER root

COPY package.json package-lock.json* .npmrc* ./
RUN if [ -f package-lock.json ]; then npm ci; else npm install; fi

COPY --from=vendor /var/www/laravel/vendor ./vendor
COPY . ./

ARG VITE_APP_NAME=Laravel

# build:ssr есть в наборе Inertia: собирает и обычные файлы, и версию для сервера SSR
RUN set -eux; \
    mkdir -p bootstrap/cache storage/framework/cache/data storage/framework/sessions storage/framework/views storage/logs; \
    composer dump-autoload --no-dev --no-scripts; \
    if grep -q '"build:ssr"' package.json; then npm run build:ssr; else npm run build; fi

# ==============================================================================
# Production образ: код, пакеты и собранный фронтенд внутри
# ==============================================================================
FROM php-base AS production

COPY docker/php/php.prod.ini /usr/local/etc/php/conf.d/local.ini

COPY --from=vendor /var/www/laravel/vendor ./vendor
COPY . ./
COPY --from=frontend-build /var/www/laravel/public/build ./public/build

# Код принадлежит root, писать приложение может только в storage и bootstrap/cache
RUN set -eux; \
    mkdir -p \
      bootstrap/cache \
      storage/app/private storage/app/public storage/logs \
      storage/framework/cache/data storage/framework/sessions storage/framework/views; \
    composer dump-autoload --no-dev --classmap-authoritative --no-scripts; \
    php artisan package:discover --ansi; \
    ln -s /var/www/laravel/storage/app/public public/storage; \
    chown -R www-data:www-data storage bootstrap/cache

USER www-data

CMD ["php-fpm", "-F"]

# ==============================================================================
# SSR для Inertia: собирается, только если включён (COMPOSE_PROFILES=ssr)
# ==============================================================================
FROM frontend-build AS ssr-files

RUN npm prune --omit=dev

FROM node-image AS ssr

ENV NODE_ENV=production
WORKDIR /app

COPY --from=ssr-files /var/www/laravel/package.json ./
COPY --from=ssr-files /var/www/laravel/node_modules ./node_modules
COPY --from=ssr-files /var/www/laravel/bootstrap/ssr ./bootstrap/ssr

USER node

EXPOSE 13714

# Имя файла зависит от проекта: app.js или ssr.js
CMD ["sh", "-c", "for f in ssr.js app.js ssr.mjs app.mjs; do [ -f bootstrap/ssr/$f ] && exec node bootstrap/ssr/$f; done; echo 'Нет сборки SSR в bootstrap/ssr'; exit 1"]

# ==============================================================================
# Nginx. В разработке public/ монтируется с хоста, в production лежит внутри образа
# ==============================================================================
FROM nginx:1.31.11-alpine AS nginx-base

# Сокет PHP-FPM принадлежит группе www-data: даём Nginx доступ к ней
RUN set -eux; \
    addgroup -g 82 -S www-data 2>/dev/null || true; \
    addgroup nginx www-data

WORKDIR /var/www/laravel
COPY docker/nginx/conf.d/laravel.conf /etc/nginx/conf.d/default.conf

EXPOSE 80

FROM nginx-base AS nginx-development

FROM nginx-base AS nginx-production

COPY public ./public
COPY --from=frontend-build /var/www/laravel/public/build ./public/build
RUN ln -s /var/www/laravel/storage/app/public public/storage
