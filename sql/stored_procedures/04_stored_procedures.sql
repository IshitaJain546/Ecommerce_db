-- ============================================================
-- STORED PROCEDURES
-- ============================================================

USE ecommerce_db;

DELIMITER $$

-- ============================================================
-- SP 1: Place an order
--   - Validates discount code
--   - Creates order + order items
--   - Inventory is handled by trigger
-- ============================================================
CREATE PROCEDURE sp_place_order(
    IN  p_user_id           INT UNSIGNED,
    IN  p_ship_address_id   INT UNSIGNED,
    IN  p_bill_address_id   INT UNSIGNED,
    IN  p_payment_method    VARCHAR(20),
    IN  p_discount_code     VARCHAR(50),
    OUT p_order_id          INT UNSIGNED,
    OUT p_message           VARCHAR(255)
)
BEGIN
    DECLARE v_discount_id       INT UNSIGNED DEFAULT NULL;
    DECLARE v_discount_type     VARCHAR(20);
    DECLARE v_discount_value    DECIMAL(10,2) DEFAULT 0;
    DECLARE v_min_order         DECIMAL(12,2) DEFAULT 0;
    DECLARE v_subtotal          DECIMAL(12,2) DEFAULT 0;
    DECLARE v_discount_amount   DECIMAL(12,2) DEFAULT 0;
    DECLARE v_shipping          DECIMAL(12,2) DEFAULT 10.00;
    DECLARE v_tax_rate          DECIMAL(5,4)  DEFAULT 0.08;
    DECLARE v_tax               DECIMAL(12,2);
    DECLARE v_total             DECIMAL(12,2);
    DECLARE v_cart_count        INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_message = 'Order placement failed due to an internal error.';
        SET p_order_id = NULL;
    END;

    START TRANSACTION;

    -- Validate cart is not empty
    SELECT COUNT(*), COALESCE(SUM(c.quantity * p.base_price), 0)
    INTO v_cart_count, v_subtotal
    FROM cart c
    JOIN products p ON c.product_id = p.product_id
    WHERE c.user_id = p_user_id AND p.is_active = TRUE;

    IF v_cart_count = 0 THEN
        ROLLBACK;
        SET p_message = 'Cart is empty or contains no active products.';
        SET p_order_id = NULL;
        LEAVE sp_place_order;  -- Not valid MySQL; use a label
    END IF;

    -- Validate discount code
    IF p_discount_code IS NOT NULL AND p_discount_code != '' THEN
        SELECT discount_id, discount_type, discount_value, min_order_amount
        INTO v_discount_id, v_discount_type, v_discount_value, v_min_order
        FROM discount_codes
        WHERE code = p_discount_code
          AND is_active = TRUE
          AND NOW() BETWEEN valid_from AND valid_until
          AND (max_uses IS NULL OR uses_count < max_uses);

        IF v_discount_id IS NULL THEN
            ROLLBACK;
            SET p_message = 'Invalid or expired discount code.';
            SET p_order_id = NULL;
        ELSE
            IF v_subtotal < v_min_order THEN
                ROLLBACK;
                SET p_message = CONCAT('Minimum order amount for this discount is ', v_min_order);
                SET p_order_id = NULL;
            ELSE
                IF v_discount_type = 'percentage' THEN
                    SET v_discount_amount = v_subtotal * (v_discount_value / 100);
                ELSE
                    SET v_discount_amount = v_discount_value;
                END IF;
            END IF;
        END IF;
    END IF;

    -- Calculate final amounts
    SET v_tax    = (v_subtotal - v_discount_amount) * v_tax_rate;
    SET v_total  = v_subtotal - v_discount_amount + v_shipping + v_tax;

    -- Create order
    INSERT INTO orders (user_id, discount_id, shipping_address_id, billing_address_id,
                        payment_method, subtotal, discount_amount, shipping_cost, tax_amount, total_amount)
    VALUES (p_user_id, v_discount_id, p_ship_address_id, p_bill_address_id,
            p_payment_method, v_subtotal, v_discount_amount, v_shipping, v_tax, v_total);

    SET p_order_id = LAST_INSERT_ID();

    -- Move cart items into order_items
    INSERT INTO order_items (order_id, product_id, quantity, unit_price)
    SELECT p_order_id, c.product_id, c.quantity, p.base_price
    FROM cart c
    JOIN products p ON c.product_id = p.product_id
    WHERE c.user_id = p_user_id AND p.is_active = TRUE;

    -- Clear cart
    DELETE FROM cart WHERE user_id = p_user_id;

    COMMIT;
    SET p_message = 'Order placed successfully.';
END$$

-- ============================================================
-- SP 2: Update order status with validation
-- ============================================================
CREATE PROCEDURE sp_update_order_status(
    IN  p_order_id   INT UNSIGNED,
    IN  p_new_status VARCHAR(20),
    IN  p_admin_id   INT UNSIGNED,
    OUT p_success    BOOLEAN,
    OUT p_message    VARCHAR(255)
)
BEGIN
    DECLARE v_current_status VARCHAR(20);
    DECLARE v_role_id TINYINT UNSIGNED;
    
    -- Validate admin
    SELECT role_id INTO v_role_id FROM users WHERE user_id = p_admin_id;
    IF v_role_id != 2 THEN
        SET p_success = FALSE;
        SET p_message = 'Unauthorized: Only admins can update order status.';
        LEAVE sp_update_order_status;
    END IF;
    
    SELECT order_status INTO v_current_status FROM orders WHERE order_id = p_order_id;
    
    IF v_current_status IS NULL THEN
        SET p_success = FALSE;
        SET p_message = 'Order not found.';
    ELSEIF v_current_status IN ('delivered', 'refunded') THEN
        SET p_success = FALSE;
        SET p_message = CONCAT('Cannot change status from ', v_current_status);
    ELSE
        UPDATE orders
        SET order_status = p_new_status,
            shipped_at   = CASE WHEN p_new_status = 'shipped'   THEN NOW() ELSE shipped_at END,
            delivered_at = CASE WHEN p_new_status = 'delivered' THEN NOW() ELSE delivered_at END
        WHERE order_id = p_order_id;
        
        SET p_success = TRUE;
        SET p_message = CONCAT('Order status updated to ', p_new_status);
    END IF;
END$$

-- ============================================================
-- SP 3: Restock inventory
-- ============================================================
CREATE PROCEDURE sp_restock_inventory(
    IN  p_product_id INT UNSIGNED,
    IN  p_quantity   INT,
    IN  p_admin_id   INT UNSIGNED,
    OUT p_new_stock  INT,
    OUT p_message    VARCHAR(255)
)
BEGIN
    IF p_quantity <= 0 THEN
        SET p_message = 'Quantity must be positive.';
        SET p_new_stock = -1;
    ELSE
        UPDATE inventory
        SET quantity_on_hand = quantity_on_hand + p_quantity,
            last_restocked   = NOW()
        WHERE product_id = p_product_id;

        SELECT quantity_on_hand INTO p_new_stock
        FROM inventory WHERE product_id = p_product_id;

        SET p_message = CONCAT('Restocked. New quantity: ', p_new_stock);
    END IF;
END$$

-- ============================================================
-- SP 4: Get user order history
-- ============================================================
CREATE PROCEDURE sp_get_user_orders(
    IN p_user_id  INT UNSIGNED,
    IN p_limit    INT,
    IN p_offset   INT
)
BEGIN
    SELECT 
        o.order_id,
        o.order_status,
        o.payment_status,
        o.total_amount,
        o.created_at,
        COUNT(oi.item_id) AS item_count,
        s.tracking_number,
        s.carrier,
        s.status AS shipment_status
    FROM orders o
    LEFT JOIN order_items oi ON o.order_id = oi.order_id
    LEFT JOIN shipments   s  ON o.order_id = s.order_id
    WHERE o.user_id = p_user_id
    GROUP BY o.order_id, s.tracking_number, s.carrier, s.status
    ORDER BY o.created_at DESC
    LIMIT p_limit OFFSET p_offset;
END$$

-- ============================================================
-- SP 5: Search products with filters
-- ============================================================
CREATE PROCEDURE sp_search_products(
    IN p_keyword     VARCHAR(255),
    IN p_category_id INT UNSIGNED,
    IN p_brand_id    INT UNSIGNED,
    IN p_min_price   DECIMAL(12,2),
    IN p_max_price   DECIMAL(12,2),
    IN p_sort_by     VARCHAR(30),   -- 'price_asc','price_desc','rating','newest'
    IN p_limit       INT,
    IN p_offset      INT
)
BEGIN
    SET @sql = CONCAT(
        'SELECT p.product_id, p.product_name, p.base_price, p.slug, ',
        '       b.brand_name, c.category_name, ',
        '       COALESCE(i.quantity_on_hand, 0) AS stock, ',
        '       ROUND(AVG(r.rating),1) AS avg_rating, ',
        '       COUNT(DISTINCT r.review_id) AS review_count, ',
        '       pi.image_url AS primary_image ',
        'FROM products p ',
        'LEFT JOIN brands b       ON p.brand_id    = b.brand_id ',
        'LEFT JOIN categories c   ON p.category_id = c.category_id ',
        'LEFT JOIN inventory i    ON p.product_id  = i.product_id ',
        'LEFT JOIN reviews r      ON p.product_id  = r.product_id AND r.is_approved = TRUE ',
        'LEFT JOIN product_images pi ON p.product_id = pi.product_id AND pi.is_primary = TRUE ',
        'WHERE p.is_active = TRUE '
    );

    IF p_keyword IS NOT NULL AND p_keyword != '' THEN
        SET @sql = CONCAT(@sql, 'AND MATCH(p.product_name, p.description) AGAINST(', QUOTE(p_keyword), ' IN BOOLEAN MODE) ');
    END IF;
    IF p_category_id IS NOT NULL THEN
        SET @sql = CONCAT(@sql, 'AND p.category_id = ', p_category_id, ' ');
    END IF;
    IF p_brand_id IS NOT NULL THEN
        SET @sql = CONCAT(@sql, 'AND p.brand_id = ', p_brand_id, ' ');
    END IF;
    IF p_min_price IS NOT NULL THEN
        SET @sql = CONCAT(@sql, 'AND p.base_price >= ', p_min_price, ' ');
    END IF;
    IF p_max_price IS NOT NULL THEN
        SET @sql = CONCAT(@sql, 'AND p.base_price <= ', p_max_price, ' ');
    END IF;

    SET @sql = CONCAT(@sql, 'GROUP BY p.product_id, b.brand_name, c.category_name, i.quantity_on_hand, pi.image_url ');

    CASE p_sort_by
        WHEN 'price_asc'  THEN SET @sql = CONCAT(@sql, 'ORDER BY p.base_price ASC ');
        WHEN 'price_desc' THEN SET @sql = CONCAT(@sql, 'ORDER BY p.base_price DESC ');
        WHEN 'rating'     THEN SET @sql = CONCAT(@sql, 'ORDER BY avg_rating DESC ');
        ELSE                   SET @sql = CONCAT(@sql, 'ORDER BY p.created_at DESC ');
    END CASE;

    SET @sql = CONCAT(@sql, 'LIMIT ', p_limit, ' OFFSET ', p_offset);

    PREPARE stmt FROM @sql;
    EXECUTE stmt;
    DEALLOCATE PREPARE stmt;
END$$

-- ============================================================
-- SP 6: Apply discount code (validate + return details)
-- ============================================================
CREATE PROCEDURE sp_validate_discount(
    IN  p_code        VARCHAR(50),
    IN  p_subtotal    DECIMAL(12,2),
    OUT p_discount_id INT UNSIGNED,
    OUT p_discount_amount DECIMAL(12,2),
    OUT p_message     VARCHAR(255)
)
BEGIN
    DECLARE v_type  VARCHAR(20);
    DECLARE v_value DECIMAL(10,2);
    DECLARE v_min   DECIMAL(12,2);

    SELECT discount_id, discount_type, discount_value, min_order_amount
    INTO p_discount_id, v_type, v_value, v_min
    FROM discount_codes
    WHERE code = p_code
      AND is_active = TRUE
      AND NOW() BETWEEN valid_from AND valid_until
      AND (max_uses IS NULL OR uses_count < max_uses);

    IF p_discount_id IS NULL THEN
        SET p_discount_amount = 0;
        SET p_message = 'Invalid, expired, or fully used discount code.';
    ELSEIF p_subtotal < v_min THEN
        SET p_discount_id = NULL;
        SET p_discount_amount = 0;
        SET p_message = CONCAT('Minimum order amount required: ', v_min);
    ELSE
        SET p_discount_amount = IF(v_type = 'percentage', p_subtotal * v_value / 100, v_value);
        SET p_message = CONCAT('Discount applied: -', p_discount_amount);
    END IF;
END$$

-- ============================================================
-- SP 7: Generate sales report
-- ============================================================
CREATE PROCEDURE sp_sales_report(
    IN p_start_date DATE,
    IN p_end_date   DATE
)
BEGIN
    SELECT
        DATE(o.created_at)                      AS order_date,
        COUNT(DISTINCT o.order_id)               AS total_orders,
        COUNT(DISTINCT o.user_id)                AS unique_customers,
        SUM(oi.quantity)                         AS units_sold,
        SUM(o.subtotal)                          AS gross_revenue,
        SUM(o.discount_amount)                   AS total_discounts,
        SUM(o.total_amount)                      AS net_revenue,
        ROUND(AVG(o.total_amount), 2)            AS avg_order_value
    FROM orders o
    JOIN order_items oi ON o.order_id = oi.order_id
    WHERE DATE(o.created_at) BETWEEN p_start_date AND p_end_date
      AND o.order_status NOT IN ('cancelled', 'refunded')
    GROUP BY DATE(o.created_at)
    ORDER BY order_date;
END$$

-- ============================================================
-- SP 8: Get low-stock alerts
-- ============================================================
CREATE PROCEDURE sp_low_stock_alert()
BEGIN
    SELECT
        p.product_id,
        p.sku,
        p.product_name,
        i.quantity_on_hand,
        i.reorder_point,
        i.reorder_quantity,
        (i.reorder_point - i.quantity_on_hand) AS units_below_reorder
    FROM inventory i
    JOIN products p ON i.product_id = p.product_id
    WHERE i.quantity_on_hand <= i.reorder_point
      AND p.is_active = TRUE
    ORDER BY (i.reorder_point - i.quantity_on_hand) DESC;
END$$

DELIMITER ;
