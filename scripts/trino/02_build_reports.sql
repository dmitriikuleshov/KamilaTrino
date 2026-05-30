DROP TABLE IF EXISTS clickhouse.analytics.report_product_sales;
DROP TABLE IF EXISTS clickhouse.analytics.report_customer_sales;
DROP TABLE IF EXISTS clickhouse.analytics.report_time_sales;
DROP TABLE IF EXISTS clickhouse.analytics.report_store_sales;
DROP TABLE IF EXISTS clickhouse.analytics.report_supplier_sales;
DROP TABLE IF EXISTS clickhouse.analytics.report_product_quality;

CREATE TABLE clickhouse.analytics.report_product_sales AS
SELECT
    p.name AS product_name,
    p.category AS product_category,
    SUM(f.quantity) AS total_quantity_sold,
    COUNT(*) AS orders_count,
    SUM(f.total_price) AS total_revenue,
    AVG(p.rating) AS avg_rating,
    SUM(p.reviews) AS total_reviews,
    RANK() OVER (ORDER BY SUM(f.quantity) DESC) AS quantity_rank,
    RANK() OVER (ORDER BY SUM(f.total_price) DESC) AS revenue_rank
FROM clickhouse.analytics.fact_sales f
JOIN clickhouse.analytics.dim_products p ON p.id = f.product_id
GROUP BY p.name, p.category;

CREATE TABLE clickhouse.analytics.report_customer_sales AS
WITH customer_sales AS (
    SELECT
        c.id AS customer_id,
        c.first_name,
        c.last_name,
        c.email,
        c.country,
        COUNT(*) AS orders_count,
        SUM(f.total_price) AS total_purchases,
        AVG(f.total_price) AS average_check
    FROM clickhouse.analytics.fact_sales f
    JOIN clickhouse.analytics.dim_customers c ON c.id = f.customer_id
    GROUP BY c.id, c.first_name, c.last_name, c.email, c.country
)
SELECT
    *,
    COUNT(*) OVER (PARTITION BY country) AS customers_in_country,
    RANK() OVER (ORDER BY total_purchases DESC) AS purchase_rank
FROM customer_sales;

CREATE TABLE clickhouse.analytics.report_time_sales AS
SELECT
    YEAR(date) AS sale_year,
    MONTH(date) AS sale_month,
    COUNT(*) AS orders_count,
    SUM(quantity) AS total_quantity_sold,
    SUM(total_price) AS total_revenue,
    AVG(total_price) AS average_order_amount
FROM clickhouse.analytics.fact_sales
GROUP BY YEAR(date), MONTH(date);

CREATE TABLE clickhouse.analytics.report_store_sales AS
SELECT
    s.name AS store_name,
    s.city,
    s.country,
    COUNT(*) AS orders_count,
    SUM(f.quantity) AS total_quantity_sold,
    SUM(f.total_price) AS total_revenue,
    AVG(f.total_price) AS average_check,
    RANK() OVER (ORDER BY SUM(f.total_price) DESC) AS revenue_rank
FROM clickhouse.analytics.fact_sales f
JOIN clickhouse.analytics.dim_stores s ON s.id = f.store_id
GROUP BY s.name, s.city, s.country;

CREATE TABLE clickhouse.analytics.report_supplier_sales AS
SELECT
    s.name AS supplier_name,
    s.country,
    COUNT(*) AS orders_count,
    SUM(f.quantity) AS total_quantity_sold,
    SUM(f.total_price) AS total_revenue,
    AVG(p.price) AS average_product_price,
    RANK() OVER (ORDER BY SUM(f.total_price) DESC) AS revenue_rank
FROM clickhouse.analytics.fact_sales f
JOIN clickhouse.analytics.dim_suppliers s ON s.id = f.supplier_id
JOIN clickhouse.analytics.dim_products p ON p.id = f.product_id
GROUP BY s.name, s.country;

CREATE TABLE clickhouse.analytics.report_product_quality AS
WITH product_quality AS (
    SELECT
        p.name AS product_name,
        p.category AS product_category,
        AVG(p.rating) AS rating,
        SUM(p.reviews) AS reviews,
        COUNT(*) AS orders_count,
        SUM(f.quantity) AS total_quantity_sold,
        SUM(f.total_price) AS total_revenue
    FROM clickhouse.analytics.fact_sales f
    JOIN clickhouse.analytics.dim_products p ON p.id = f.product_id
    GROUP BY p.name, p.category
),
quality_correlation AS (
    SELECT CORR(rating, CAST(total_quantity_sold AS DOUBLE)) AS rating_sales_correlation
    FROM product_quality
)
SELECT
    pq.*,
    qc.rating_sales_correlation,
    RANK() OVER (ORDER BY pq.rating DESC) AS best_rating_rank,
    RANK() OVER (ORDER BY pq.rating ASC) AS worst_rating_rank,
    RANK() OVER (ORDER BY pq.reviews DESC) AS reviews_rank
FROM product_quality pq
CROSS JOIN quality_correlation qc;
