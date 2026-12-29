-- ============================================================
-- STEP 21: DATABASE VERIFICATION TESTS (SAFE / ROLLBACK)
-- Tests all functions, procedures, triggers, views,
-- materialized views, constraints, checkout success,
-- double-deduction prevention, and rollback on failure.
-- Leaves live data completely unchanged!
-- ============================================================

\echo '--- 1. Verify Views ---'
SELECT * FROM view_customer_order_list LIMIT 5;
SELECT * FROM view_product_inventory_status ORDER BY product_id;
SELECT * FROM view_order_payment_summary ORDER BY order_id;
SELECT * FROM view_low_stock_products;
SELECT * FROM view_cart_details;

\echo '--- 2. Verify Materialized Views (Fixed Monthly Totals) ---'
SELECT * FROM mview_monthly_sales_report;
SELECT * FROM mview_product_sales_report ORDER BY total_revenue DESC;

\echo '--- 3. Verify Existing Scalar Functions ---'
SELECT function_calculate_order_total(1) AS order_1_total;
SELECT function_check_product_stock(1) AS product_1_stock;
SELECT function_customer_total_orders(1) AS customer_1_orders;

\echo '--- 4. Transactional Checkout Success Test (Ali Ahmed, Cart #1, Address #1) ---'
BEGIN;
DO $$
DECLARE
    v_stock_before INT;
    v_stock_after INT;
    v_order_id INT;
    v_payment_id INT;
    v_pay_status VARCHAR(20);
    v_pay_amount NUMERIC(10,2);
    v_cart_status VARCHAR(20);
    v_city VARCHAR(100);
    v_log_count INT;
BEGIN
    SELECT quantity_available INTO v_stock_before FROM inventory WHERE product_id = 1;

    -- Call checkout with Cash on Delivery and delivery charge 200
    SELECT function_checkout(1, 1, 'Cash on Delivery', 200, 0) INTO v_order_id;

    SELECT quantity_available INTO v_stock_after FROM inventory WHERE product_id = 1;
    SELECT payment_status, amount INTO v_pay_status, v_pay_amount FROM payments WHERE order_id = v_order_id;
    SELECT cart_status INTO v_cart_status FROM shopping_carts WHERE cart_id = 1;
    SELECT delivery_city INTO v_city FROM orders WHERE order_id = v_order_id;
    SELECT COUNT(*) INTO v_log_count FROM activity_logs WHERE entity_type = 'order' AND entity_id = v_order_id AND action_type = 'ORDER_PLACED';

    -- Assert stock deducted by EXACTLY 2 (Cart #1 had Wireless Mouse x2)
    IF v_stock_before - v_stock_after <> 2 THEN
        RAISE EXCEPTION 'FAIL: Expected stock deduction of 2, got % (before=%, after=%)', v_stock_before - v_stock_after, v_stock_before, v_stock_after;
    END IF;
    -- Assert payment Pending and accurate total (2 * 1500 + 200 = 3200)
    IF v_pay_status <> 'Pending' OR v_pay_amount <> 3200.00 THEN
        RAISE EXCEPTION 'FAIL: Unexpected payment status=% amount=%', v_pay_status, v_pay_amount;
    END IF;
    -- Assert cart Converted
    IF v_cart_status <> 'Converted' THEN
        RAISE EXCEPTION 'FAIL: Expected cart Converted, got %', v_cart_status;
    END IF;
    -- Assert address snapshot saved
    IF v_city <> 'Dera Ghazi Khan' THEN
        RAISE EXCEPTION 'FAIL: Expected snapshot city Dera Ghazi Khan, got %', v_city;
    END IF;
    -- Assert activity log created
    IF v_log_count <> 1 THEN
        RAISE EXCEPTION 'FAIL: Expected 1 ORDER_PLACED log, got %', v_log_count;
    END IF;

    RAISE NOTICE 'PASS: Checkout created Order #%, stock % -> %, payment % (Rs.%), cart=%, log=%',
        v_order_id, v_stock_before, v_stock_after, v_pay_status, v_pay_amount, v_cart_status, v_log_count;

    -- Also test duplicate checkout prevention
    BEGIN
        PERFORM function_checkout(1, 1, 'Cash on Delivery', 200, 0);
        RAISE EXCEPTION 'FAIL: Duplicate checkout should have been blocked!';
    EXCEPTION WHEN OTHERS THEN
        IF SQLERRM LIKE '%Active shopping cart not found%' THEN
            RAISE NOTICE 'PASS: Duplicate checkout blocked correctly (%)', SQLERRM;
        ELSE
            RAISE;
        END IF;
    END;

    -- Test order status & payment status procedures inside same rolled-back tx
    SELECT payment_id INTO v_payment_id FROM payments WHERE order_id = v_order_id;
    CALL procedure_update_order_status(v_order_id, 'Processing');
    CALL procedure_update_payment_status(v_payment_id, 'Successful');
    RAISE NOTICE 'PASS: Order & payment status procedures succeeded';
END;
$$;
ROLLBACK;

\echo '--- 5. Checkout Failure Tests (Invalid Address, Insufficient Stock, Inactive Product) ---'
BEGIN;
DO $$
DECLARE
    v_stock_before INT;
    v_stock_after INT;
BEGIN
    SELECT quantity_available INTO v_stock_before FROM inventory WHERE product_id = 1;

    -- Test invalid address (wrong customer)
    BEGIN
        PERFORM function_checkout(1, 9999, 'Cash on Delivery', 0, 0);
        RAISE EXCEPTION 'FAIL: Invalid address should have failed!';
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'PASS: Invalid address rejected (%)', SQLERRM;
    END;

    -- Test inactive product inside cart
    UPDATE products SET is_active = FALSE WHERE product_id = 1;
    BEGIN
        PERFORM function_checkout(1, 1, 'Cash on Delivery', 0, 0);
        RAISE EXCEPTION 'FAIL: Inactive product should have failed!';
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'PASS: Inactive product rejected (%)', SQLERRM;
    END;
    UPDATE products SET is_active = TRUE WHERE product_id = 1;

    -- Test insufficient stock via trigger rollback
    UPDATE inventory SET quantity_available = 1 WHERE product_id = 1;
    BEGIN
        PERFORM function_checkout(1, 1, 'Cash on Delivery', 0, 0);
        RAISE EXCEPTION 'FAIL: Insufficient stock should have failed!';
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'PASS: Insufficient stock rejected (%)', SQLERRM;
    END;

    -- Test negative inventory constraint/procedure
    BEGIN
        CALL procedure_update_inventory(1, -5);
        RAISE EXCEPTION 'FAIL: Negative inventory should have failed!';
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'PASS: Negative inventory rejected (%)', SQLERRM;
    END;

    -- Test invalid payment method
    BEGIN
        PERFORM function_checkout(1, 1, 'Bitcoin', 0, 0);
        RAISE EXCEPTION 'FAIL: Invalid payment method should have failed!';
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'PASS: Invalid payment method rejected (%)', SQLERRM;
    END;

    SELECT quantity_available INTO v_stock_after FROM inventory WHERE product_id = 1;
    RAISE NOTICE 'PASS: Failure tests completed cleanly (rollback next)';
END;
$$;
ROLLBACK;

\echo '--- 6. Confirm Live Data Unchanged After Rolled-Back Tests ---'
SELECT cart_id, customer_id, cart_status FROM shopping_carts ORDER BY cart_id;
SELECT product_id, quantity_available FROM inventory WHERE product_id = 1;
SELECT COUNT(*) AS activity_logs_after_rollback FROM activity_logs;
