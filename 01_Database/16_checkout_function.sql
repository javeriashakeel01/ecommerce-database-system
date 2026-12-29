-- Checkout function: Convert shopping cart into an order

CREATE OR REPLACE FUNCTION function_checkout(
    p_customer_id INT,
    p_address_id INT
)
RETURNS INT
LANGUAGE plpgsql
AS $$
DECLARE
    v_cart_id INT;
    v_order_id INT;
    v_address customer_addresses%ROWTYPE;
    v_total NUMERIC(10,2);
    v_item_count INT;
BEGIN
    -- Find and lock active cart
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

    -- Check cart items
    SELECT COUNT(*)
    INTO v_item_count
    FROM cart_items
    WHERE cart_id = v_cart_id;

    IF v_item_count = 0 THEN
        RAISE EXCEPTION 'Shopping cart is empty';
    END IF;

    -- Create order with delivery address snapshot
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
        0,
        0,
        p_address_id,
        v_address.recipient_name,
        v_address.phone,
        v_address.address_line,
        v_address.city,
        v_address.postal_code
    )
    RETURNING order_id INTO v_order_id;

    -- Transfer cart products into order items
    -- Existing inventory trigger automatically deducts stock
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

    -- Calculate final order amount
    SELECT
        COALESCE(SUM(quantity * unit_price), 0)
        + o.delivery_charge
        - o.discount
    INTO v_total
    FROM order_items oi
    JOIN orders o
        ON oi.order_id = o.order_id
    WHERE oi.order_id = v_order_id
    GROUP BY o.delivery_charge, o.discount;

    -- Create pending payment record
    INSERT INTO payments (
        order_id,
        amount,
        payment_method,
        payment_status
    )
    VALUES (
        v_order_id,
        v_total,
        'Cash on Delivery',
        'Pending'
    );

    -- Mark shopping cart as converted
    UPDATE shopping_carts
    SET cart_status = 'Converted',
        updated_at = CURRENT_TIMESTAMP
    WHERE cart_id = v_cart_id;

    RETURN v_order_id;
END;
$$;
