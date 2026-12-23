# n8n Automation & AI Agent Portfolio

Набор продакшн-ориентированных сценариев автоматизации на **n8n**: от AI-квалификатора лидов в Telegram с постоянной памятью в PostgreSQL до REST API интеграций через Webhook + HTTP Request и централизованного мониторинга ошибок.

## 1. AI-агент продаж и квалификации лидов (Telegram + OpenAI + Supabase + Google Sheets)
**Задача:** автоматизировать первичную консультацию по прайсу, квалификацию лида и передачу заявки менеджеру без дублей и потери контекста.

**Стек:** `n8n`, `OpenAI (gpt-4o-mini)`, `PostgreSQL (Supabase)`, `Google Sheets API`, `Telegram Bot API`.

**Ключевые инженерные решения:**
- **Экономия токенов:** фильтрация нетекстовых сообщений (фото/стикеры/голосовые) через `If` до вызова LLM (`flood text` с 0 токенов).
- **Персистентная память:** `Postgres Chat Memory` в Supabase (история диалога сохраняется после перезапуска контейнера).
- **Защита от дублей:** `Append or update row` в Google Sheets с ключом сопоставления по `Chat ID`.
- **Инструменты агента (Tools):** динамическое чтение прайса (`get_price_list`), запись/обновление лида, уведомление менеджера (`Parse Mode: HTML` для корректной работы со спецсимволами вроде `_` в username).
- **Отказоустойчивость:** `Retry On Fail` (3 попытки) на узлах отправки.

## 2. Интеграция сайта, API ЦБ РФ и внешней CRM (Webhook + HTTP Request)
**Задача:** принимать заявки с сайта в USD, обогащать актуальным курсом ЦБ РФ, сегментировать лида и отправлять в REST API CRM.

**Стек:** `n8n Webhook`, `HTTP Request (GET/POST)`, `CBR XML Daily API`, `REST API (Bearer Auth)`, `Respond to Webhook`, `Telegram`.

**Пайплайн:**
`Webhook (POST)` → `HTTP Request GET (курс USD ЦБ РФ)` → `Edit Fields (пересчёт в RUB + VIP/Standard)` → `HTTP Request POST (Bearer Header + JSON)` → `Telegram` → `Respond to Webhook (JSON)`.

## 3. Централизованный мониторинг ошибок (`Error Workflow`)
Отдельный воркфлоу `Error Trigger → Telegram` подключён ко всем рабочим сценариям: при любом сбое в продакшене мгновенно отправляет алерт с названием воркфлоу, упавшим узлом, текстом ошибки и прямой ссылкой на Execution.

## Деплой (`deploy/`)
Готовая конфигурация `docker-compose.yml` + `Caddyfile` для быстрого запуска на Linux VPS с автоматическим SSL (HTTPS) и таймзоной `Europe/Moscow`.
