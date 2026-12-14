-- =========================================
-- 1. INNER JOIN
-- Customers and their orders
-- =========================================

SELECT
    c.customer_id,
    c.full_name,
    o.order_id,
    o.order_date,
    o.status
FROM customers c
INNER JOIN orders o
ON c.customer_id = o.customer_id;


-- =========================================
-- 2. LEFT JOIN
-- All customers, including those without orders
-- =========================================

SELECT
    c.customer_id,
    c.full_name,
    o.order_id,
    o.status
FROM customers c
LEFT JOIN orders o
ON c.customer_id = o.customer_id;


-- =========================================
-- 3. RIGHT JOIN
-- All categories and their products
-- =========================================

SELECT
    cat.category_name,
    p.product_name,
    p.price
FROM products p
RIGHT JOIN categories cat
ON p.category_id = cat.category_id;


-- =========================================
-- 4. FULL OUTER JOIN
-- All products and their inventory records
-- =========================================

SELECT
    p.product_name,
    p.price,
    i.quantity_available,
    i.reorder_level
FROM products p
FULL OUTER JOIN inventory i
ON p.product_id = i.product_id;


-- =========================================
-- 5. CROSS JOIN
-- Every customer paired with every category
-- =========================================

SELECT
    c.full_name,
    cat.category_name
FROM customers c
CROSS JOIN categories cat;


-- =========================================
-- 6. MULTIPLE TABLE JOIN
-- Complete customer order details
-- =========================================

SELECT
    c.full_name,
    o.order_id,
    o.status,
    p.product_name,
    oi.quantity,
    oi.unit_price,
    (oi.quantity * oi.unit_price) AS item_total
FROM customers c
INNER JOIN orders o
ON c.customer_id = o.customer_id
INNER JOIN order_items oi
ON o.order_id = oi.order_id
INNER JOIN products p
ON oi.product_id = p.product_id;


-- =========================================
-- 7. WHERE
-- Find products above a specific price
-- =========================================

SELECT
    product_name,
    price
FROM products
WHERE price > 2000;


-- =========================================
-- 8. WHERE with multiple conditions
-- =========================================

SELECT
    product_name,
    price
FROM products
WHERE price > 1000
AND is_active = TRUE;


-- =========================================
-- 9. GROUP BY
-- Count products in each category
-- =========================================

SELECT
    cat.category_name,
    COUNT(p.product_id) AS total_products
FROM categories cat
LEFT JOIN products p
ON cat.category_id = p.category_id
GROUP BY cat.category_id, cat.category_name;


-- =========================================
-- 10. GROUP BY
-- Total orders placed by each customer
-- =========================================

SELECT
    c.full_name,
    COUNT(o.order_id) AS total_orders
FROM customers c
LEFT JOIN orders o
ON c.customer_id = o.customer_id
GROUP BY c.customer_id, c.full_name;


-- =========================================
-- 11. GROUP BY and HAVING
-- Customers with more than one order
-- =========================================

SELECT
    c.full_name,
    COUNT(o.order_id) AS total_orders
FROM customers c
INNER JOIN orders o
ON c.customer_id = o.customer_id
GROUP BY c.customer_id, c.full_name
HAVING COUNT(o.order_id) > 1;


-- =========================================
-- 12. GROUP BY and HAVING
-- Products with total sold quantity above 1
-- Excluding cancelled orders
-- =========================================

SELECT
    p.product_name,
    SUM(oi.quantity) AS total_quantity_sold
FROM products p
INNER JOIN order_items oi
ON p.product_id = oi.product_id
INNER JOIN orders o
ON oi.order_id = o.order_id
WHERE o.status <> 'Cancelled'
GROUP BY p.product_id, p.product_name
HAVING SUM(oi.quantity) > 1;


-- =========================================
-- 13. ORDER BY
-- Display products from highest to lowest price
-- =========================================

SELECT
    product_name,
    price
FROM products
ORDER BY price DESC;


-- =========================================
-- 14. ORDER BY
-- Display latest orders first
-- =========================================

SELECT
    order_id,
    customer_id,
    order_date,
    status
FROM orders
ORDER BY order_date DESC;


-- =========================================
-- 15. SALES REPORT
-- Calculate total sales for each order
-- Excluding cancelled orders
-- =========================================

SELECT
    o.order_id,
    c.full_name,
    SUM(oi.quantity * oi.unit_price) AS subtotal,
    o.delivery_charge,
    o.discount,
    SUM(oi.quantity * oi.unit_price)
        + o.delivery_charge - o.discount AS total_amount
FROM orders o
INNER JOIN customers c
ON o.customer_id = c.customer_id
INNER JOIN order_items oi
ON o.order_id = oi.order_id
WHERE o.status <> 'Cancelled'
GROUP BY
    o.order_id,
    c.full_name,
    o.delivery_charge,
    o.discount
ORDER BY o.order_id;
