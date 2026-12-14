-- ==========================================
-- STEP 11: INDEXES
-- ==========================================


-- 1. Search orders by customer
CREATE INDEX IF NOT EXISTS idx_orders_customer_id
ON orders(customer_id);


-- 2. Search orders by date
CREATE INDEX IF NOT EXISTS idx_orders_order_date
ON orders(order_date);


-- 3. Filter orders by status
CREATE INDEX IF NOT EXISTS idx_orders_status
ON orders(status);


-- 4. Search products by category
CREATE INDEX IF NOT EXISTS idx_products_category_id
ON products(category_id);


-- 5. Find order items by order
CREATE INDEX IF NOT EXISTS idx_order_items_order_id
ON order_items(order_id);


-- 6. Find orders containing a specific product
CREATE INDEX IF NOT EXISTS idx_order_items_product_id
ON order_items(product_id);


-- 7. Find payments related to an order
CREATE INDEX IF NOT EXISTS idx_payments_order_id
ON payments(order_id);


-- ==========================================
-- TESTING INDEXES
-- ==========================================

-- Check indexes on orders table
SELECT indexname, indexdef
FROM pg_indexes
WHERE tablename = 'orders';


-- Check indexes on products table
SELECT indexname, indexdef
FROM pg_indexes
WHERE tablename = 'products';


-- Check indexes on order_items table
SELECT indexname, indexdef
FROM pg_indexes
WHERE tablename = 'order_items';


-- Check indexes on payments table
SELECT indexname, indexdef
FROM pg_indexes
WHERE tablename = 'payments';


-- Check all custom indexes
SELECT indexname, tablename, indexdef
FROM pg_indexes
WHERE schemaname = 'public'
AND indexname LIKE 'idx_%'
ORDER BY tablename, indexname;
