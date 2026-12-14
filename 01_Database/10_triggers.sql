-- ==========================================
-- STEP 10: TRIGGERS
-- ==========================================


-- 1. Trigger function to automatically update inventory

CREATE OR REPLACE FUNCTION function_update_inventory_on_order_item()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_available_stock INT;
BEGIN
    -- Get the current stock of the product
    SELECT quantity_available
    INTO v_available_stock
    FROM inventory
    WHERE product_id = NEW.product_id
    FOR UPDATE;

    -- Check whether inventory record exists
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Inventory record not found for this product';
    END IF;

    -- Check whether sufficient stock is available
    IF v_available_stock < NEW.quantity THEN
        RAISE EXCEPTION 'Insufficient stock available';
    END IF;

    -- Deduct the ordered quantity from inventory
    UPDATE inventory
    SET quantity_available = quantity_available - NEW.quantity
    WHERE product_id = NEW.product_id;

    RETURN NEW;
END;
$$;


-- 2. Create the inventory update trigger

DROP TRIGGER IF EXISTS trigger_update_inventory ON order_items;

CREATE TRIGGER trigger_update_inventory
BEFORE INSERT ON order_items
FOR EACH ROW
EXECUTE FUNCTION function_update_inventory_on_order_item();


-- ==========================================
-- TESTING THE TRIGGER
-- ==========================================

-- Start a temporary transaction
BEGIN;

-- Insert one product into an existing order
INSERT INTO order_items (
    order_id,
    product_id,
    quantity,
    unit_price
)
VALUES (1, 2, 1, 2500);

-- Check whether inventory decreased automatically
SELECT *
FROM inventory
WHERE product_id = 2;

-- Undo the test so original data remains unchanged
ROLLBACK;


-- Check the original stock after rollback
SELECT *
FROM inventory
WHERE product_id = 2;
