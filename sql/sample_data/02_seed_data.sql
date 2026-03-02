-- ============================================================
-- SAMPLE DATA / SEED FILE
-- ============================================================

USE ecommerce_db;

-- Roles
INSERT INTO roles (role_name) VALUES ('customer'), ('admin'), ('vendor');

-- Countries
INSERT INTO countries (country_code, country_name) VALUES
('US', 'United States'), ('IN', 'India'), ('GB', 'United Kingdom'), ('CA', 'Canada');

-- States
INSERT INTO states (country_id, state_code, state_name) VALUES
(1, 'CA', 'California'), (1, 'NY', 'New York'), (1, 'TX', 'Texas'),
(2, 'MH', 'Maharashtra'), (2, 'DL', 'Delhi');

-- Cities
INSERT INTO cities (state_id, city_name) VALUES
(1, 'Los Angeles'), (1, 'San Francisco'), (2, 'New York City'),
(3, 'Houston'), (4, 'Mumbai'), (4, 'Pune'), (5, 'New Delhi');

-- Brands
INSERT INTO brands (brand_name, website_url) VALUES
('Apple', 'https://apple.com'),
('Samsung', 'https://samsung.com'),
('Nike', 'https://nike.com'),
('Sony', 'https://sony.com'),
('Adidas', 'https://adidas.com');

-- Categories
INSERT INTO categories (parent_id, category_name, slug, description) VALUES
(NULL, 'Electronics',      'electronics',       'All electronic products'),
(NULL, 'Clothing',         'clothing',           'Apparel and accessories'),
(NULL, 'Sports',           'sports',             'Sports and fitness'),
(1,    'Smartphones',      'smartphones',        'Mobile phones'),
(1,    'Laptops',          'laptops',            'Portable computers'),
(1,    'Audio',            'audio',              'Headphones and speakers'),
(2,    'Mens Clothing',    'mens-clothing',      'Clothing for men'),
(2,    'Womens Clothing',  'womens-clothing',    'Clothing for women'),
(3,    'Running',          'running',            'Running gear');

-- Attribute Definitions
INSERT INTO attribute_definitions (attr_name, attr_type) VALUES
('color', 'text'), ('size', 'text'), ('storage', 'text'),
('ram', 'text'), ('material', 'text'), ('battery_mah', 'number');

-- Users (passwords are bcrypt hashes of 'Password123!')
INSERT INTO users (role_id, first_name, last_name, email, password_hash, phone, is_active, email_verified) VALUES
(2, 'Admin',   'User',    'admin@ecommerce.com',   '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewYpR1NrJFr9Eu2W', '1234567890', TRUE, TRUE),
(1, 'John',    'Doe',     'john.doe@email.com',    '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewYpR1NrJFr9Eu2W', '9876543210', TRUE, TRUE),
(1, 'Jane',    'Smith',   'jane.smith@email.com',  '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewYpR1NrJFr9Eu2W', '8765432109', TRUE, TRUE),
(1, 'Alice',   'Johnson', 'alice.j@email.com',     '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewYpR1NrJFr9Eu2W', '7654321098', TRUE, TRUE),
(1, 'Bob',     'Williams','bob.w@email.com',       '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewYpR1NrJFr9Eu2W', '6543210987', TRUE, FALSE),
(3, 'Vendor',  'One',     'vendor1@ecommerce.com', '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewYpR1NrJFr9Eu2W', '5432109876', TRUE, TRUE);

-- User Addresses
INSERT INTO user_addresses (user_id, city_id, address_line1, postal_code, address_type, is_default) VALUES
(2, 1, '123 Main Street, Apt 4B', '90001', 'both', TRUE),
(3, 2, '456 Oak Avenue',          '94102', 'both', TRUE),
(4, 3, '789 Broadway, Suite 12',  '10001', 'both', TRUE),
(5, 4, '321 Elm Road',            '77001', 'both', TRUE);

-- Products
INSERT INTO products (category_id, brand_id, sku, product_name, slug, description, base_price, weight_kg) VALUES
(4,  1, 'APL-IPH15-PRO',   'iPhone 15 Pro',           'iphone-15-pro',           'Latest Apple flagship smartphone with titanium frame.', 999.99,  0.187),
(4,  2, 'SAM-GAL-S24',     'Samsung Galaxy S24 Ultra', 'samsung-galaxy-s24-ultra','Top Samsung phone with S-Pen and 200MP camera.',       1199.99, 0.232),
(5,  1, 'APL-MBP-14-M3',   'MacBook Pro 14 M3',       'macbook-pro-14-m3',       'Powerful laptop with Apple M3 chip.',                   1999.99, 1.550),
(6,  4, 'SNY-WH1000XM5',   'Sony WH-1000XM5',         'sony-wh-1000xm5',        'Industry-leading noise cancelling headphones.',          349.99,  0.250),
(7,  3, 'NK-AIR-MAX-270',  'Nike Air Max 270',         'nike-air-max-270',        'Classic Nike running shoes with Max Air unit.',           150.00,  0.450),
(7,  5, 'ADI-ULTRA-BOOST', 'Adidas Ultraboost 23',    'adidas-ultraboost-23',    'Premium running shoe with Boost midsole.',                190.00,  0.430),
(4,  2, 'SAM-GAL-A54',     'Samsung Galaxy A54',       'samsung-galaxy-a54',      'Mid-range Samsung phone with great camera.',              449.99,  0.202),
(5,  2, 'SAM-BOOK3-PRO',   'Samsung Galaxy Book3 Pro', 'samsung-book3-pro',       'Premium Samsung laptop with AMOLED display.',            1499.99, 1.170);

-- Product Attributes
INSERT INTO product_attributes (product_id, attr_def_id, attr_value) VALUES
(1, 1, 'Natural Titanium'), (1, 3, '256GB'), (1, 4, '8GB'), (1, 6, '3274'),
(2, 1, 'Titanium Black'),   (2, 3, '512GB'), (2, 4, '12GB'),(2, 6, '5000'),
(3, 1, 'Space Black'),      (3, 3, '512GB'), (3, 4, '18GB'),
(4, 1, 'Midnight Black'),   (4, 5, 'Plastic/Leather'),
(5, 1, 'Black/White'),      (5, 2, 'US 10'), (5, 5, 'Mesh/Rubber'),
(6, 1, 'Core Black'),       (6, 2, 'US 10'), (6, 5, 'Primeknit'),
(7, 1, 'Awesome Violet'),   (7, 3, '128GB'), (7, 4, '8GB'), (7, 6, '5000'),
(8, 1, 'Graphite'),         (8, 3, '512GB'), (8, 4, '16GB');

-- Product Images
INSERT INTO product_images (product_id, image_url, alt_text, sort_order, is_primary) VALUES
(1, 'https://images.ecommerce.com/iphone15pro-front.jpg', 'iPhone 15 Pro front view', 1, TRUE),
(1, 'https://images.ecommerce.com/iphone15pro-back.jpg',  'iPhone 15 Pro back view',  2, FALSE),
(2, 'https://images.ecommerce.com/s24ultra-main.jpg',     'Galaxy S24 Ultra',          1, TRUE),
(3, 'https://images.ecommerce.com/mbp14-main.jpg',        'MacBook Pro 14',            1, TRUE),
(4, 'https://images.ecommerce.com/wh1000xm5-main.jpg',   'Sony WH-1000XM5',           1, TRUE),
(5, 'https://images.ecommerce.com/airmax270-main.jpg',    'Nike Air Max 270',          1, TRUE),
(6, 'https://images.ecommerce.com/ultraboost-main.jpg',   'Adidas Ultraboost 23',      1, TRUE);

-- Inventory
INSERT INTO inventory (product_id, quantity_on_hand, reorder_point, reorder_quantity, last_restocked) VALUES
(1, 150, 20, 100, NOW()), (2, 80,  15, 60,  NOW()), (3, 45,  10, 40,  NOW()),
(4, 200, 30, 100, NOW()), (5, 300, 50, 150, NOW()), (6, 250, 50, 150, NOW()),
(7, 120, 20, 80,  NOW()), (8, 60,  10, 40,  NOW());

-- Discount Codes
INSERT INTO discount_codes (code, discount_type, discount_value, min_order_amount, max_uses, valid_from, valid_until) VALUES
('WELCOME10', 'percentage', 10.00, 50.00,  1000, '2024-01-01', '2026-12-31'),
('SAVE50',    'fixed',      50.00, 500.00, 500,  '2024-01-01', '2026-06-30'),
('SUMMER25',  'percentage', 25.00, 100.00, 200,  '2025-06-01', '2025-08-31'),
('FLASH20',   'percentage', 20.00, 200.00, 100,  '2025-01-01', '2026-12-31');

-- Orders
INSERT INTO orders (user_id, discount_id, shipping_address_id, billing_address_id, order_status, payment_status, payment_method, subtotal, discount_amount, shipping_cost, tax_amount, total_amount) VALUES
(2, 1, 1, 1, 'delivered',  'paid',   'credit_card', 999.99, 100.00, 0.00,  72.00,  971.99),
(3, NULL, 2, 2,'shipped',   'paid',   'paypal',      1199.99, 0.00,  15.00, 96.00, 1310.99),
(4, 2, 3, 3, 'processing', 'paid',   'debit_card',  2349.98, 50.00, 0.00, 184.00, 2483.98),
(2, NULL, 1, 1,'pending',   'pending','cod',          349.99,  0.00, 10.00, 28.00,  387.99),
(5, 4, 4, 4, 'confirmed',  'paid',   'upi',          340.00, 68.00,  5.00, 22.20,  299.20);

-- Order Items
INSERT INTO order_items (order_id, product_id, quantity, unit_price) VALUES
(1, 1, 1, 999.99),
(2, 2, 1, 1199.99),
(3, 3, 1, 1999.99), (3, 4, 1, 349.99),
(4, 4, 1, 349.99),
(5, 5, 1, 150.00),  (5, 6, 1, 190.00);

-- Shipments
INSERT INTO shipments (order_id, tracking_number, carrier, shipped_at, estimated_delivery, actual_delivery, status) VALUES
(1, 'TRK123456789US', 'FedEx',  '2024-01-15 10:00:00', '2024-01-18', '2024-01-17', 'delivered'),
(2, 'TRK987654321US', 'UPS',    '2024-02-20 14:00:00', '2024-02-25', NULL,          'in_transit'),
(3, 'TRK555666777US', 'DHL',    NULL,                   '2024-03-10', NULL,          'preparing');

-- Reviews
INSERT INTO reviews (product_id, user_id, order_id, rating, title, body, is_verified, is_approved) VALUES
(1, 2, 1, 5, 'Amazing phone!',    'Best smartphone I have ever owned. Camera quality is outstanding!', TRUE, TRUE),
(2, 3, 2, 4, 'Great but pricey',  'Excellent phone but quite expensive for what you get.',             TRUE, TRUE),
(3, 4, 3, 5, 'Perfect for work',  'MacBook Pro M3 handles everything I throw at it with ease.',        TRUE, TRUE);

-- Wishlists
INSERT INTO wishlists (user_id, product_id) VALUES
(2, 3), (2, 6), (3, 1), (3, 4), (4, 2), (5, 3), (5, 5);

-- Cart
INSERT INTO cart (user_id, product_id, quantity) VALUES
(4, 1, 1), (4, 6, 2), (5, 2, 1);

-- Payments
INSERT INTO payments (order_id, transaction_id, gateway, amount, currency, status, paid_at) VALUES
(1, 'TXN_CC_2024_001', 'Stripe',  971.99,  'USD', 'success', '2024-01-14 12:00:00'),
(2, 'TXN_PP_2024_002', 'PayPal', 1310.99,  'USD', 'success', '2024-02-19 09:30:00'),
(3, 'TXN_DC_2024_003', 'Stripe', 2483.98,  'USD', 'success', '2024-03-01 15:00:00'),
(5, 'TXN_UPI_2024_005','Razorpay', 299.20, 'USD', 'success', '2024-03-05 11:00:00');
