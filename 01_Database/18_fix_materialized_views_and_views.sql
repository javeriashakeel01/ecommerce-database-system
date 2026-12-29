-- ============================================================
-- STEP 18: FIX MATERIALIZED VIEWS & ADD SUPPORTING VIEWS
-- Purpose:
--   1. Fix double-counting bug in mview_monthly_sales_report
--      (previously joining orders directly with order_items
--       multiplied delivery_charge and discount per item row).
--   2. Recreate/refresh mview_product_sales_report to match live data.
--   3. Add view_low_stock_products for quick low-stock reporting.
--   4. Add view_cart_details for displaying active cart items and totals.
-- Preserves existing views: view_customer_order_list,
-- view_product_inventory_status, view_order_payment_summary.
-- ============================================================

-- 1. Fix mview_monthly_sales_report using per-order item aggregation CTE
DROP MATERIALIZED VIEW IF EXISTS mview_monthly_sales_report;

CREATE MATERIALIZED VIEW mview_monthly_sales_report AS
WITH order_subtotals AS (
    SELECT
        o.order_id,
        DATE_TRUNC('month', o.order_date)::DATE AS sales_month,
        COALESCE(SUM(oi.quantity * oi.unit_price), 0) AS order_subtotal,
        o.delivery_charge,
        o.discount
    FROM orders o
    LEFT JOIN order_items oi
        ON o.order_id = oi.order_id
    WHERE o.status <> 'Cancelled'
    GROUP BY
        o.order_id,
        DATE_TRUNC('month', o.order_date)::DATE,
        o.delivery_charge,
        o.discount
)
SELECT
    sales_month,
    COUNT(order_id) AS total_orders,
    SUM(order_subtotal) AS total_sales,
    SUM(delivery_charge) AS total_delivery_charges,
    SUM(discount) AS total_discounts,
    SUM(order_subtotal + delivery_charge - discount) AS net_sales
FROM order_subtotals
GROUP BY sales_month
ORDER BY sales_month DESC;

-- 2. Refresh mview_product_sales_report so it reflects current live order_items
REFRESH MATERIALIZED VIEW mview_product_sales_report;

-- 3. View for low-stock products (reuses existing inventory status logic)
CREATE OR REPLACE VIEW view_low_stock_products AS
SELECT
    p.product_id,
    p.sku,
    p.product_name,
    cat.category_name,
    p.price,
    p.is_active,
    i.quantity_available,
    i.reorder_level,
    CASE
        WHEN i.quantity_available = 0 THEN 'Out of Stock'
        WHEN i.quantity_available <= i.reorder_level THEN 'Low Stock'
        ELSE 'Available'
    END AS stock_status
FROM products p
INNER JOIN categories cat
    ON p.category_id = cat.category_id
INNER JOIN inventory i
    ON p.product_id = i.product_id
WHERE i.quantity_available <= i.reorder_level
ORDER BY i.quantity_available ASC, p.product_name ASC;

-- 4. View for active shopping cart details
CREATE OR REPLACE VIEW view_cart_details AS
SELECT
    sc.cart_id,
    sc.customer_id,
    ci.cart_item_id,
    ci.product_id,
    p.sku,
    p.product_name,
    p.image_url,
    p.price AS unit_price,
    p.is_active,
    ci.quantity,
    i.quantity_available AS available_stock,
    (p.price * ci.quantity) AS line_total,
    ci.added_at
FROM shopping_carts sc
INNER JOIN cart_items ci
    ON sc.cart_id = ci.cart_id
INNER JOIN products p
    ON ci.product_id = p.product_id
INNER JOIN inventory i
    ON p.product_id = i.product_id
WHERE sc.cart_status = 'Active';
