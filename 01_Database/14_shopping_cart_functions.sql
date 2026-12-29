-- Ensure one active cart per customer
CREATE UNIQUE INDEX IF NOT EXISTS
idx_shopping_carts_one_active_per_customer
ON shopping_carts(customer_id)
WHERE cart_status = 'Active';


-- Function to add a product to customer's cart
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
BEGIN
    IF p_quantity <= 0 THEN
        RAISE EXCEPTION 'Quantity must be greater than zero';
    END IF;

    -- Check product and available stock
    SELECT p.is_active, i.quantity_available
    INTO v_is_active, v_stock
    FROM products p
    JOIN inventory i ON p.product_id = i.product_id
    WHERE p.product_id = p_product_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Product or inventory not found';
    END IF;

    IF v_is_active = FALSE THEN
        RAISE EXCEPTION 'Product is not available';
    END IF;

    -- Find customer's active cart
    SELECT cart_id
    INTO v_cart_id
    FROM shopping_carts
    WHERE customer_id = p_customer_id
      AND cart_status = 'Active';

    -- Create a cart if one does not exist
    IF v_cart_id IS NULL THEN
        INSERT INTO shopping_carts (customer_id)
        VALUES (p_customer_id)
        RETURNING cart_id INTO v_cart_id;
    END IF;

    -- Check existing quantity
    SELECT quantity
    INTO v_existing_quantity
    FROM cart_items
    WHERE cart_id = v_cart_id
      AND product_id = p_product_id;

    IF COALESCE(v_existing_quantity, 0) + p_quantity > v_stock THEN
        RAISE EXCEPTION 'Requested quantity exceeds available stock';
    END IF;

    -- Add product or increase existing quantity
    INSERT INTO cart_items (cart_id, product_id, quantity)
    VALUES (v_cart_id, p_product_id, p_quantity)
    ON CONFLICT (cart_id, product_id)
    DO UPDATE SET
        quantity = cart_items.quantity + EXCLUDED.quantity,
        added_at = CURRENT_TIMESTAMP
    RETURNING cart_item_id INTO v_cart_item_id;

    RETURN v_cart_item_id;
END;
$$;
