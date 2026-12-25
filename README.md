# NestJS Boilerplate (NestJS + TypeORM + Vue + PostgreSQL + Redis)

Универсальный boilerplate для проектов на **NestJS** и **Vue** с базой через **TypeORM**, очередью задач и расписанием в Docker-окружении.

## 🚀 Основные возможности

*   **Современный стек:**
    *   **Vue 3** — одностраничное приложение (SPA): Vite, Vue Router, Pinia, TypeScript, Vitest, ESLint и Prettier. Браузер видит один адрес, запросы `/api/**` передаются в NestJS.
    *   **Node.js 24 LTS** и **NestJS 12** — вся логика и база. Приложение само отвечает по HTTP.
    *   **Nginx 1.31** — только production: отдаёт готовые файлы сайта и передаёт `/api/**` в NestJS.
    *   **PostgreSQL 18.7** — основная база данных, структура меняется только миграциями.
    *   **Redis 8.12** — очередь задач BullMQ.
*   **Worker:** отдельный процесс для очереди и расписания, чтобы тяжёлые задачи не тормозили запросы.
*   **Разделение окружений:** **Development** (правки кода применяются сразу, pgAdmin, отладчик) и **Production** (multi-stage сборка, только рабочие зависимости, запуск не от root).
*   **Миграции отдельным шагом:** в production выполняются один раз перед запуском новой версии.
*   **Корректная остановка:** начатая задача доделывается, соединения закрываются.
*   **Инструменты разработки:** pgAdmin 4, отладчик Node, Makefile для всех операций.

## 🎯 Для каких проектов

| Что делаете | Что брать |
|---|---|
| Приложение за логином: админка, CRM, дашборд, личный кабинет | **`nestjs-starter-typeorm-vue` (этот)** |
| Сайт, который должны видеть поисковики: магазин, блог, лендинг | `nestjs-starter-typeorm-nuxt` |
| Сайт и личный кабинет в одном проекте | `nestjs-starter-typeorm-nuxt`, для кабинета `ssr: false` |
| Только API: мобильное приложение, бот, чужой фронтенд | `nestjs-starter-typeorm` |

Страницы здесь рисует браузер, а сервер отдаёт почти пустой HTML. Для приложения за логином это не важно, а для сайта из поиска это минус.

## 📂 Структура проекта

*   `api/` — NestJS: код, Dockerfile, миграции.
*   `web/` — Vue: страницы, Dockerfile, настройки Nginx.
*   `docker-compose.yml` — разработка.
*   `docker-compose.prod.yml` — production на сервере.
*   `docker-compose.prod.local.yml` — добавка для запуска production на своей машине.
*   `Makefile` — главный пульт управления проектом.

Это не готовое приложение: файлы копируются в новый проект.

## 🛠 Быстрый старт (Development)

1.  Создайте проекты NestJS и Vue — шаг 1 в [SETUP.md](SETUP.md).
2.  Скопируйте в папку проекта файлы boilerplate — шаг 2 в [SETUP.md](SETUP.md).
3.  Установите пакеты и добавьте команды — шаг 3 в [SETUP.md](SETUP.md).
4.  Настройте окружение и запустите:
    ```bash
    cp .env.example .env
    make setup
    ```

## 💻 Основные команды (Makefile)

*   `make up` / `make down` — запустить и остановить проект.
*   `make up-prod` — запустить production локально.
*   `make nest CMD="g resource users"` — выполнить команду Nest CLI.
*   `make npm-require PACKAGE=argon2` — установить пакет.
*   `make migration-generate NAME=AddUsers` — создать миграцию по изменениям в entity.
*   `make migrate` — выполнить миграции.
*   `make npm-web-require PACKAGE=@vueuse/core` — установить пакет для сайта.
*   `make test-web`, `make lint-web` — тесты и линтер сайта.
*   `make logs-web`, `make logs-app`, `make logs-worker` — логи.
*   `make shell` — войти в контейнер приложения.
*   `make validate` — проверить, что всё отвечает.
*   `make help` — все команды.

## 🔗 Доступы (Default)

*   **Сайт:** [http://localhost:3000](http://localhost:3000)
*   **NestJS напрямую:** [http://localhost:3001/health/ready](http://localhost:3001/health/ready)
*   **pgAdmin:** [http://localhost:8080](http://localhost:8080) — `admin@example.com` / `admin`
*   **PostgreSQL:** `localhost:5432` — `postgres` / `password`
*   **Redis:** `localhost:6379` — пароль `password`
*   **Отладчик Node:** `localhost:9229`

---
*Подробная инструкция по установке и настройке находится в [SETUP.md](SETUP.md).*
