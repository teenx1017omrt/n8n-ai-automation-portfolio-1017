# n8n Automation & AI Engineering Portfolio

Набор продакшн-ориентированных сценариев автоматизации на **n8n**: от B2B-синхронизаций с пагинацией, JS-нормализацией и идемпотентной записью в PostgreSQL до AI-маршрутизаторов с RAG на базе `Supabase pgvector`, строгим JSON-выводом и модульными `Sub-workflows`.

## Видео-демо работы сценариев 
https://github.com/user-attachments/assets/f6c4234b-7382-4a86-ba89-6904108d2c64

---

## 1. RAG-система поддержки и AI-роутер (Webhook Auth + Structured Output + Supabase pgvector)

**Сценарии:**
* Индексация базы знаний: [workflows/05a-rag-knowledge-indexer.json](workflows/05a-rag-knowledge-indexer.json)
* Боевой AI-роутер: [workflows/05b-ai-support-rag-router.json](workflows/05b-ai-support-rag-router.json)
* SQL-схема `pgvector`: [sql/02_rag_pgvector.sql](sql/02_rag_pgvector.sql)

**Задача:** защитить входящий API поддержки, автоматически классифицировать тикеты в строгий JSON, отсеивать спам до вызова агента, отвечать строго по корпоративному регламенту из векторной БД и эскалировать критичные обращения менеджеру.

**Стек:** `n8n`, `Webhook (Header Auth)`, `Information Extractor`, `AI Agent`, `OpenAI Embeddings (text-embedding-3-small)`, `Supabase pgvector`, `n8n Form Trigger`, `Execute Sub-workflow`.

**Ключевые инженерные решения:**
* **Двухконтурный RAG:** загрузка документов (`.txt`/`.md`/`.pdf`) через `n8n Form Trigger` → нарезка `Recursive Character Text Splitter` (500/50) с тегированием метаданных (`category`) → векторизация и запись в `pgvector`.
* **Детерминированная классификация:** `Information Extractor` принудительно извлекает строгие поля (`category`, `urgency`, `language`, `clean_query`) для маршрутизации в `Switch`.
* **Защита от галлюцинаций и спама:** `spam`-обращения отсекаются на `Switch` с минимальным расходом токенов; агент отвечает строго по фактам из инструмента `knowledge_base`.
* **Модульная эскалация:** критичные инциденты (`urgency = high` или `category = billing`) отправляются в Telegram через переиспользуемый sub-workflow `04a-sub-telegram-notifier`.

![RAG AI Support Router Execution](screenshots/06-ai-support-rag-router.png)

---

## 2. B2B-конвейер синхронизации заказов и аналитики (Pagination + JS + Postgres UPSERT + Sub-workflow)

**Сценарии:**
* Основной пайплайн: [workflows/04-b2b-orders-sync-pipeline.json](workflows/04-b2b-orders-sync-pipeline.json)
* Модуль уведомлений (Sub-workflow): [workflows/04a-sub-telegram-notifier.json](workflows/04a-sub-telegram-notifier.json)
* SQL-схема таблицы: [sql/01_orders_sync.sql](sql/01_orders_sync.sql)

**Задача:** по расписанию собирать заказы из внешнего REST API с пагинацией, пересчитывать суммы по актуальному курсу ЦБ РФ, идемпотентно сохранять в PostgreSQL, обогащать VIP-клиентов пачками с защитой от лимитов `429` и формировать управленческую сводку.

**Стек:** `n8n`, `Schedule Trigger`, `HTTP Request (Pagination)`, `Split Out`, `Code (JS)`, `PostgreSQL (Supabase)`, `Switch`, `Loop Over Items`, `Wait`, `Aggregate`, `Execute Sub-workflow`.

**Ключевые инженерные решения:**
* **Постраничный сбор и троттлинг:** пагинация `HTTP Request` с интервалом `300 ms` + `Split Out` вложенных массивов `carts` и обработка `Enterprise`-клиентов батчами по 5 записей (`Loop Over Items` + `Wait`).
* **JS-трансформация (`Code`):** расчёт итоговых сумм в рублях, процента скидки, поиск самого дорогого товара внутри корзины и сегментация по тирам (`Enterprise` / `VIP` / `Standard`).
* **Идемпотентность в БД (`UPSERT`):** запись в `public.orders_sync` (`JSONB` для товарных позиций) с сопоставлением по `PRIMARY KEY` (`external_order_id`) полностью исключает дубли при повторных запусках.
* **Гранулярная отказоустойчивость:** узел обогащения профиля клиента настроен с `Retry On Fail` и веткой `Continue (using error output)` — сбой API по одному заказу не обрушивает обработку всей пачки.
* **Консолидация отчётов:** вместо спама десятками сообщений используется `Aggregate` + `Code` для отправки двух чистых сводок (общий KPI и ТОП-3 `Enterprise`-заказа) через единый `Sub-workflow`.

![B2B Orders Sync Pipeline](screenshots/04-b2b-orders-sync-pipeline.png)

![PostgreSQL orders_sync table in Supabase](screenshots/05-orders-sync-supabase.png)

---

## 3. AI-агент продаж и квалификации лидов (Telegram + Postgres Memory + Google Sheets)

**Сценарий:** [workflows/01-ai-sales-agent.json](workflows/01-ai-sales-agent.json)

**Задача:** автоматизировать первичную консультацию по прайсу, квалификацию лида и передачу заявки менеджеру без дублей и потери контекста.

**Стек:** `n8n`, `OpenAI`, `PostgreSQL (Supabase)`, `Google Sheets API`, `Telegram Bot API`.

**Ключевые инженерные решения:**
* **Экономия токенов:** фильтрация нетекстовых сообщений (фото/стикеры/голосовые) через `If` до вызова LLM (`flood text` с 0 токенов).
* **Персистентная память:** `Postgres Chat Memory` в Supabase (история диалога сохраняется после перезапуска контейнера).
* **Защита от дублей:** `Append or update row` в Google Sheets с ключом сопоставления по `Chat ID`.
* **Инструменты агента (Tools):** динамическое чтение прайса (`get_price_list`), запись/обновление лида, уведомление менеджера (`Parse Mode: HTML` для корректной работы со спецсимволами вроде `_` в username).
* **Отказоустойчивость:** `Retry On Fail` (3 попытки) на узлах отправки.

![Схема AI-агента в n8n](screenshots/01-ai-sales-agent.png)

![База заявок и прайс-лист в Google Sheets](screenshots/02-ai-bot-google-sheets.png)

---

## 4. Интеграция сайта, API ЦБ РФ и внешней CRM (Webhook + HTTP Request)

**Сценарий:** [workflows/02-site-lead-cbr-crm-api.json](workflows/02-site-lead-cbr-crm-api.json)

**Задача:** принимать заявки с сайта в USD, обогащать актуальным курсом ЦБ РФ, сегментировать лида и отправлять в REST API CRM.

**Стек:** `n8n Webhook`, `HTTP Request (GET/POST)`, `CBR XML Daily API`, `REST API (Bearer Auth)`, `Respond to Webhook`, `Telegram`.

**Пайплайн:** `Webhook (POST)` → `HTTP Request GET (курс USD ЦБ РФ)` → `Edit Fields (пересчёт в RUB + VIP/Standard)` → `HTTP Request POST (Bearer Header + JSON)` → `Telegram` → `Respond to Webhook (JSON)`.

![Схема интеграции Site Lead -> CBR Rate -> CRM API](screenshots/03-site-lead-cbr-crm-api.png)

---

## 5. Централизованный мониторинг ошибок (`Error Workflow`)

**Сценарий:** [workflows/03-error-handler-telegram.json](workflows/03-error-handler-telegram.json)

Отдельный воркфлоу `Error Trigger -> Telegram` подключён ко всем рабочим сценариям (`01`–`05`): при любом сбое в продакшене мгновенно отправляет алерт с названием воркфлоу, упавшим узлом, текстом ошибки и прямой ссылкой на Execution.

---

## Деплой (`deploy/`)

Готовая конфигурация для быстрого запуска на Linux VPS с автоматическим SSL (HTTPS) и таймзоной `Europe/Moscow`:
* [deploy/docker-compose.yml](deploy/docker-compose.yml)
* [deploy/Caddyfile](deploy/Caddyfile)
* [deploy/.env.example](deploy/.env.example)

**Быстрый старт:**
1. Скопируйте `deploy/.env.example` в `deploy/.env` и укажите свой домен в `N8N_DOMAIN`.
2. В папке `deploy/` запустите стек командой `docker compose up -d`.
3. Выполните SQL-скрипты из папки `sql/` в вашей базе PostgreSQL / Supabase.
4. Импортируйте нужные `.json`-сценарии из папки `workflows/` в интерфейс n8n.
5. Подключите Credentials (OpenAI, Telegram, PostgreSQL, Supabase API, Google Sheets, Header Auth), замените плейсхолдеры (`YOUR_MANAGER_CHAT_ID`, `YOUR_GOOGLE_SHEET_ID`) и активируйте сценарии (`Publish`).
