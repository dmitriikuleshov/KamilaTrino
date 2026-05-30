# BigDataTrino

Лабораторная работа N4: ETL через Trino из PostgreSQL и ClickHouse в модель
снежинка/звезда в ClickHouse и построение отчетных витрин.

## Архитектура

- `ClickHouse` хранит первые 5 файлов: `mock1.csv` ... `mock5.csv`.
- `PostgreSQL` хранит следующие 5 файлов: `mock6.csv` ... `mock10.csv`.
- `Trino` читает оба источника, объединяет данные, типизирует staging-слой и
  строит аналитическую модель в `ClickHouse` в схеме `analytics`.
- Отчеты создаются Trino как отдельные таблицы в `ClickHouse`.

## Запуск

```bash
docker compose up -d
```

Проверить, что источники и Trino готовы:

```bash
docker compose exec clickhouse clickhouse-client --query "SELECT count() FROM source.mock_data"
docker compose exec postgres psql -U postgres -d postgres -tAc "SELECT count(*) FROM mock_data"
docker compose exec -e TERM=dumb trino trino --execute "SHOW CATALOGS"
```

В ClickHouse и PostgreSQL должно быть по `5000` строк, а в Trino должны быть
каталоги `clickhouse` и `postgresql`.

После этого выполнить Trino-скрипты:

```bash
docker compose exec -e TERM=dumb trino trino --file /scripts/trino/01_build_snowflake.sql
docker compose exec -e TERM=dumb trino trino --file /scripts/trino/02_build_reports.sql
```

## Подключения

PostgreSQL:

- хост: `localhost`
- порт: `5432`
- база: `postgres`
- пользователь: `postgres`
- пароль: `postgres`
- исходная таблица: `public.mock_data`

ClickHouse:

- HTTP: `localhost:8123`
- Native: `localhost:9000`
- пользователь: `default`
- пароль: пустой
- исходная схема: `source`
- целевая схема: `analytics`

Trino:

- URL: `http://localhost:8080`
- каталоги: `postgresql`, `clickhouse`

## Снежинка

Скрипт `scripts/trino/01_build_snowflake.sql` создает:

- `analytics.staging_sales`
- `analytics.dim_customer_pets`
- `analytics.dim_customers`
- `analytics.dim_sellers`
- `analytics.dim_suppliers`
- `analytics.dim_products`
- `analytics.dim_stores`
- `analytics.fact_sales`

Ключи из разных CSV приводятся к единому диапазону через смещение
`(source_file_number - 1) * 1000`, как в первой лабораторной работе.

## Отчеты

Скрипт `scripts/trino/02_build_reports.sql` создает 6 таблиц:

- `analytics.report_product_sales`
- `analytics.report_customer_sales`
- `analytics.report_time_sales`
- `analytics.report_store_sales`
- `analytics.report_supplier_sales`
- `analytics.report_product_quality`

Проверка в ClickHouse:

```sql
SELECT count() FROM analytics.fact_sales;
SELECT * FROM analytics.report_product_sales ORDER BY quantity_rank LIMIT 10;
SELECT * FROM analytics.report_customer_sales ORDER BY purchase_rank LIMIT 10;
SELECT * FROM analytics.report_time_sales ORDER BY sale_year, sale_month;
SELECT * FROM analytics.report_store_sales ORDER BY revenue_rank LIMIT 5;
SELECT * FROM analytics.report_supplier_sales ORDER BY revenue_rank LIMIT 5;
SELECT * FROM analytics.report_product_quality ORDER BY best_rating_rank LIMIT 10;
```
