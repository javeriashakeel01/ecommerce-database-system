-- 1. Calculate the complete total of an order

CREATE OR REPLACE FUNCTION function_calculate_order_total(p_order_id INT)
RETURNS NUMERIC(10,2)
LANGUAGE plpgsql
AS $$
DECLARE
    v_subtotal NUMERIC(10,2);
    v_delivery_charge NUMERIC(10,2);
    v_discount NUMERIC(10,2);
BEGIN
    SELECT
        COALESCE(SUM(quantity * unit_price), 0)
    INTO v_subtotal
    FROM order_items
    WHERE order_id = p_order_id;

    SELECT
        COALESCE(delivery_charge, 0),
        COALESCE(discount, 0)
    INTO v_delivery_charge, v_discount
    FROM orders
    WHERE order_id = p_order_id;

    IF NOT FOUND THEN
        RETURN NULL;
    END IF;

    RETURN v_subtotal + v_delivery_charge - v_discount;
END;
$$;


-- 2. Check the available stock of a product

CREATE OR REPLACE FUNCTION function_check_product_stock(p_product_id INT)
RETURNS INT
LANGUAGE SQL
AS $$
    SELECT COALESCE(
        (SELECT quantity_available
         FROM inventory
         WHERE product_id = p_product_id),
        0
    );
$$;


-- 3. Count the total orders of a customer

CREATE OR REPLACE FUNCTION function_customer_total_orders(p_customer_id INT)
RETURNS INT
LANGUAGE SQL
AS $$
    SELECT COUNT(*)::INT
    FROM orders
    WHERE customer_id = p_customer_id;
$$;


-- ==========================================
-- TESTING THE FUNCTIONS
-- ==========================================

-- Test 1: Calculate order total
SELECT function_calculate_order_total(1) AS order_total;


-- Test 2: Check product stock
SELECT function_check_product_stock(7) AS available_stock;


-- Test 3: Count orders of a customer
SELECT function_customer_total_orders(1) AS total_orders;


-- Test 4: Show total orders of all customers
SELECT
    customer_id,
    full_name,
    function_customer_total_orders(customer_id) AS total_orders
FROM customers
ORDER BY customer_id;
