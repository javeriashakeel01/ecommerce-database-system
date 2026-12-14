-- =========================================
-- VIEW 1: Customer Order List
-- =========================================

CREATE OR REPLACE VIEW view_customer_order_list AS
SELECT
    c.customer_id,
    c.full_name,
    c.email,
    o.order_id,
    o.order_date,
    o.status
FROM customers c
INNER JOIN orders o
ON c.customer_id = o.customer_id;


-- =========================================
-- VIEW 2: Product Inventory Status
-- =========================================

CREATE OR REPLACE VIEW view_product_inventory_status AS
SELECT
    p.product_id,
    p.product_name,
    cat.category_name,
    p.price,
    i.quantity_available,
    i.reorder_level,
    CASE
        WHEN i.quantity_available <= i.reorder_level
        THEN 'Low Stock'
        ELSE 'Available'
    END AS stock_status
FROM products p
INNER JOIN categories cat
ON p.category_id = cat.category_id
INNER JOIN inventory i
ON p.product_id = i.product_id;


-- =========================================
-- VIEW 3: Order Payment Summary
-- =========================================

CREATE OR REPLACE VIEW view_order_payment_summary AS
SELECT
    o.order_id,
    c.full_name,
    o.order_date,
    o.status AS order_status,
    p.amount AS payment_amount,
    p.payment_method,
    p.payment_status
FROM orders o
INNER JOIN customers c
ON o.customer_id = c.customer_id
LEFT JOIN payments p
ON o.order_id = p.order_id;


-- =========================================
-- TEST ALL THREE VIEWS
-- =========================================

SELECT * FROM view_customer_order_list;

SELECT * FROM view_product_inventory_status;

SELECT * FROM view_order_payment_summary;
