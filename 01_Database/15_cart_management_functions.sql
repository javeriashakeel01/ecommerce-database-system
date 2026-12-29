-- 1. Update product quantity in active cart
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
BEGIN
    IF p_quantity <= 0 THEN
        RAISE EXCEPTION 'Quantity must be greater than zero';
    END IF;

    SELECT cart_id
    INTO v_cart_id
    FROM shopping_carts
    WHERE customer_id = p_customer_id
      AND cart_status = 'Active';

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Active cart not found';
    END IF;

    SELECT i.quantity_available
    INTO v_stock
    FROM inventory i
    JOIN products p ON p.product_id = i.product_id
    WHERE i.product_id = p_product_id
      AND p.is_active = TRUE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Product not available';
    END IF;

    IF p_quantity > v_stock THEN
        RAISE EXCEPTION 'Requested quantity exceeds available stock';
    END IF;

    UPDATE cart_items
    SET quantity = p_quantity
    WHERE cart_id = v_cart_id
      AND product_id = p_product_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Product not found in cart';
    END IF;

    RETURN TRUE;
END;
$$;


-- 2. Remove product from active cart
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
      AND cart_status = 'Active';

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Active cart not found';
    END IF;

    DELETE FROM cart_items
    WHERE cart_id = v_cart_id
      AND product_id = p_product_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Product not found in cart';
    END IF;

    RETURN TRUE;
END;
$$;
