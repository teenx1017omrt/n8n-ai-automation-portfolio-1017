# n8n Automation & AI Agent Portfolio

Набор продакшн-ориентированных сценариев автоматизации на **n8n**: от AI-квалификатора лидов в Telegram с постоянной памятью в PostgreSQL до REST API интеграций через Webhook + HTTP Request и централизованного мониторинга ошибок.

## 1. AI-агент продаж и квалификации лидов (Telegram + OpenAI + Supabase + Google Sheets)

**Сценарий:** [workflows/01-ai-sales-agent.json](workflows/01-ai-sales-agent.json)

**Задача:** автоматизировать первичную консультацию по прайсу, квалификацию лида и передачу заявки менеджеру без дублей и потери контекста.

**Стек:** `n8n`, `OpenAI (gpt-4o-mini)`, `PostgreSQL (Supabase)`, `Google Sheets API`, `Telegram Bot API`.

**Ключевые инженерные решения:**

* **Экономия токенов:** фильтрация нетекстовых сообщений (фото/стикеры/голосовые) через `If` до вызова LLM (`flood text` с 0 токенов).
* **Персистентная память:** `Postgres Chat Memory` в Supabase (история диалога сохраняется после перезапуска контейнера).
* **Защита от дублей:** `Append or update row` в Google Sheets с ключом сопоставления по `Chat ID`.
* **Инструменты агента (Tools):** динамическое чтение прайса (`get_price_list`), запись/обновление лида, уведомление менеджера (`Parse Mode: HTML` для корректной работы со спецсимволами вроде `_` в username).
* **Отказоустойчивость:** `Retry On Fail` (3 попытки) на узлах отправки.

![Схема AI-агента в n8n](screenshots/01-ai-sales-agent.png)

![База заявок и прайс-лист в Google Sheets](screenshots/02-ai-bot-google-sheets.png)

## 2. Интеграция сайта, API ЦБ РФ и внешней CRM (Webhook + HTTP Request)

**Сценарий:** [workflows/02-site-lead-cbr-crm-api.json](workflows/02-site-lead-cbr-crm-api.json)

**Задача:** принимать заявки с сайта в USD, обогащать актуальным курсом ЦБ РФ, сегментировать лида и отправлять в REST API CRM.

**Стек:** `n8n Webhook`, `HTTP Request (GET/POST)`, `CBR XML Daily API`, `REST API (Bearer Auth)`, `Respond to Webhook`, `Telegram`.

**Пайплайн:** `Webhook (POST)` → `HTTP Request GET (курс USD ЦБ РФ)` → `Edit Fields (пересчёт в RUB + VIP/Standard)` → `HTTP Request POST (Bearer Header + JSON)` → `Telegram` → `Respond to Webhook (JSON)`.

![Схема интеграции Site Lead -> CBR Rate -> CRM API](screenshots/03-site-lead-cbr-crm-api.png)

## 3. Централизованный мониторинг ошибок (Error Workflow)

**Сценарий:** [workflows/03-error-handler-telegram.json](workflows/03-error-handler-telegram.json)

Отдельный воркфлоу `Error Trigger -> Telegram` подключён ко всем рабочим сценариям: при любом сбое в продакшене мгновенно отправляет алерт с названием воркфлоу, упавшим узлом, текстом ошибки и прямой ссылкой на Execution.

## Деплой (`deploy/`)

Готовая конфигурация для быстрого запуска на Linux VPS с автоматическим SSL (HTTPS) и таймзоной `Europe/Moscow`:
* [deploy/docker-compose.yml](deploy/docker-compose.yml)
* [deploy/Caddyfile](deploy/Caddyfile)
* [deploy/.env.example](deploy/.env.example)

**Быстрый старт:**
1. Скопируйте `deploy/.env.example` в `deploy/.env` и укажите свой домен в `N8N_DOMAIN`.
2. В папке `deploy/` запустите стек командой `docker compose up -d`.
3. Импортируйте нужные `.json`-сценарии из папки `workflows/` в интерфейс n8n.
4. Подключите свои Credentials (OpenAI, Telegram, PostgreSQL, Google Sheets), впишите актуальные ID таблицы и чата менеджера, затем активируйте сценарии (`Publish`).
