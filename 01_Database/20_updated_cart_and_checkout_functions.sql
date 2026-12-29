-- ============================================================
-- STEP 20: UPDATED CART & CHECKOUT FUNCTIONS
-- Purpose:
--   1. Update cart functions to maintain shopping_carts.updated_at
--      and record actions in activity_logs.
--   2. Upgrade function_checkout to:
--        - Support selectable payment_method (default 'Cash on Delivery')
--        - Support delivery_charge and discount (default 0, validated >= 0)
--        - Verify all cart products are still active
--        - Validate stock and rely strictly on trigger_update_inventory
--          for single atomic stock deduction (no double deduction)
--        - Preserve delivery address snapshot in orders
--        - Create payment record with 'Pending' status
--        - Mark cart as 'Converted' and update updated_at
--        - Log ORDER_PLACED in activity_logs
--        - Prevent duplicate concurrent checkout via FOR UPDATE
-- ============================================================

-- 1. Add product to cart (maintains updated_at & logs activity)
CREATE OR REPLACE FUNCTION function_add_to_cart(
    p_customer_id INT,
    p_product_id INT,
    p_quantity INT
)
RETURNS INT
LANGUAGE plpgsql
AS $$
DECLARE
    v_cart_id INT;
    v_cart_item_id INT;
    v_stock INT;
    v_is_active BOOLEAN;
    v_existing_quantity INT;
    v_product_name VARCHAR(150);
BEGIN
    IF p_quantity <= 0 THEN
        RAISE EXCEPTION 'Quantity must be greater than zero';
    END IF;

    -- Verify customer exists
    IF NOT EXISTS (SELECT 1 FROM customers WHERE customer_id = p_customer_id) THEN
        RAISE EXCEPTION 'Customer not found';
    END IF;

    -- Check product and available stock
    SELECT p.is_active, p.product_name, i.quantity_available
    INTO v_is_active, v_product_name, v_stock
    FROM products p
    JOIN inventory i ON p.product_id = i.product_id
    WHERE p.product_id = p_product_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Product or inventory not found';
    END IF;

    IF v_is_active = FALSE THEN
        RAISE EXCEPTION 'Product "%" is not available', v_product_name;
    END IF;

    -- Find or create customer's active cart
    SELECT cart_id
    INTO v_cart_id
    FROM shopping_carts
    WHERE customer_id = p_customer_id
      AND cart_status = 'Active'
    FOR UPDATE;

    IF NOT FOUND THEN
        INSERT INTO shopping_carts (customer_id)
        VALUES (p_customer_id)
        RETURNING cart_id INTO v_cart_id;
    END IF;

    -- Check existing quantity in cart
    SELECT quantity
    INTO v_existing_quantity
    FROM cart_items
    WHERE cart_id = v_cart_id
      AND product_id = p_product_id;

    IF COALESCE(v_existing_quantity, 0) + p_quantity > v_stock THEN
        RAISE EXCEPTION 'Requested quantity exceeds available stock (% available)', v_stock;
    END IF;

    -- Add product or increase existing quantity
    INSERT INTO cart_items (cart_id, product_id, quantity)
    VALUES (v_cart_id, p_product_id, p_quantity)
    ON CONFLICT (cart_id, product_id)
    DO UPDATE SET
        quantity = cart_items.quantity + EXCLUDED.quantity,
        added_at = CURRENT_TIMESTAMP
    RETURNING cart_item_id INTO v_cart_item_id;

    -- Update cart timestamp
    UPDATE shopping_carts
    SET updated_at = CURRENT_TIMESTAMP
    WHERE cart_id = v_cart_id;

    -- Log activity
    INSERT INTO activity_logs (customer_id, action_type, description, entity_type, entity_id)
    VALUES (
        p_customer_id,
        'CART_ADD',
        FORMAT('Added %s x %s to cart #%s', p_quantity, v_product_name, v_cart_id),
        'cart',
        v_cart_id
    );

    RETURN v_cart_item_id;
END;
$$;

-- 2. Update product quantity in active cart
CREATE OR REPLACE FUNCTION function_update_cart_quantity(
    p_customer_id INT,
    p_product_id INT,
    p_quantity INT
)
RETURNS BOOLEAN
LANGUAGE plpgsql
AS $$
DECLARE
    v_cart_id INT;
    v_stock INT;
    v_product_name VARCHAR(150);
BEGIN
    IF p_quantity <= 0 THEN
        RAISE EXCEPTION 'Quantity must be greater than zero';
    END IF;

    SELECT cart_id
    INTO v_cart_id
    FROM shopping_carts
    WHERE customer_id = p_customer_id
      AND cart_status = 'Active'
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Active cart not found';
    END IF;

    SELECT i.quantity_available, p.product_name
    INTO v_stock, v_product_name
    FROM inventory i
    JOIN products p ON p.product_id = i.product_id
    WHERE i.product_id = p_product_id
      AND p.is_active = TRUE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Product not available';
    END IF;

    IF p_quantity > v_stock THEN
        RAISE EXCEPTION 'Requested quantity exceeds available stock (% available)', v_stock;
    END IF;

    UPDATE cart_items
    SET quantity = p_quantity,
        added_at = CURRENT_TIMESTAMP
    WHERE cart_id = v_cart_id
      AND product_id = p_product_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Product not found in cart';
    END IF;

    UPDATE shopping_carts
    SET updated_at = CURRENT_TIMESTAMP
    WHERE cart_id = v_cart_id;

    INSERT INTO activity_logs (customer_id, action_type, description, entity_type, entity_id)
    VALUES (
        p_customer_id,
        'CART_UPDATE',
        FORMAT('Updated %s quantity to %s in cart #%s', v_product_name, p_quantity, v_cart_id),
        'cart',
        v_cart_id
    );

    RETURN TRUE;
END;
$$;

-- 3. Remove product from active cart
CREATE OR REPLACE FUNCTION function_remove_from_cart(
    p_customer_id INT,
    p_product_id INT
)
RETURNS BOOLEAN
LANGUAGE plpgsql
AS $$
DECLARE
    v_cart_id INT;
BEGIN
    SELECT cart_id
    INTO v_cart_id
    FROM shopping_carts
    WHERE customer_id = p_customer_id
      AND cart_status = 'Active'
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Active cart not found';
    END IF;

    DELETE FROM cart_items
    WHERE cart_id = v_cart_id
      AND product_id = p_product_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Product not found in cart';
    END IF;

    UPDATE shopping_carts
    SET updated_at = CURRENT_TIMESTAMP
    WHERE cart_id = v_cart_id;

    INSERT INTO activity_logs (customer_id, action_type, description, entity_type, entity_id)
    VALUES (
        p_customer_id,
        'CART_REMOVE',
        FORMAT('Removed product #%s from cart #%s', p_product_id, v_cart_id),
        'cart',
        v_cart_id
    );

    RETURN TRUE;
END;
$$;

-- 4. Drop old 2-argument function_checkout to avoid ambiguous overloads
DROP FUNCTION IF EXISTS function_checkout(INT, INT);

-- Create upgraded transactional checkout function
CREATE OR REPLACE FUNCTION function_checkout(
    p_customer_id INT,
    p_address_id INT,
    p_payment_method VARCHAR(50) DEFAULT 'Cash on Delivery',
    p_delivery_charge NUMERIC(10,2) DEFAULT 0,
    p_discount NUMERIC(10,2) DEFAULT 0
)
RETURNS INT
LANGUAGE plpgsql
AS $$
DECLARE
    v_cart_id INT;
    v_order_id INT;
    v_address customer_addresses%ROWTYPE;
    v_subtotal NUMERIC(10,2);
    v_total NUMERIC(10,2);
    v_item_count INT;
    v_inactive_product VARCHAR(150);
    v_method VARCHAR(50);
BEGIN
    -- Validate delivery charge & discount
    IF COALESCE(p_delivery_charge, 0) < 0 THEN
        RAISE EXCEPTION 'Delivery charge cannot be negative';
    END IF;

    IF COALESCE(p_discount, 0) < 0 THEN
        RAISE EXCEPTION 'Discount cannot be negative';
    END IF;

    -- Validate payment method
    v_method := TRIM(COALESCE(p_payment_method, 'Cash on Delivery'));
    IF v_method NOT IN ('Cash on Delivery', 'Cash', 'Card', 'Bank Transfer') THEN
        RAISE EXCEPTION 'Invalid payment method: %', v_method;
    END IF;

    -- Lock active cart to prevent duplicate concurrent checkouts
    SELECT cart_id
    INTO v_cart_id
    FROM shopping_carts
    WHERE customer_id = p_customer_id
      AND cart_status = 'Active'
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Active shopping cart not found';
    END IF;

    -- Verify delivery address belongs to customer
    SELECT *
    INTO v_address
    FROM customer_addresses
    WHERE address_id = p_address_id
      AND customer_id = p_customer_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Invalid delivery address';
    END IF;

    -- Check cart is non-empty
    SELECT COUNT(*)
    INTO v_item_count
    FROM cart_items
    WHERE cart_id = v_cart_id;

    IF v_item_count = 0 THEN
        RAISE EXCEPTION 'Shopping cart is empty';
    END IF;

    -- Verify every product in the cart is still active
    SELECT p.product_name
    INTO v_inactive_product
    FROM cart_items ci
    JOIN products p ON ci.product_id = p.product_id
    WHERE ci.cart_id = v_cart_id
      AND p.is_active = FALSE
    LIMIT 1;

    IF FOUND THEN
        RAISE EXCEPTION 'Product "%" is no longer available. Please remove it from your cart.', v_inactive_product;
    END IF;

    -- Compute subtotal and verify positive final total
    SELECT COALESCE(SUM(ci.quantity * p.price), 0)
    INTO v_subtotal
    FROM cart_items ci
    JOIN products p ON ci.product_id = p.product_id
    WHERE ci.cart_id = v_cart_id;

    v_total := v_subtotal + COALESCE(p_delivery_charge, 0) - COALESCE(p_discount, 0);

    IF v_total <= 0 THEN
        RAISE EXCEPTION 'Final order total must be greater than zero';
    END IF;

    -- Create order with immutable delivery address snapshot
    INSERT INTO orders (
        customer_id,
        status,
        delivery_charge,
        discount,
        address_id,
        delivery_recipient_name,
        delivery_phone,
        delivery_address_line,
        delivery_city,
        delivery_postal_code
    )
    VALUES (
        p_customer_id,
        'Pending',
        COALESCE(p_delivery_charge, 0),
        COALESCE(p_discount, 0),
        p_address_id,
        v_address.recipient_name,
        v_address.phone,
        v_address.address_line,
        v_address.city,
        v_address.postal_code
    )
    RETURNING order_id INTO v_order_id;

    -- Transfer cart items into order_items.
    -- IMPORTANT: trigger_update_inventory (BEFORE INSERT ON order_items)
    -- locks inventory FOR UPDATE, checks stock, and deducts quantity ONCE.
    INSERT INTO order_items (
        order_id,
        product_id,
        quantity,
        unit_price
    )
    SELECT
        v_order_id,
        ci.product_id,
        ci.quantity,
        p.price
    FROM cart_items ci
    JOIN products p
        ON ci.product_id = p.product_id
    WHERE ci.cart_id = v_cart_id;

    -- Create pending payment record (never stores fake payment success)
    INSERT INTO payments (
        order_id,
        amount,
        payment_method,
        payment_status
    )
    VALUES (
        v_order_id,
        v_total,
        v_method,
        'Pending'
    );

    -- Mark shopping cart as converted
    UPDATE shopping_carts
    SET cart_status = 'Converted',
        updated_at = CURRENT_TIMESTAMP
    WHERE cart_id = v_cart_id;

    -- Record order placement in activity_logs
    INSERT INTO activity_logs (
        customer_id,
        action_type,
        description,
        entity_type,
        entity_id
    )
    VALUES (
        p_customer_id,
        'ORDER_PLACED',
        FORMAT('Placed order #%s (Total: %s, Method: %s, Cart #%s)', v_order_id, v_total, v_method, v_cart_id),
        'order',
        v_order_id
    );

    RETURN v_order_id;
END;
$$;
