-- 1. customers
INSERT INTO customers (full_name, email, phone, address)
VALUES
('Ali Ahmed', 'ali@gmail.com', '03001234567', 'Dera Ghazi Khan'),
('Sara Khan', 'sara@gmail.com', '03011234567', 'Multan'),
('Ahmed Raza', 'ahmed@gmail.com', '03021234567', 'Lahore'),
('Ayesha Malik', 'ayesha@gmail.com', '03031234567', 'Islamabad'),
('Usman Tariq', 'usman@gmail.com', '03041234567', 'Dera Ghazi Khan');


-- 2. categories
INSERT INTO categories (category_name, description)
VALUES
('Electronics', 'Electronic devices and accessories'),
('Clothing', 'Men and women clothing'),
('Home Appliances', 'Appliances for home use'),
('Accessories', 'Daily use accessories');


-- 3. products
INSERT INTO products
(category_id, sku, product_name, price, description)
VALUES
(1, 'ELEC001', 'Wireless Mouse', 1500, 'Wireless computer mouse'),
(1, 'ELEC002', 'Keyboard', 2500, 'USB computer keyboard'),
(1, 'ELEC003', 'Headphones', 3500, 'Over-ear headphones'),
(2, 'CLOT001', 'Mens T-Shirt', 1200, 'Cotton casual t-shirt'),
(2, 'CLOT002', 'Womens Dress', 3500, 'Casual womens dress'),
(3, 'HOME001', 'Electric Kettle', 4500, 'Electric water kettle'),
(3, 'HOME002', 'Room Heater', 6500, 'Electric room heater'),
(4, 'ACCS001', 'Wrist Watch', 2800, 'Casual wrist watch');


-- 4. orders
INSERT INTO orders
(customer_id, order_date, status, delivery_charge, discount)
VALUES
(1, '2026-12-01 10:00:00', 'Delivered', 200, 100),
(2, '2026-12-02 11:30:00', 'Pending', 150, 0),
(3, '2026-12-03 14:00:00', 'Shipped', 200, 200),
(1, '2026-12-04 09:15:00', 'Delivered', 150, 0),
(4, '2026-12-05 16:45:00', 'Cancelled', 0, 0),
(5, '2026-12-06 12:20:00', 'Pending', 200, 100);


-- 5. order_items
INSERT INTO order_items
(order_id, product_id, quantity, unit_price)
VALUES
(1, 1, 2, 1500),
(1, 3, 1, 3500),
(2, 4, 2, 1200),
(2, 5, 1, 3500),
(3, 2, 1, 2500),
(3, 6, 1, 4500),
(4, 8, 2, 2800),
(5, 7, 1, 6500),
(6, 1, 1, 1500),
(6, 4, 3, 1200);


-- 6. payments
INSERT INTO payments
(order_id, amount, payment_method, payment_status)
VALUES
(1, 6600, 'Cash', 'Successful'),
(2, 6050, 'Cash', 'Pending'),
(3, 7000, 'Card', 'Successful'),
(4, 5750, 'Cash', 'Successful'),
(5, 6500, 'Card', 'Failed'),
(6, 5200, 'Cash', 'Pending');


-- 7. inventory
INSERT INTO inventory
(product_id, quantity_available, reorder_level)
VALUES
(1, 50, 5),
(2, 30, 5),
(3, 20, 5),
(4, 40, 10),
(5, 25, 5),
(6, 15, 5),
(7, 3, 5),
(8, 35, 5);


SELECT * FROM customers;
SELECT * FROM categories;
SELECT * FROM products;
SELECT * FROM orders;
SELECT * FROM order_items;
SELECT * FROM payments;
SELECT * FROM inventory;

Select amount, payment_method From payments;