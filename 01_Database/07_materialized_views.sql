-- =========================================
-- MVIEW 1: Monthly Sales Report
-- =========================================

CREATE MATERIALIZED VIEW mview_monthly_sales_report AS
SELECT
    DATE_TRUNC('month', o.order_date)::DATE
        AS sales_month,
    COUNT(DISTINCT o.order_id) AS total_orders,
    SUM(oi.quantity * oi.unit_price) AS total_sales,
    SUM(o.delivery_charge) AS total_delivery_charges,
    SUM(o.discount) AS total_discounts,
    SUM(oi.quantity * oi.unit_price)
        + SUM(o.delivery_charge)
        - SUM(o.discount) AS net_sales
FROM orders o
INNER JOIN order_items oi
ON o.order_id = oi.order_id

WHERE o.status <> 'Cancelled'
GROUP BY DATE_TRUNC('month', o.order_date)::DATE;


-- =========================================
-- MVIEW 2: Product Sales Report
-- =========================================

CREATE MATERIALIZED VIEW mview_product_sales_report AS
SELECT
    p.product_id,
    p.product_name,
    cat.category_name,
    SUM(oi.quantity) AS total_quantity_sold,
    SUM(oi.quantity * oi.unit_price) AS total_revenue
FROM products p
INNER JOIN categories cat
ON p.category_id = cat.category_id
INNER JOIN order_items oi
ON p.product_id = oi.product_id
INNER JOIN orders o
ON oi.order_id = o.order_id

WHERE o.status <> 'Cancelled'
GROUP BY
    p.product_id,
    p.product_name,
    cat.category_name;


-- =========================================
-- TEST BOTH MATERIALIZED VIEWS
-- =========================================

SELECT * FROM mview_monthly_sales_report;

SELECT * FROM mview_product_sales_report;


-- =========================================
-- REFRESH MATERIALIZED VIEWS
-- =========================================

REFRESH MATERIALIZED VIEW mview_monthly_sales_report;

REFRESH MATERIALIZED VIEW mview_product_sales_report;


-- =========================================
-- CHECK UPDATED RESULTS
-- =========================================

SELECT * FROM mview_monthly_sales_report;

SELECT * FROM mview_product_sales_report;  
