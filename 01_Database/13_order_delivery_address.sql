-- Add delivery address reference and snapshot details to orders

ALTER TABLE orders
ADD COLUMN address_id INT,
ADD COLUMN delivery_recipient_name VARCHAR(100),
ADD COLUMN delivery_phone VARCHAR(20),
ADD COLUMN delivery_address_line TEXT,
ADD COLUMN delivery_city VARCHAR(100),
ADD COLUMN delivery_postal_code VARCHAR(20);

-- Connect orders with customer addresses
ALTER TABLE orders
ADD CONSTRAINT fk_orders_customer_address
FOREIGN KEY (address_id)
REFERENCES customer_addresses(address_id)
ON DELETE SET NULL;
