-- =========================================
-- CRUD OPERATIONS TESTING
-- =========================================

BEGIN;

-- 1. INSERT: Add a test customer
INSERT INTO customers (full_name, email, phone, address)
VALUES ('Test Customer', 'test@example.com',
        '03009999999', 'Dera Ghazi Khan');

-- 2. INSERT: Add a test category
INSERT INTO categories (category_name, description)
VALUES ('Test Category', 'Category for CRUD testing');

-- 3. INSERT: Add a test product
INSERT INTO products
(category_id, sku, product_name, price, description)
VALUES (
    (SELECT category_id FROM categories
     WHERE category_name = 'Test Category'),
    'TEST001', 'Test Product', 1000,
    'Product for CRUD testing'
);

-- 4. INSERT: Add test order
INSERT INTO orders (customer_id, status)
VALUES (
    (SELECT customer_id FROM customers
     WHERE email = 'test@example.com'),
    'Pending'
);

-- 5. INSERT: Add order item
INSERT INTO order_items
(order_id, product_id, quantity, unit_price)
VALUES (
    (SELECT order_id FROM orders
     WHERE customer_id = (
         SELECT customer_id FROM customers
         WHERE email = 'test@example.com'
     )),
    (SELECT product_id FROM products
     WHERE sku = 'TEST001'),
    2, 1000
);

-- 6. INSERT: Add payment
INSERT INTO payments
(order_id, amount, payment_method, payment_status)
VALUES (
    (SELECT order_id FROM orders
     WHERE customer_id = (
         SELECT customer_id FROM customers
         WHERE email = 'test@example.com'
     )),
    2000, 'Cash', 'Pending'
);

-- 7. INSERT: Add inventory
INSERT INTO inventory
(product_id, quantity_available, reorder_level)
VALUES (
    (SELECT product_id FROM products
     WHERE sku = 'TEST001'),
    20, 5
);


-- =========================================
-- READ: Display records
-- =========================================

SELECT * FROM customers
WHERE email = 'test@example.com';

SELECT * FROM categories
WHERE category_name = 'Test Category';

SELECT * FROM products
WHERE sku = 'TEST001';

SELECT * FROM orders
WHERE customer_id = (
    SELECT customer_id FROM customers
    WHERE email = 'test@example.com'
);

SELECT * FROM order_items;

SELECT * FROM payments
WHERE payment_method = 'Cash';

SELECT * FROM inventory
WHERE product_id = (
    SELECT product_id FROM products
    WHERE sku = 'TEST001'
);


-- =========================================
-- UPDATE: Modify existing records
-- =========================================

UPDATE customers
SET phone = '03112223333'
WHERE email = 'test@example.com';

UPDATE categories
SET description = 'Updated test category'
WHERE category_name = 'Test Category';

UPDATE products
SET price = 1200
WHERE sku = 'TEST001';

UPDATE orders
SET status = 'Processing'
WHERE customer_id = (
    SELECT customer_id FROM customers
    WHERE email = 'test@example.com'
);

UPDATE order_items
SET quantity = 3
WHERE product_id = (
    SELECT product_id FROM products
    WHERE sku = 'TEST001'
);

UPDATE payments
SET payment_status = 'Successful'
WHERE order_id = (
    SELECT order_id FROM orders
    WHERE customer_id = (
        SELECT customer_id FROM customers
        WHERE email = 'test@example.com'
    )
);

UPDATE inventory
SET quantity_available = 15
WHERE product_id = (
    SELECT product_id FROM products
    WHERE sku = 'TEST001'
);


-- =========================================
-- DELETE: Remove test records
-- =========================================

DELETE FROM payments
WHERE order_id IN (
    SELECT order_id FROM orders
    WHERE customer_id = (
        SELECT customer_id FROM customers
        WHERE email = 'test@example.com'
    )
);

DELETE FROM order_items
WHERE order_id IN (
    SELECT order_id FROM orders
    WHERE customer_id = (
        SELECT customer_id FROM customers
        WHERE email = 'test@example.com'
    )
);

DELETE FROM inventory
WHERE product_id = (
    SELECT product_id FROM products
    WHERE sku = 'TEST001'
);

DELETE FROM orders
WHERE customer_id = (
    SELECT customer_id FROM customers
    WHERE email = 'test@example.com'
);

DELETE FROM products
WHERE sku = 'TEST001';

DELETE FROM categories
WHERE category_name = 'Test Category';

DELETE FROM customers
WHERE email = 'test@example.com';


-- Keep original database records unchanged
ROLLBACK;

SELECT * FROM customers;
