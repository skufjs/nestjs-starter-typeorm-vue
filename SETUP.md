# Инструкция по работе с NestJS Boilerplate

Boilerplate для быстрого старта проекта на **Vue 3 + NestJS 12 + TypeORM + PostgreSQL 18.7 + Redis 8.12**.

---

## Содержание

1. [Для каких приложений подходит](#для-каких-приложений-подходит)
2. [Структура проекта](#структура-проекта)
3. [Быстрый старт (Development)](#быстрый-старт-development)
4. [Работа с окружениями](#работа-с-окружениями)
5. [Сайт на Vue](#сайт-на-vue)
6. [Миграции](#миграции)
7. [Очередь и расписание](#очередь-и-расписание)
8. [Команды Makefile](#команды-makefile)
9. [Тестирование](#тестирование)
10. [Production-деплой](#production-деплой)
11. [Архитектура Docker](#архитектура-docker)
12. [Конфигурация сервисов](#конфигурация-сервисов)
13. [Отличия от варианта без Vue](#отличия-от-варианта-без-vue)
14. [Замены: Fastify, MySQL, без worker](#замены-fastify-mysql-без-worker)
15. [Troubleshooting](#troubleshooting)

---

## Для каких приложений подходит

- **Приложения за логином:** админка, CRM, дашборд, личный кабинет.
- **Проекты с фоновой работой:** письма, отчёты, обработка файлов, задачи по расписанию.
- **Проекты с реляционной базой,** где структура данных описана классами (entity).

Не подходит для сайта, который должны находить поисковики: страницы рисует браузер, и в исходном HTML их нет. Для него берите `nestjs-starter-typeorm-nuxt`. Если сайт не нужен, берите `nestjs-starter-typeorm`.

Сайт только показывает страницы, вся логика и база — в NestJS.

---

## Структура проекта

```text
├── api/                              # NestJS, свой package.json
│   ├── docker/node.Dockerfile        # Образы для разработки и production
│   ├── src/                          # Каркас приложения (ниже)
│   └── tsconfig.json, tsconfig.worker.json
├── web/                              # Vue, свой package.json
│   ├── docker/node.Dockerfile        # Образ для разработки
│   ├── docker/nginx.Dockerfile       # Образ для production
│   ├── docker/nginx/templates/       # Настройки Nginx
│   ├── src/views/HomeView.vue        # Страница: показывает ответ API
│   ├── src/router/index.ts           # Адреса страниц
│   └── vite.config.ts                # Сборка и передача /api/** в разработке
├── docker-compose.yml                # Разработка
├── docker-compose.prod.yml           # Production (сервер, Dokploy)
├── docker-compose.prod.local.yml     # Добавка к prod: открытый порт на своей машине
├── .env.example                      # Готовый .env для разработки
├── .env.docker                       # Docker-переменные, если .env в проекте уже есть
├── .env.production.example           # Пример production-переменных
├── Makefile                          # Все команды
└── README.md / SETUP.md              # Документация
```

`api/` и `web/` независимы: у каждой папки свои зависимости и свой образ.

```text
api/src/
├── config/env.ts                 # Проверка переменных окружения
├── core/core.module.ts           # Общее для приложения и worker
├── database/
│   ├── database.options.ts       # Подключение к базе
│   ├── data-source.ts            # Для команд миграций
│   └── migrations/               # Миграции (появится с первой)
├── health/                       # /health/live и /health/ready
├── app.module.ts, main.ts        # Приложение: HTTP
└── worker.module.ts, worker.ts   # Worker: очередь и расписание
```

---

## Быстрый старт (Development)

### Предварительные требования

- **Docker** и **Docker Compose** >= 2.24
- **Node.js 24** и **npm** — только чтобы создать проект (шаги 1 и 3)
- **Make** и **Git**

### Шаг 1. Создание проектов NestJS и Vue

```bash
mkdir my-project
cd my-project
npx @nestjs/cli@latest new api --package-manager npm --no-observe --skip-skills --skip-git
npm create vue@latest web -- --ts --router --pinia --vitest --eslint --prettier --bare
(cd web && npm install)
git init
```

- `--no-observe` — без встроенной телеметрии `@nestjs/observe`: она отправляет данные в платный внешний сервис.
- `--skip-skills` — без набора скиллов для ИИ-агентов. Если они нужны, уберите флаг.
- `--skip-git` — чтобы репозиторий был один, в корне проекта.
- Флаги `create vue`: TypeScript, Vue Router, Pinia, Vitest, ESLint и Prettier. `--bare` — без страниц-примеров.
- `npm install` в `web/` создаёт `package-lock.json`: без него образ не соберётся.

### Шаг 2. Копирование файлов boilerplate

Выполните в папке проекта:

```bash
rsync -a --exclude .git --exclude .idea --exclude .DS_Store --exclude /README.md --exclude /SETUP.md \
  ~/WorkSpace/boilerplates/nestjs/nestjs-starter-typeorm-vue/ ./
```

Команда добавит новые файлы и заменит четыре файла, созданных Nest: `src/main.ts`, `src/app.module.ts`, `tsconfig.json` и `.gitignore`, и четыре, созданных Vue: `vite.config.ts`, `src/App.vue`, `src/router/index.ts` и `src/__tests__/App.spec.ts`. Копируйте сразу после шага 1, пока своего кода в проекте нет.

### Шаг 3. Установка пакетов и команд

Все пакеты — для `api/`. В `web/` ничего добавлять не нужно.

```bash
cd api
npm install @nestjs/config @nestjs/typeorm typeorm pg @nestjs/bullmq bullmq ioredis @nestjs/schedule @nestjs/terminus zod
```

| Пакет | Зачем |
|---|---|
| `@nestjs/config`, `zod` | настройки из `.env` и их проверка при запуске |
| `@nestjs/typeorm`, `typeorm`, `pg` | работа с PostgreSQL |
| `@nestjs/bullmq`, `bullmq`, `ioredis` | очередь задач в Redis |
| `@nestjs/schedule` | задачи по расписанию |
| `@nestjs/terminus` | проверка состояния приложения |

Там же, в `api/`, добавьте команды в `package.json` и вернитесь в корень:

```bash
npm pkg set \
  "scripts.start:docker=nest start --watch --no-shell --debug 0.0.0.0:9229" \
  "scripts.worker:docker=nest start --watch --no-shell --path tsconfig.worker.json --entryFile worker" \
  "scripts.migration:build=rm -rf dist/database/migrations && tsc -p tsconfig.build.json --incremental false" \
  "scripts.migration:generate=typeorm migration:generate --pretty -d dist/database/data-source.js" \
  "scripts.migration:create=typeorm migration:create" \
  "scripts.migration:run=typeorm migration:run -d dist/database/data-source.js" \
  "scripts.migration:revert=typeorm migration:revert -d dist/database/data-source.js" \
  "scripts.migration:show=typeorm migration:show -d dist/database/data-source.js" \
  "scripts.schema:drop=typeorm schema:drop -d dist/database/data-source.js"
cd ..
```

`--no-shell` обязателен: без него Nest CLI ищет старый процесс командой `ps`, которой в slim-образе нет. Старое приложение осталось бы работать, и правки кода не применялись бы.

### Шаг 4. Файлы проекта

Они уже скопированы на шаге 2, создавать ничего не нужно. Что для чего:

| Файл | Зачем | Меняете ли вы его |
|---|---|---|
| `api/src/main.ts` | запуск приложения | редко |
| `api/src/app.module.ts` | главный модуль приложения | да: подключаете сюда свои модули |
| `api/src/worker.ts` | запуск worker | нет |
| `api/src/worker.module.ts` | главный модуль worker | да: обработчики очереди и расписание |
| `api/src/core/core.module.ts` | общее для приложения и worker: настройки, база, очередь | редко |
| `api/src/config/env.ts` | список переменных `.env` с проверкой при запуске | да: когда добавляете переменную |
| `api/src/database/database.options.ts` | подключение к базе | нет |
| `api/src/database/data-source.ts` | то же подключение для команд миграций | нет |
| `api/src/health/health.controller.ts` | `/health/live` — процесс жив, `/health/ready` — база и Redis отвечают. Аналог `/up` в Laravel | редко |
| `api/src/health/health.module.ts` | подключает проверку состояния | нет |
| `api/tsconfig.json` | настройки TypeScript от Nest и `watchOptions`: с ними правки заметны и тогда, когда Docker на Mac не передаёт событие об изменении файла | редко |
| `api/tsconfig.worker.json` | отдельная сборка worker в разработке | нет |
| `web/vite.config.ts` | настройки сборки. В разработке передаёт `/api/**` в NestJS | редко |
| `web/src/App.vue` | обёртка всех страниц | да |
| `web/src/router/index.ts` | адреса страниц | да |
| `web/src/views/HomeView.vue` | пример страницы: показывает ответ `/health/ready` | да: замените своей |
| `web/src/__tests__/App.spec.ts` | тест этой страницы | да |
| `web/docker/nginx/templates/default.conf.template` | Nginx в production: файлы сайта и передача `/api/**` | редко |

### Шаг 5. Настройка .env

```bash
cp .env.example .env
```

Значения для разработки уже готовы. Если порт занят другим проектом, поменяйте его в разделе «Порты Docker».

### Шаг 6. Запуск

```bash
make setup
```

Эта команда:
1. соберёт образ и установит в него зависимости;
2. запустит контейнеры и дождётся их готовности;
3. выполнит миграции.

**Готово!** Проект доступен:
- **Сайт:** http://localhost:3000
- **API через сайт:** http://localhost:3000/api/health/ready
- **NestJS напрямую:** http://localhost:3001/health/ready
- **pgAdmin:** http://localhost:8080

В pgAdmin при добавлении сервера укажите host `nestjs-postgres-typeorm-vue`, порт `5432`, а логин и пароль — из `.env`.

---

## Работа с окружениями

### Development

```bash
make up          # Запустить
make down        # Остановить
make logs        # Логи всех сервисов
```

- Код монтируется с хоста. После сохранения файла в `api/` приложение и worker пересобираются и перезапускаются сами. Правка в `web/` появляется в браузере без перезагрузки страницы (HMR).
- `node_modules` живут в томе Docker, а не в папке проекта. Новый пакет ставьте через `make npm-require PACKAGE=...` (в `api/`) или `make npm-web-require PACKAGE=...` (в `web/`). После `git pull` с новыми зависимостями выполните `make npm-install`.
- Чтобы редактор видел типы, выполните на хосте `npm install` в `api/` и в `web/`.
- Порты PostgreSQL, Redis, pgAdmin и отладчика открыты только для вашей машины.
- После правки `.env` выполните `make up`: контейнеры пересоздадутся с новыми значениями.

**Отладчик.** Приложение запущено с отладчиком на порту 9229. В PhpStorm или WebStorm: Run → Edit Configurations → Attach to Node.js/Chrome, порт 9229.

### Production на своей машине

```bash
cp .env.production.example .env.production
make up-prod
```

- Код собран внутрь образа, лишних пакетов в нём нет, процесс работает не от root.
- Миграции выполняет отдельный контейнер `nestjs-migrate-typeorm-vue` и завершается. Приложение ждёт его.
- Наружу открыт только порт сайта. NestJS доступен лишь через него.
- Данные лежат в отдельных томах, с базой разработки они не смешиваются.
- Имена сервисов и порт общие с разработкой, поэтому сначала выполните `make down`.

---

## Сайт на Vue

Браузер знает один адрес — сайта. Запрос на `/api/users` передаётся в NestJS по внутренней сети Docker, уже без `/api`:

```text
разработка:  браузер → http://localhost:3000/api/users → Vite  → http://nestjs-app-typeorm-vue:3000/users
production:  браузер → https://example.com/api/users   → Nginx → http://nestjs-app-typeorm-vue:3000/users
```

- **CORS не нужен,** cookie работают: для браузера всё это один сайт.
- **В контроллерах NestJS `/api` не пишите:** `@Controller('users')`, а в Vue — `fetch('/api/users')`.
- **Адрес NestJS** задаёт переменная `API_URL`. Она читается при запуске, поэтому поменять адрес можно без пересборки образа.
- **Загрузка файлов** в production — до 20 МБ. Предел задаёт `client_max_body_size` в настройках Nginx.

**Переменные `VITE_*`** — другое дело: Vite вписывает их в код при сборке, и их видит любой посетитель. Секреты в них не кладите. Для адреса API они не нужны.

| Laravel | Здесь |
|---|---|
| Blade, Inertia | страницы в `web/src/views/` |
| `routes/web.php` | `web/src/router/index.ts` |
| `routes/api.php` | контроллеры NestJS в `api/src/` |
| `npm run dev` (Vite) | ничего запускать не нужно: сайт в контейнере `nestjs-web-typeorm-vue` |
| `npm run build` | выполняется при сборке production-образа |

---

## Миграции

Таблицы меняют только миграции. Автоматическая подгонка схемы (`synchronize`) выключена: на рабочей базе она может удалить данные.

1. Опишите или измените entity и подключите её через `TypeOrmModule.forFeature([...])`.
2. Создайте миграцию по разнице между entity и базой:
   ```bash
   make migration-generate NAME=AddUsers
   ```
3. Прочитайте файл в `api/src/database/migrations/`. Переименование колонки TypeORM часто оформляет как удаление и создание новой, и данные в ней пропадут.
4. Выполните: `make migrate`.

| Laravel | Здесь |
|---|---|
| `php artisan make:migration` | `make migration-create NAME=...` |
| — | `make migration-generate NAME=...` |
| `php artisan migrate` | `make migrate` |
| `php artisan migrate:status` | `make migrate-status` |
| `php artisan migrate:rollback` | `make rollback` (откатывает одну миграцию) |
| `php artisan migrate:fresh` | `make fresh` |

Файл entity должен называться `*.entity.ts`: по этому имени его находят команды миграций.

---

## Очередь и расписание

**Приложение и worker — один образ, два процесса.** Приложение отвечает на запросы и кладёт задачи в очередь. Worker выполняет их и следит за расписанием. Тяжёлая задача не тормозит запросы.

Планировщик отдельно не нужен. В Laravel `queue:work` и `schedule:work` — два процесса, потому что PHP обычно живёт один запрос. Node работает постоянно, и одного worker хватает на оба дела.

**Положить задачу в очередь** (модуль приложения):

```ts
// в imports модуля: BullModule.registerQueue({ name: 'default' })
constructor(@InjectQueue('default') private readonly queue: Queue) {}

await this.queue.add('welcome-email', { userId: user.id });
```

**Выполнить её** (провайдер в `WorkerModule`, там же нужен `BullModule.registerQueue({ name: 'default' })`):

```ts
@Processor('default')
export class DefaultProcessor extends WorkerHost {
  async process(job: Job) {
    // работа
  }
}
```

**Расписание** (тоже провайдер в `WorkerModule`):

```ts
@Cron(CronExpression.EVERY_DAY_AT_3AM)
async cleanUp() {}
```

Правила:
- **`@Processor` и `@Cron` подключайте только в `WorkerModule`.** В `AppModule` обработчик начнёт выполнять задачи внутри приложения.
- **Несколько копий worker.** Очередь раздаст им задачи по одной, а `@Cron` сработает в каждой копии. Тогда добавьте `@OnOneInstance()` из `@nestjs/locks`.
- **Задача может выполниться дважды,** например после сбоя. Пишите обработчик так, чтобы повтор не вредил.
- **При ошибке** задача повторяется до трёх раз. Настройка — `defaultJobOptions` в `core.module.ts`.
- **Время расписания — UTC.** Свой пояс: `@Cron('0 9 * * *', { timeZone: 'America/Moncton' })`.

---

## Команды Makefile

`make` или `make help` покажет весь список.

### Управление контейнерами

| Команда | Описание |
|---|---|
| `make setup` | Полная инициализация проекта с нуля |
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
| `make dev-reset` | Сброс среды разработки |
| `make clean-prod` | Удалить prod контейнеры и тома |
| `make clean-all-prod` | Полная очистка prod (контейнеры, образы, тома) |
| `make prod-reset` | Сброс prod среды |

### Логи

| Команда | Описание |
|---|---|
| `make logs` | Показать логи всех сервисов |
| `make logs-prod` | Показать логи всех сервисов (Prod) |
| `make logs-web` | Просмотр логов сайта (Vue) |
| `make logs-web-prod` | Просмотр логов сайта (Prod) |
| `make logs-app` | Просмотр логов приложения |
| `make logs-app-prod` | Просмотр логов приложения (Prod) |
| `make logs-worker` | Просмотр логов Worker |
| `make logs-worker-prod` | Просмотр логов Worker (Prod) |
| `make logs-migrate-prod` | Просмотр логов миграций (Prod) |
| `make logs-postgres` | Просмотр логов PostgreSQL |
| `make logs-postgres-prod` | Просмотр логов PostgreSQL (Prod) |
| `make logs-redis` | Просмотр логов Redis |
| `make logs-redis-prod` | Просмотр логов Redis (Prod) |
| `make logs-pgadmin` | Просмотр логов pgAdmin |

### Shell-доступ

| Команда | Описание |
|---|---|
| `make shell-web` | Войти в контейнер сайта (Vue) |
| `make shell-web-prod` | Войти в контейнер сайта (Prod) |
| `make shell` | Войти в контейнер приложения |
| `make shell-prod` | Войти в контейнер приложения (Prod) |
| `make shell-worker` | Войти в контейнер Worker |
| `make shell-worker-prod` | Войти в контейнер Worker (Prod) |
| `make shell-postgres` | Подключиться к PostgreSQL CLI |
| `make shell-postgres-prod` | Подключиться к PostgreSQL CLI (Prod) |
| `make shell-redis` | Подключиться к Redis CLI |
| `make shell-redis-prod` | Подключиться к Redis CLI (Prod) |

### NestJS, Vue, пакеты и миграции

| Команда | Описание |
|---|---|
| `make npm-install` | Установить NPM зависимости (api и web) |
| `make npm-require` | Установить пакет в api (make npm-require PACKAGE=argon2) |
| `make npm` | Запустить команду npm в api (make npm CMD="outdated") |
| `make npm-web-require` | Установить пакет в web (make npm-web-require PACKAGE=@vueuse/core) |
| `make npm-web` | Запустить команду npm в web (make npm-web CMD="outdated") |
| `make nest` | Запустить Nest CLI (make nest CMD="g resource users") |
| `make migrate` | Запустить миграции |
| `make migrate-status` | Показать, какие миграции выполнены |
| `make migration-generate` | Создать миграцию по изменениям в entity (make migration-generate NAME=AddUsers) |
| `make migration-create` | Создать пустую миграцию (make migration-create NAME=FillRoles) |
| `make rollback` | Откатить последнюю миграцию |
| `make fresh` | Удалить все таблицы и выполнить миграции заново |
| `make test` | Запустить unit-тесты (Vitest) |
| `make test-e2e` | Запустить e2e-тесты |
| `make test-coverage` | Запустить тесты с покрытием кода |
| `make lint` | Проверить код линтером |
| `make test-web` | Запустить тесты сайта (Vitest) |
| `make lint-web` | Проверить и исправить код сайта линтером |
| `make info` | Показать информацию о проекте |
| `make validate` | Проверить доступность сервисов по HTTP |

---

## Тестирование

```bash
make test          # unit-тесты, файлы *.spec.ts рядом с кодом
make test-e2e      # тесты через HTTP, папка api/test/
make test-coverage
make test-web      # тесты сайта, папки web/src/**/__tests__/
```

Первые три команды проверяют `api/`.

E2e-тесты работают с базой разработки. Если тест пишет в базу, заведите для тестов отдельную.

---

## Production-деплой

Перед деплоем проверьте:
- `DB_PASSWORD` и `REDIS_PASSWORD` длинные и случайные. Пустые compose не примет;
- `stop_grace_period` у worker больше самой долгой задачи. Сейчас это 60 секунд;
- настроены резервные копии тома `postgres-data-prod`.

### Dokploy

1. Создайте сервис типа **Compose** и укажите файл `docker-compose.prod.yml`.
2. Перенесите значения из `.env.production` в **Environment**. `WEB_PORT` не нужен: порты наружу не открываются.
3. В **Domains** выберите сервис `nestjs-web-typeorm-vue` и порт `80`. NestJS отдельный домен не нужен: запросы к нему идут через сайт, на `/api/...`. HTTPS и домен берёт на себя Traefik.
4. Если на сервере несколько проектов из этого boilerplate, включите **Isolated Deployments**: имена сервисов у них одинаковые.

Миграции запускаются при каждом деплое сами.

**Если миграция упала,** новая версия не запустится, а старая к этому моменту уже остановлена: сайт не работает до исправления. Каждая миграция идёт в транзакции, поэтому упавшая не оставляет половину изменений. Посмотрите `make logs-migrate-prod` или логи в Dokploy, исправьте миграцию или верните прошлую версию кода и повторите деплой. Рискованную миграцию сначала проверяйте через `make up-prod`.

---

## Архитектура Docker

```text
                 ┌─────────────┐
                 │   Client    │
                 └──────┬──────┘
                        │ :3000
                 ┌──────▼──────┐
                 │  web, Vue   │  Vite, в prod — Nginx
                 └──────┬──────┘
                        │ /api/** → :3000, внутренняя сеть
                 ┌──────▼──────┐  кладёт задачи   ┌────────────┐
                 │     app     │─────────────────►│ Redis 8.12 │
                 │ NestJS HTTP │                  └─────┬──────┘
                 └──────┬──────┘                        │ забирает
                        │                               │ задачи
                 ┌──────▼──────────┐              ┌─────▼──────┐
                 │ PostgreSQL 18.7 │◄─────────────│   worker   │
                 └──────▲──────────┘              │  + cron    │
                        │                         └────────────┘
                 ┌──────┴──────┐
                 │   migrate   │  один раз перед запуском (prod)
                 └─────────────┘
```

Файлы сайта в production отдаёт Nginx, на запросы к API отвечает сам Node. В разработке NestJS открыт ещё и напрямую, на порту 3001.

---

## Конфигурация сервисов

- **Сайт** (`nestjs-web-typeorm-vue`). В разработке это Vite, в production — Nginx с готовыми файлами: Node там не нужен. Проверка готовности API не касается: если он недоступен, сайт работает и показывает ошибку.
- **Приложение** (`nestjs-app-typeorm-vue`). Готовность проверяется по `/health/ready`.
- **Worker** (`nestjs-worker-typeorm-vue`). HTTP у него нет, поэтому нет и проверки: если процесс упадёт, Docker перезапустит контейнер.
- **Миграции** (`nestjs-migrate-typeorm-vue`). Только production. Статус `Exited (0)` для него нормальный.
- **PostgreSQL.** Данные в томе `postgres-data`, в production — `postgres-data-prod`.
- **Redis.** Сохраняет данные на диск. Режим `noeviction`: если память кончится, Redis откажет в записи, но не выбросит задачи.
- **pgAdmin.** Только разработка.

Остановка: `init: true` и запуск через `node` доводят сигнал Docker до приложения, а `enableShutdownHooks()` закрывает соединения. Worker не берёт новые задачи и заканчивает начатую.

---

## Отличия от варианта без Vue

Папка `api/` совпадает с `nestjs-starter-typeorm` файл в файл. Отличия только в корне:

| Что | `nestjs-starter-typeorm` | Здесь |
|---|---|---|
| Код NestJS | в корне | в `api/` |
| Сайт | нет | `web/`, сервис `nestjs-web-typeorm-vue` |
| Порты в разработке | приложение 3000 | сайт 3000, NestJS 3001 |
| Порт в production | приложение | только сайт |
| Переменные | `APP_PORT` | `WEB_PORT`, `APP_PORT`, `API_URL` |
| Команды | — | `logs-web`, `shell-web`, `npm-web`, `npm-web-require`, `test-web`, `lint-web` |

Проверить, что `api/` не разошлась с исходной заготовкой:

```bash
diff -r ~/WorkSpace/boilerplates/nestjs/nestjs-starter-typeorm ~/WorkSpace/boilerplates/nestjs/nestjs-starter-typeorm-vue/api
```

В ответе должны быть только строки `Only in ...` про файлы корня: compose-файлы, `Makefile`, `.env*` и документацию. Если правили исходную заготовку, скопируйте изменённые файлы в `api/`.

---

## Замены: Fastify, MySQL, без worker

### Fastify вместо Express

Выполните в `api/` `npm install @nestjs/platform-fastify` и измените `api/src/main.ts`:

```ts
import { FastifyAdapter, type NestFastifyApplication } from '@nestjs/platform-fastify';

const app = await NestFactory.create<NestFastifyApplication>(AppModule, new FastifyAdapter());
```

Docker не меняется.

### MySQL вместо PostgreSQL

Делайте в новом проекте, пока нет данных и миграций. Пути к файлам и команды `npm` — внутри `api/`, кроме compose-файлов, `.env` и `Makefile`.

В обоих compose-файлах замените настройки сервиса `nestjs-postgres-typeorm-vue`:

```yaml
    image: mysql:8.4
    environment:
      MYSQL_DATABASE: ${DB_DATABASE}
      MYSQL_ROOT_PASSWORD: ${DB_PASSWORD}
    volumes:
      - postgres-data:/var/lib/mysql # в prod: postgres-data-prod
    healthcheck:
      test: [ "CMD-SHELL", "mysqladmin ping -h 127.0.0.1 -u root -p$$MYSQL_ROOT_PASSWORD" ]
```

Остальные строки сервиса, в том числе `interval` и `retries`, оставьте. В `docker-compose.yml` порт — `"127.0.0.1:${DB_FORWARD_PORT:-5432}:3306"`. Сервис pgAdmin удалите: он работает только с PostgreSQL, поэтому `make validate` покажет для него ✗.

| Где | Что поставить |
|---|---|
| `.env`, `.env.production` | `DB_PORT=3306`, `DB_USERNAME=root` |
| Пакеты | `npm install mysql2 && npm uninstall pg` |
| `src/database/database.options.ts` | `type: 'mysql'` |
| `Makefile`, `shell-postgres` и `shell-postgres-prod` | `sh -c 'MYSQL_PWD="$$MYSQL_ROOT_PASSWORD" mysql -u root "$$MYSQL_DATABASE"'` |

MySQL не умеет отменять изменения таблиц. Если миграция упала посередине, первая её часть останется в базе.

### Без worker

Для маленького проекта всё может работать в одном процессе.

1. В `api/src/app.module.ts` добавьте в `imports` строку `ScheduleModule.forRoot()` из `@nestjs/schedule` и модули с обработчиками очереди.
2. Удалите `api/src/worker.ts`, `api/src/worker.module.ts`, `api/tsconfig.worker.json`.
3. Удалите сервис `nestjs-worker-typeorm-vue` из обоих compose-файлов и команду `worker:docker` из `api/package.json`.
4. В `Makefile` удалите проверку `worker.ts` в `check-files` и `$(WORKER_SERVICE)` везде, где он стоит рядом с `$(APP_SERVICE)`.

Приложение запускайте в одной копии, иначе расписание сработает несколько раз.

---

## Troubleshooting

### Сайт не открывается
- `make status`, затем `make logs-web`.

### Страница пишет «API не отвечает», или `/api/...` отдаёт 502
- NestJS не запустился: `make logs-app`. Ошибка TypeScript будет там.
- `Config validation error` — в `.env` нет переменной, она названа в сообщении.
- `port is already allocated` — порт занят. Поменяйте его в `.env`.

### `password authentication failed`
PostgreSQL запоминает пароль при первом запуске. Если поменяли `DB_PASSWORD` позже, верните прежний или удалите данные: `make clean`, затем `make setup`.

### `Cannot find module` после установки пакета
Пакет поставлен на хосте, а в контейнере его нет: `make npm-install`.

### После деплоя открывается старая версия сайта
`index.html` браузер не хранит, а у остальных файлов меняются имена. Если перед сайтом стоит CDN, очистите его кеш.

### Загрузка файла отдаёт 413
Файл больше 20 МБ. Поднимите `client_max_body_size` в `web/docker/nginx/templates/default.conf.template`.

### Правки кода не применяются
- Проверьте, что в `api/tsconfig.json` есть `watchOptions` из шага 4.
- Посмотрите `make logs-app`: возможно, ошибка компиляции.

### Задачи не выполняются
- `make logs-worker`.
- Обработчик должен быть подключён в `WorkerModule`, а имя очереди — совпадать.

### `relation "..." does not exist`
Миграции не выполнены: `make migrate`.
