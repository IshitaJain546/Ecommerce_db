-- ============================================================
-- E-COMMERCE DATABASE SCHEMA (3NF Normalized)
-- Database: ecommerce_db
-- Author: E-Commerce DB Project
-- Version: 1.0.0
-- ============================================================

CREATE DATABASE IF NOT EXISTS ecommerce_db
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE ecommerce_db;

-- ============================================================
-- TABLE: countries
-- ============================================================
CREATE TABLE countries (
    country_id    INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    country_code  CHAR(2)      NOT NULL UNIQUE,
    country_name  VARCHAR(100) NOT NULL,
    created_at    TIMESTAMP    DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- ============================================================
-- TABLE: states
-- ============================================================
CREATE TABLE states (
    state_id    INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    country_id  INT UNSIGNED NOT NULL,
    state_code  VARCHAR(10)  NOT NULL,
    state_name  VARCHAR(100) NOT NULL,
    UNIQUE KEY uq_state (country_id, state_code),
    CONSTRAINT fk_state_country FOREIGN KEY (country_id) REFERENCES countries(country_id)
) ENGINE=InnoDB;

-- ============================================================
-- TABLE: cities
-- ============================================================
CREATE TABLE cities (
    city_id    INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    state_id   INT UNSIGNED NOT NULL,
    city_name  VARCHAR(100) NOT NULL,
    CONSTRAINT fk_city_state FOREIGN KEY (state_id) REFERENCES states(state_id)
) ENGINE=InnoDB;

-- ============================================================
-- TABLE: roles
-- ============================================================
CREATE TABLE roles (
    role_id    TINYINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    role_name  VARCHAR(50) NOT NULL UNIQUE,  -- 'customer','admin','vendor'
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- ============================================================
-- TABLE: users
-- ============================================================
CREATE TABLE users (
    user_id       INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    role_id       TINYINT UNSIGNED NOT NULL DEFAULT 1,
    first_name    VARCHAR(100) NOT NULL,
    last_name     VARCHAR(100) NOT NULL,
    email         VARCHAR(255) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    phone         VARCHAR(20),
    date_of_birth DATE,
    is_active     BOOLEAN      NOT NULL DEFAULT TRUE,
    email_verified BOOLEAN     NOT NULL DEFAULT FALSE,
    created_at    TIMESTAMP    DEFAULT CURRENT_TIMESTAMP,
    updated_at    TIMESTAMP    DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_users_email (email),
    INDEX idx_users_role  (role_id),
    CONSTRAINT fk_users_role FOREIGN KEY (role_id) REFERENCES roles(role_id)
) ENGINE=InnoDB;

-- ============================================================
-- TABLE: user_addresses
-- ============================================================
CREATE TABLE user_addresses (
    address_id    INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    user_id       INT UNSIGNED NOT NULL,
    city_id       INT UNSIGNED NOT NULL,
    address_line1 VARCHAR(255) NOT NULL,
    address_line2 VARCHAR(255),
    postal_code   VARCHAR(20)  NOT NULL,
    address_type  ENUM('shipping','billing','both') NOT NULL DEFAULT 'both',
    is_default    BOOLEAN NOT NULL DEFAULT FALSE,
    created_at    TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_addr_user (user_id),
    CONSTRAINT fk_addr_user FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    CONSTRAINT fk_addr_city FOREIGN KEY (city_id) REFERENCES cities(city_id)
) ENGINE=InnoDB;

-- ============================================================
-- TABLE: categories
-- ============================================================
CREATE TABLE categories (
    category_id   INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    parent_id     INT UNSIGNED,
    category_name VARCHAR(100) NOT NULL,
    slug          VARCHAR(120) NOT NULL UNIQUE,
    description   TEXT,
    is_active     BOOLEAN NOT NULL DEFAULT TRUE,
    created_at    TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_cat_parent (parent_id),
    CONSTRAINT fk_cat_parent FOREIGN KEY (parent_id) REFERENCES categories(category_id)
) ENGINE=InnoDB;

-- ============================================================
-- TABLE: brands
-- ============================================================
CREATE TABLE brands (
    brand_id    INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    brand_name  VARCHAR(100) NOT NULL UNIQUE,
    logo_url    VARCHAR(500),
    website_url VARCHAR(500),
    is_active   BOOLEAN NOT NULL DEFAULT TRUE,
    created_at  TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- ============================================================
-- TABLE: products
-- ============================================================
CREATE TABLE products (
    product_id    INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    category_id   INT UNSIGNED NOT NULL,
    brand_id      INT UNSIGNED,
    sku           VARCHAR(100) NOT NULL UNIQUE,
    product_name  VARCHAR(255) NOT NULL,
    slug          VARCHAR(300) NOT NULL UNIQUE,
    description   TEXT,
    base_price    DECIMAL(12,2) NOT NULL CHECK (base_price >= 0),
    weight_kg     DECIMAL(8,3),
    is_active     BOOLEAN NOT NULL DEFAULT TRUE,
    created_at    TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at    TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_prod_category (category_id),
    INDEX idx_prod_brand     (brand_id),
    INDEX idx_prod_sku       (sku),
    FULLTEXT INDEX ft_prod_name_desc (product_name, description),
    CONSTRAINT fk_prod_category FOREIGN KEY (category_id) REFERENCES categories(category_id),
    CONSTRAINT fk_prod_brand     FOREIGN KEY (brand_id)    REFERENCES brands(brand_id)
) ENGINE=InnoDB;

-- ============================================================
-- TABLE: product_attributes  (EAV for flexible attributes)
-- ============================================================
CREATE TABLE attribute_definitions (
    attr_def_id  INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    attr_name    VARCHAR(100) NOT NULL UNIQUE,  -- 'color','size','material'
    attr_type    ENUM('text','number','boolean','date') NOT NULL DEFAULT 'text'
) ENGINE=InnoDB;

CREATE TABLE product_attributes (
    attr_id     INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    product_id  INT UNSIGNED NOT NULL,
    attr_def_id INT UNSIGNED NOT NULL,
    attr_value  VARCHAR(500) NOT NULL,
    UNIQUE KEY uq_prod_attr (product_id, attr_def_id),
    CONSTRAINT fk_pa_product  FOREIGN KEY (product_id)  REFERENCES products(product_id) ON DELETE CASCADE,
    CONSTRAINT fk_pa_attr_def FOREIGN KEY (attr_def_id) REFERENCES attribute_definitions(attr_def_id)
) ENGINE=InnoDB;

-- ============================================================
-- TABLE: product_images
-- ============================================================
CREATE TABLE product_images (
    image_id    INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    product_id  INT UNSIGNED NOT NULL,
    image_url   VARCHAR(500) NOT NULL,
    alt_text    VARCHAR(255),
    sort_order  TINYINT UNSIGNED NOT NULL DEFAULT 0,
    is_primary  BOOLEAN NOT NULL DEFAULT FALSE,
    INDEX idx_img_product (product_id),
    CONSTRAINT fk_img_product FOREIGN KEY (product_id) REFERENCES products(product_id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ============================================================
-- TABLE: inventory
-- ============================================================
CREATE TABLE inventory (
    inventory_id     INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    product_id       INT UNSIGNED NOT NULL UNIQUE,
    quantity_on_hand INT NOT NULL DEFAULT 0 CHECK (quantity_on_hand >= 0),
    reorder_point    INT NOT NULL DEFAULT 10,
    reorder_quantity INT NOT NULL DEFAULT 50,
    last_restocked   TIMESTAMP,
    updated_at       TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_inv_product FOREIGN KEY (product_id) REFERENCES products(product_id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ============================================================
-- TABLE: inventory_logs  (audit trail)
-- ============================================================
CREATE TABLE inventory_logs (
    log_id       BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    product_id   INT UNSIGNED NOT NULL,
    change_type  ENUM('restock','sale','return','adjustment','reserved') NOT NULL,
    quantity_change INT NOT NULL,
    quantity_after  INT NOT NULL,
    reference_id    INT UNSIGNED,          -- order_id or null
    notes           VARCHAR(255),
    created_at   TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    created_by   INT UNSIGNED,             -- user_id
    INDEX idx_invlog_product (product_id),
    INDEX idx_invlog_created (created_at),
    CONSTRAINT fk_invlog_product FOREIGN KEY (product_id) REFERENCES products(product_id)
) ENGINE=InnoDB;

-- ============================================================
-- TABLE: discount_codes
-- ============================================================
CREATE TABLE discount_codes (
    discount_id      INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    code             VARCHAR(50)  NOT NULL UNIQUE,
    discount_type    ENUM('percentage','fixed') NOT NULL,
    discount_value   DECIMAL(10,2) NOT NULL CHECK (discount_value > 0),
    min_order_amount DECIMAL(12,2) DEFAULT 0,
    max_uses         INT UNSIGNED,
    uses_count       INT UNSIGNED NOT NULL DEFAULT 0,
    valid_from       TIMESTAMP    NOT NULL,
    valid_until      TIMESTAMP    NOT NULL,
    is_active        BOOLEAN      NOT NULL DEFAULT TRUE,
    created_at       TIMESTAMP    DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_disc_code (code)
) ENGINE=InnoDB;

-- ============================================================
-- TABLE: orders
-- ============================================================
CREATE TABLE orders (
    order_id          INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    user_id           INT UNSIGNED NOT NULL,
    discount_id       INT UNSIGNED,
    shipping_address_id INT UNSIGNED NOT NULL,
    billing_address_id  INT UNSIGNED NOT NULL,
    order_status      ENUM('pending','confirmed','processing','shipped','delivered','cancelled','refunded')
                      NOT NULL DEFAULT 'pending',
    payment_status    ENUM('pending','paid','failed','refunded') NOT NULL DEFAULT 'pending',
    payment_method    ENUM('credit_card','debit_card','paypal','upi','cod','wallet') NOT NULL,
    subtotal          DECIMAL(12,2) NOT NULL CHECK (subtotal >= 0),
    discount_amount   DECIMAL(12,2) NOT NULL DEFAULT 0,
    shipping_cost     DECIMAL(12,2) NOT NULL DEFAULT 0,
    tax_amount        DECIMAL(12,2) NOT NULL DEFAULT 0,
    total_amount      DECIMAL(12,2) NOT NULL CHECK (total_amount >= 0),
    notes             TEXT,
    shipped_at        TIMESTAMP,
    delivered_at      TIMESTAMP,
    created_at        TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at        TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_orders_user   (user_id),
    INDEX idx_orders_status (order_status),
    INDEX idx_orders_created (created_at),
    CONSTRAINT fk_orders_user     FOREIGN KEY (user_id)    REFERENCES users(user_id),
    CONSTRAINT fk_orders_discount FOREIGN KEY (discount_id) REFERENCES discount_codes(discount_id),
    CONSTRAINT fk_orders_ship_addr FOREIGN KEY (shipping_address_id) REFERENCES user_addresses(address_id),
    CONSTRAINT fk_orders_bill_addr FOREIGN KEY (billing_address_id)  REFERENCES user_addresses(address_id)
) ENGINE=InnoDB;

-- ============================================================
-- TABLE: order_items
-- ============================================================
CREATE TABLE order_items (
    item_id      INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    order_id     INT UNSIGNED NOT NULL,
    product_id   INT UNSIGNED NOT NULL,
    quantity     INT UNSIGNED NOT NULL CHECK (quantity > 0),
    unit_price   DECIMAL(12,2) NOT NULL CHECK (unit_price >= 0),
    total_price  DECIMAL(12,2) GENERATED ALWAYS AS (quantity * unit_price) STORED,
    INDEX idx_oi_order   (order_id),
    INDEX idx_oi_product (product_id),
    CONSTRAINT fk_oi_order   FOREIGN KEY (order_id)   REFERENCES orders(order_id) ON DELETE CASCADE,
    CONSTRAINT fk_oi_product FOREIGN KEY (product_id) REFERENCES products(product_id)
) ENGINE=InnoDB;

-- ============================================================
-- TABLE: shipments
-- ============================================================
CREATE TABLE shipments (
    shipment_id      INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    order_id         INT UNSIGNED NOT NULL,
    tracking_number  VARCHAR(100),
    carrier          VARCHAR(100),
    shipped_at       TIMESTAMP,
    estimated_delivery TIMESTAMP,
    actual_delivery  TIMESTAMP,
    status           ENUM('preparing','shipped','in_transit','out_for_delivery','delivered','returned')
                     NOT NULL DEFAULT 'preparing',
    created_at       TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_ship_order (order_id),
    CONSTRAINT fk_ship_order FOREIGN KEY (order_id) REFERENCES orders(order_id)
) ENGINE=InnoDB;

-- ============================================================
-- TABLE: reviews
-- ============================================================
CREATE TABLE reviews (
    review_id   INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    product_id  INT UNSIGNED NOT NULL,
    user_id     INT UNSIGNED NOT NULL,
    order_id    INT UNSIGNED NOT NULL,
    rating      TINYINT UNSIGNED NOT NULL CHECK (rating BETWEEN 1 AND 5),
    title       VARCHAR(255),
    body        TEXT,
    is_verified BOOLEAN NOT NULL DEFAULT FALSE,
    is_approved BOOLEAN NOT NULL DEFAULT FALSE,
    created_at  TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uq_review_user_product_order (user_id, product_id, order_id),
    INDEX idx_rev_product (product_id),
    CONSTRAINT fk_rev_product FOREIGN KEY (product_id) REFERENCES products(product_id),
    CONSTRAINT fk_rev_user    FOREIGN KEY (user_id)    REFERENCES users(user_id),
    CONSTRAINT fk_rev_order   FOREIGN KEY (order_id)   REFERENCES orders(order_id)
) ENGINE=InnoDB;

-- ============================================================
-- TABLE: wishlists
-- ============================================================
CREATE TABLE wishlists (
    wishlist_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    user_id     INT UNSIGNED NOT NULL,
    product_id  INT UNSIGNED NOT NULL,
    added_at    TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uq_wishlist (user_id, product_id),
    CONSTRAINT fk_wl_user    FOREIGN KEY (user_id)    REFERENCES users(user_id) ON DELETE CASCADE,
    CONSTRAINT fk_wl_product FOREIGN KEY (product_id) REFERENCES products(product_id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ============================================================
-- TABLE: cart (session-based)
-- ============================================================
CREATE TABLE cart (
    cart_id    INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    user_id    INT UNSIGNED NOT NULL,
    product_id INT UNSIGNED NOT NULL,
    quantity   INT UNSIGNED NOT NULL DEFAULT 1 CHECK (quantity > 0),
    added_at   TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY uq_cart (user_id, product_id),
    CONSTRAINT fk_cart_user    FOREIGN KEY (user_id)    REFERENCES users(user_id) ON DELETE CASCADE,
    CONSTRAINT fk_cart_product FOREIGN KEY (product_id) REFERENCES products(product_id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ============================================================
-- TABLE: payments
-- ============================================================
CREATE TABLE payments (
    payment_id         INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    order_id           INT UNSIGNED NOT NULL,
    transaction_id     VARCHAR(255) UNIQUE,
    gateway            VARCHAR(100) NOT NULL,
    amount             DECIMAL(12,2) NOT NULL,
    currency           CHAR(3) NOT NULL DEFAULT 'USD',
    status             ENUM('initiated','success','failed','refunded') NOT NULL,
    gateway_response   JSON,
    paid_at            TIMESTAMP,
    created_at         TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_pay_order (order_id),
    CONSTRAINT fk_pay_order FOREIGN KEY (order_id) REFERENCES orders(order_id)
) ENGINE=InnoDB;
