-- ============================================================
-- STEP 19: ACTIVITY LOGGING & MANAGEMENT STORED PROCEDURES
-- Purpose:
--   1. procedure_log_activity — reusable logger for activity_logs
--   2. procedure_update_inventory — enhanced with activity logging
--   3. procedure_update_order_status — enhanced with status validation & logging
--   4. procedure_update_payment_status — validates & updates payment status
--   5. procedure_set_default_address — safely switches default address
--   6. procedure_promote_customer_to_admin — safe role promotion by email
-- Preserves existing procedure names and parameter compatibility.
-- ============================================================

-- 1. Reusable activity logger
CREATE OR REPLACE PROCEDURE procedure_log_activity(
    p_customer_id INT,
    p_action_type VARCHAR(50),
    p_description TEXT,
    p_entity_type VARCHAR(50) DEFAULT NULL,
    p_entity_id INT DEFAULT NULL
)
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO activity_logs (
        customer_id,
        action_type,
        description,
        entity_type,
        entity_id
    )
    VALUES (
        p_customer_id,
        p_action_type,
        p_description,
        p_entity_type,
        p_entity_id
    );
END;
$$;

-- 2. Update inventory stock (preserves original 2-arg signature)
CREATE OR REPLACE PROCEDURE procedure_update_inventory(
    p_product_id INT,
    p_new_quantity INT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_old_quantity INT;
BEGIN
    IF p_new_quantity < 0 THEN
        RAISE EXCEPTION 'Stock quantity cannot be negative';
    END IF;

    SELECT quantity_available
    INTO v_old_quantity
    FROM inventory
    WHERE product_id = p_product_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Product inventory record not found';
    END IF;

    UPDATE inventory
    SET quantity_available = p_new_quantity
    WHERE product_id = p_product_id;

    INSERT INTO activity_logs (customer_id, action_type, description, entity_type, entity_id)
    VALUES (
        NULL,
        'INVENTORY_UPDATE',
        FORMAT('Stock updated for product #%s from %s to %s', p_product_id, v_old_quantity, p_new_quantity),
        'product',
        p_product_id
    );
END;
$$;

-- 3. Update order status (preserves original 2-arg signature)
CREATE OR REPLACE PROCEDURE procedure_update_order_status(
    p_order_id INT,
    p_new_status VARCHAR(30)
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_old_status VARCHAR(30);
    v_customer_id INT;
BEGIN
    IF p_new_status NOT IN ('Pending', 'Processing', 'Shipped', 'Delivered', 'Cancelled') THEN
        RAISE EXCEPTION 'Invalid order status: %. Allowed: Pending, Processing, Shipped, Delivered, Cancelled', p_new_status;
    END IF;

    SELECT status, customer_id
    INTO v_old_status, v_customer_id
    FROM orders
    WHERE order_id = p_order_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Order not found';
    END IF;

    UPDATE orders
    SET status = p_new_status
    WHERE order_id = p_order_id;

    INSERT INTO activity_logs (customer_id, action_type, description, entity_type, entity_id)
    VALUES (
        v_customer_id,
        'ORDER_STATUS_CHANGE',
        FORMAT('Order #%s status changed from %s to %s', p_order_id, v_old_status, p_new_status),
        'order',
        p_order_id
    );
END;
$$;

-- 4. Update payment status
CREATE OR REPLACE PROCEDURE procedure_update_payment_status(
    p_payment_id INT,
    p_new_status VARCHAR(20)
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_order_id INT;
    v_old_status VARCHAR(20);
    v_customer_id INT;
BEGIN
    IF p_new_status NOT IN ('Pending', 'Successful', 'Failed') THEN
        RAISE EXCEPTION 'Invalid payment status: %. Allowed: Pending, Successful, Failed', p_new_status;
    END IF;

    SELECT p.order_id, p.payment_status, o.customer_id
    INTO v_order_id, v_old_status, v_customer_id
    FROM payments p
    INNER JOIN orders o ON p.order_id = o.order_id
    WHERE p.payment_id = p_payment_id
    FOR UPDATE OF p;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Payment record not found';
    END IF;

    UPDATE payments
    SET payment_status = p_new_status
    WHERE payment_id = p_payment_id;

    INSERT INTO activity_logs (customer_id, action_type, description, entity_type, entity_id)
    VALUES (
        v_customer_id,
        'PAYMENT_STATUS_CHANGE',
        FORMAT('Payment #%s (Order #%s) status changed from %s to %s', p_payment_id, v_order_id, v_old_status, p_new_status),
        'payment',
        p_payment_id
    );
END;
$$;

-- 5. Atomically set a customer's default delivery address
CREATE OR REPLACE PROCEDURE procedure_set_default_address(
    p_customer_id INT,
    p_address_id INT
)
LANGUAGE plpgsql
AS $$
BEGIN
    -- Verify the address belongs to this customer
    IF NOT EXISTS (
        SELECT 1
        FROM customer_addresses
        WHERE address_id = p_address_id
          AND customer_id = p_customer_id
    ) THEN
        RAISE EXCEPTION 'Delivery address not found for this customer';
    END IF;

    -- Clear existing default first to satisfy idx_customer_addresses_one_default
    UPDATE customer_addresses
    SET is_default = FALSE
    WHERE customer_id = p_customer_id
      AND is_default = TRUE;

    UPDATE customer_addresses
    SET is_default = TRUE
    WHERE address_id = p_address_id
      AND customer_id = p_customer_id;

    INSERT INTO activity_logs (customer_id, action_type, description, entity_type, entity_id)
    VALUES (
        p_customer_id,
        'ADDRESS_SET_DEFAULT',
        FORMAT('Address #%s set as default delivery address', p_address_id),
        'address',
        p_address_id
    );
END;
$$;

-- 6. Safely promote an existing registered account to admin (no hardcoded passwords)
CREATE OR REPLACE PROCEDURE procedure_promote_customer_to_admin(
    p_email VARCHAR(150)
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_customer_id INT;
BEGIN
    SELECT customer_id
    INTO v_customer_id
    FROM customers
    WHERE LOWER(email) = LOWER(p_email);

    IF NOT FOUND THEN
        RAISE EXCEPTION 'No customer found with email %', p_email;
    END IF;

    UPDATE customers
    SET role = 'admin'
    WHERE customer_id = v_customer_id;

    INSERT INTO activity_logs (customer_id, action_type, description, entity_type, entity_id)
    VALUES (
        v_customer_id,
        'ADMIN_ROLE_GRANTED',
        FORMAT('Account %s promoted to admin role', p_email),
        'customer',
        v_customer_id
    );
END;
$$;
