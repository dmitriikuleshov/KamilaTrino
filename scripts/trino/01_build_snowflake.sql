CREATE SCHEMA IF NOT EXISTS clickhouse.analytics;

DROP TABLE IF EXISTS clickhouse.analytics.report_product_quality;
DROP TABLE IF EXISTS clickhouse.analytics.report_supplier_sales;
DROP TABLE IF EXISTS clickhouse.analytics.report_store_sales;
DROP TABLE IF EXISTS clickhouse.analytics.report_time_sales;
DROP TABLE IF EXISTS clickhouse.analytics.report_customer_sales;
DROP TABLE IF EXISTS clickhouse.analytics.report_product_sales;
DROP TABLE IF EXISTS clickhouse.analytics.fact_sales;
DROP TABLE IF EXISTS clickhouse.analytics.dim_stores;
DROP TABLE IF EXISTS clickhouse.analytics.dim_products;
DROP TABLE IF EXISTS clickhouse.analytics.dim_suppliers;
DROP TABLE IF EXISTS clickhouse.analytics.dim_sellers;
DROP TABLE IF EXISTS clickhouse.analytics.dim_customers;
DROP TABLE IF EXISTS clickhouse.analytics.dim_customer_pets;
DROP TABLE IF EXISTS clickhouse.analytics.staging_sales;

CREATE TABLE clickhouse.analytics.staging_sales AS
WITH source_data AS (
    SELECT * FROM clickhouse.source.mock_data
    UNION ALL
    SELECT * FROM postgresql.public.mock_data
)
SELECT
    TRY_CAST(source_file_number AS INTEGER) AS source_file_number,
    TRY_CAST(id AS INTEGER) AS id,
    TRY_CAST(id AS INTEGER) + (TRY_CAST(source_file_number AS INTEGER) - 1) * 1000 AS row_id,
    customer_first_name,
    customer_last_name,
    TRY_CAST(customer_age AS INTEGER) AS customer_age,
    customer_email,
    customer_country,
    customer_postal_code,
    customer_pet_type,
    customer_pet_name,
    customer_pet_breed,
    seller_first_name,
    seller_last_name,
    seller_email,
    seller_country,
    seller_postal_code,
    product_name,
    product_category,
    TRY_CAST(product_price AS DOUBLE) AS product_price,
    TRY_CAST(product_quantity AS INTEGER) AS product_quantity,
    CAST(TRY(date_parse(sale_date, '%c/%e/%Y')) AS DATE) AS sale_date,
    TRY_CAST(sale_customer_id AS INTEGER) + (TRY_CAST(source_file_number AS INTEGER) - 1) * 1000 AS sale_customer_id,
    TRY_CAST(sale_seller_id AS INTEGER) + (TRY_CAST(source_file_number AS INTEGER) - 1) * 1000 AS sale_seller_id,
    TRY_CAST(sale_product_id AS INTEGER) + (TRY_CAST(source_file_number AS INTEGER) - 1) * 1000 AS sale_product_id,
    TRY_CAST(sale_quantity AS INTEGER) AS sale_quantity,
    TRY_CAST(sale_total_price AS DOUBLE) AS sale_total_price,
    DENSE_RANK() OVER (ORDER BY store_email, store_name, store_phone) AS store_inner_id,
    store_name,
    store_location,
    store_city,
    store_state,
    store_country,
    store_phone,
    store_email,
    pet_category,
    TRY_CAST(product_weight AS DOUBLE) AS product_weight,
    product_color,
    product_size,
    product_brand,
    product_material,
    product_description,
    TRY_CAST(product_rating AS DOUBLE) AS product_rating,
    TRY_CAST(product_reviews AS INTEGER) AS product_reviews,
    CAST(TRY(date_parse(product_release_date, '%c/%e/%Y')) AS DATE) AS product_release_date,
    CAST(TRY(date_parse(product_expiry_date, '%c/%e/%Y')) AS DATE) AS product_expiry_date,
    DENSE_RANK() OVER (ORDER BY supplier_email, supplier_name, supplier_phone) AS supplier_inner_id,
    supplier_name,
    supplier_contact,
    supplier_email,
    supplier_phone,
    supplier_address,
    supplier_city,
    supplier_country
FROM source_data;

CREATE TABLE clickhouse.analytics.dim_customer_pets AS
SELECT
    row_id AS id,
    customer_pet_name AS name,
    customer_pet_breed AS breed,
    customer_pet_type AS type
FROM clickhouse.analytics.staging_sales;

CREATE TABLE clickhouse.analytics.dim_customers AS
SELECT
    row_id AS id,
    customer_first_name AS first_name,
    customer_last_name AS last_name,
    customer_email AS email,
    customer_postal_code AS postal_code,
    customer_country AS country,
    customer_age AS age,
    row_id AS pet_id
FROM clickhouse.analytics.staging_sales;

CREATE TABLE clickhouse.analytics.dim_sellers AS
SELECT
    row_id AS id,
    seller_first_name AS first_name,
    seller_last_name AS last_name,
    seller_email AS email,
    seller_postal_code AS postal_code,
    seller_country AS country
FROM clickhouse.analytics.staging_sales;

CREATE TABLE clickhouse.analytics.dim_suppliers AS
SELECT DISTINCT
    supplier_inner_id AS id,
    supplier_address AS address,
    supplier_city AS city,
    supplier_contact AS contact,
    supplier_country AS country,
    supplier_email AS email,
    supplier_name AS name,
    supplier_phone AS phone
FROM clickhouse.analytics.staging_sales;

CREATE TABLE clickhouse.analytics.dim_products AS
SELECT
    row_id AS id,
    product_weight AS weight,
    product_color AS color,
    product_size AS size,
    product_brand AS brand,
    product_material AS material,
    product_description AS description,
    product_rating AS rating,
    product_reviews AS reviews,
    product_release_date AS release_date,
    product_expiry_date AS expiry_date,
    product_category AS category,
    product_name AS name,
    product_price AS price,
    product_quantity AS quantity
FROM clickhouse.analytics.staging_sales;

CREATE TABLE clickhouse.analytics.dim_stores AS
SELECT DISTINCT
    store_inner_id AS id,
    store_city AS city,
    store_country AS country,
    store_email AS email,
    store_location AS location,
    store_name AS name,
    store_phone AS phone,
    store_state AS state
FROM clickhouse.analytics.staging_sales;

CREATE TABLE clickhouse.analytics.fact_sales AS
SELECT
    row_id AS id,
    sale_customer_id AS customer_id,
    sale_date AS date,
    sale_product_id AS product_id,
    sale_quantity AS quantity,
    sale_seller_id AS seller_id,
    store_inner_id AS store_id,
    sale_total_price AS total_price,
    pet_category,
    supplier_inner_id AS supplier_id
FROM clickhouse.analytics.staging_sales;
