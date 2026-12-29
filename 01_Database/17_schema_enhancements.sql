-- ============================================================
-- STEP 17: SCHEMA ENHANCEMENTS, CONSTRAINTS & INDEXES
-- Purpose:
--   1. Add role column to customers (customer / admin)
--   2. Add created_at column to customers
--   3. Add image_url column to products
--   4. Add CHECK constraints for order status & customer role
--   5. Enforce at most one default address per customer
--   6. Add helpful indexes for performance
-- Safe to re-run (uses IF NOT EXISTS and DO blocks).
-- Does not delete or modify any existing records.
-- ============================================================

-- 1. Add role and created_at columns to customers
ALTER TABLE customers
ADD COLUMN IF NOT EXISTS role VARCHAR(20) NOT NULL DEFAULT 'customer';

ALTER TABLE customers
ADD COLUMN IF NOT EXISTS created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conname = 'chk_customers_role'
          AND conrelid = 'customers'::regclass
    ) THEN
        ALTER TABLE customers
        ADD CONSTRAINT chk_customers_role
        CHECK (role IN ('customer', 'admin'));
    END IF;
END;
$$;

-- 2. Add image_url column to products
ALTER TABLE products
ADD COLUMN IF NOT EXISTS image_url VARCHAR(255);

-- 3. Add CHECK constraint on orders.status
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conname = 'chk_orders_status'
          AND conrelid = 'orders'::regclass
    ) THEN
        ALTER TABLE orders
        ADD CONSTRAINT chk_orders_status
        CHECK (status IN ('Pending', 'Processing', 'Shipped', 'Delivered', 'Cancelled'));
    END IF;
END;
$$;

-- 4. Ensure at most one default address per customer
CREATE UNIQUE INDEX IF NOT EXISTS idx_customer_addresses_one_default
ON customer_addresses(customer_id)
WHERE is_default = TRUE;

-- 5. Add missing performance indexes following idx_<table>_<purpose> convention
CREATE INDEX IF NOT EXISTS idx_customer_addresses_customer_id
ON customer_addresses(customer_id);

CREATE INDEX IF NOT EXISTS idx_activity_logs_customer_id
ON activity_logs(customer_id);

CREATE INDEX IF NOT EXISTS idx_activity_logs_created_at
ON activity_logs(created_at DESC);

CREATE INDEX IF NOT EXISTS idx_activity_logs_action_type
ON activity_logs(action_type);

CREATE INDEX IF NOT EXISTS idx_products_is_active
ON products(is_active);

CREATE INDEX IF NOT EXISTS idx_cart_items_cart_id
ON cart_items(cart_id);

CREATE INDEX IF NOT EXISTS idx_payments_status
ON payments(payment_status);

CREATE INDEX IF NOT EXISTS idx_customers_role
ON customers(role);

-- 6. Populate image_url for the 8 existing sample products (only if currently NULL)
-- These point to local assets stored inside 02_Frontend/assets/images/
UPDATE products SET image_url = '/assets/images/wireless-mouse.png'  WHERE sku = 'ELEC001' AND image_url IS NULL;
UPDATE products SET image_url = '/assets/images/keyboard.png'        WHERE sku = 'ELEC002' AND image_url IS NULL;
UPDATE products SET image_url = '/assets/images/headphones.png'      WHERE sku = 'ELEC003' AND image_url IS NULL;
UPDATE products SET image_url = '/assets/images/mens-tshirt.png'     WHERE sku = 'CLOT001' AND image_url IS NULL;
UPDATE products SET image_url = '/assets/images/womens-dress.png'    WHERE sku = 'CLOT002' AND image_url IS NULL;
UPDATE products SET image_url = '/assets/images/electric-kettle.png' WHERE sku = 'HOME001' AND image_url IS NULL;
UPDATE products SET image_url = '/assets/images/room-heater.png'     WHERE sku = 'HOME002' AND image_url IS NULL;
UPDATE products SET image_url = '/assets/images/wrist-watch.png'     WHERE sku = 'ACCS001' AND image_url IS NULL;
