-- ==========================================
-- STEP 9: STORED PROCEDURES
-- ==========================================


-- 1. Update the available stock of a product

CREATE OR REPLACE PROCEDURE procedure_update_inventory(
    p_product_id INT,
    p_new_quantity INT
)
LANGUAGE plpgsql
AS $$
BEGIN
    IF p_new_quantity < 0 THEN
        RAISE EXCEPTION 'Stock quantity cannot be negative';
    END IF;

    UPDATE inventory
    SET quantity_available = p_new_quantity
    WHERE product_id = p_product_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Product inventory record not found';
    END IF;
END;
$$;


-- 2. Update the status of an order

CREATE OR REPLACE PROCEDURE procedure_update_order_status(
    p_order_id INT,
    p_new_status VARCHAR(30)
)
LANGUAGE plpgsql
AS $$
BEGIN
    UPDATE orders
    SET status = p_new_status
    WHERE order_id = p_order_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Order not found';
    END IF;
END;
$$;


-- ==========================================
-- TESTING THE PROCEDURES
-- ==========================================


-- Test 1: Update product 1 stock to 45
CALL procedure_update_inventory(1, 43);

-- Check updated inventory
SELECT * FROM inventory
WHERE product_id = 1;


-- Test 2: Update order 2 status to Shipped
CALL procedure_update_order_status(2, 'Delivered');

-- Check updated order
SELECT order_id, status
FROM orders
WHERE order_id = 2;
