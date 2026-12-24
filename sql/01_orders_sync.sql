-- Идемпотентное хранилище синхронизации B2B-заказов (Проект №4)
CREATE TABLE IF NOT EXISTS public.orders_sync (
  external_order_id INTEGER PRIMARY KEY,
  customer_id INTEGER NOT NULL,
  items_count INTEGER NOT NULL,
  total_usd NUMERIC(12, 2) NOT NULL,
  discounted_usd NUMERIC(12, 2) NOT NULL,
  total_rub NUMERIC(12, 2) NOT NULL,
  discount_pct NUMERIC(5, 2) NOT NULL,
  tier TEXT NOT NULL,
  top_product TEXT,
  raw_products JSONB,
  synced_at TIMESTAMPTZ DEFAULT NOW()
);
