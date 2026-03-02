-- ============================================================
-- TRIGGERS
-- ============================================================

USE ecommerce_db;

DELIMITER $$

-- ============================================================
-- TRIGGER 1: Reduce inventory when order item is inserted
-- ============================================================
CREATE TRIGGER trg_reduce_inventory_on_order
AFTER INSERT ON order_items
FOR EACH ROW
BEGIN
    DECLARE v_stock INT;

    -- Check current stock
    SELECT quantity_on_hand INTO v_stock
    FROM inventory WHERE product_id = NEW.product_id;

    IF v_stock < NEW.quantity THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Insufficient inventory for this product.';
    END IF;

    -- Deduct from inventory
    UPDATE inventory
    SET quantity_on_hand = quantity_on_hand - NEW.quantity
    WHERE product_id = NEW.product_id;

    -- Log the change
    INSERT INTO inventory_logs (product_id, change_type, quantity_change, quantity_after, reference_id, notes)
    SELECT NEW.product_id, 'sale', -NEW.quantity, quantity_on_hand, NEW.order_id, 'Auto-deducted on order placement'
    FROM inventory WHERE product_id = NEW.product_id;
END$$

-- ============================================================
-- TRIGGER 2: Restore inventory when order is cancelled/refunded
-- ============================================================
CREATE TRIGGER trg_restore_inventory_on_cancel
AFTER UPDATE ON orders
FOR EACH ROW
BEGIN
    IF NEW.order_status IN ('cancelled', 'refunded') 
       AND OLD.order_status NOT IN ('cancelled', 'refunded') THEN

        -- Restore inventory for all items
        UPDATE inventory i
        JOIN order_items oi ON i.product_id = oi.product_id
        SET i.quantity_on_hand = i.quantity_on_hand + oi.quantity
        WHERE oi.order_id = NEW.order_id;

        -- Log restoration
        INSERT INTO inventory_logs (product_id, change_type, quantity_change, quantity_after, reference_id, notes)
        SELECT oi.product_id, 'return', oi.quantity, i.quantity_on_hand, NEW.order_id,
               CONCAT('Restored on order status change to: ', NEW.order_status)
        FROM order_items oi
        JOIN inventory i ON oi.product_id = i.product_id
        WHERE oi.order_id = NEW.order_id;
    END IF;
END$$

-- ============================================================
-- TRIGGER 3: Update discount uses_count when order is placed
-- ============================================================
CREATE TRIGGER trg_increment_discount_uses
AFTER INSERT ON orders
FOR EACH ROW
BEGIN
    IF NEW.discount_id IS NOT NULL THEN
        UPDATE discount_codes
        SET uses_count = uses_count + 1
        WHERE discount_id = NEW.discount_id;
    END IF;
END$$

-- ============================================================
-- TRIGGER 4: Prevent duplicate primary images per product
-- ============================================================
CREATE TRIGGER trg_single_primary_image
BEFORE INSERT ON product_images
FOR EACH ROW
BEGIN
    IF NEW.is_primary = TRUE THEN
        UPDATE product_images
        SET is_primary = FALSE
        WHERE product_id = NEW.product_id AND is_primary = TRUE;
    END IF;
END$$

-- ============================================================
-- TRIGGER 5: Auto-verify review if user purchased the product
-- ============================================================
CREATE TRIGGER trg_auto_verify_review
BEFORE INSERT ON reviews
FOR EACH ROW
BEGIN
    DECLARE v_count INT;
    
    SELECT COUNT(*) INTO v_count
    FROM order_items oi
    JOIN orders o ON oi.order_id = o.order_id
    WHERE o.user_id = NEW.user_id
      AND oi.product_id = NEW.product_id
      AND o.order_status = 'delivered';

    IF v_count > 0 THEN
        SET NEW.is_verified = TRUE;
    END IF;
END$$

-- ============================================================
-- TRIGGER 6: Log inventory restock
-- ============================================================
CREATE TRIGGER trg_log_inventory_restock
AFTER UPDATE ON inventory
FOR EACH ROW
BEGIN
    IF NEW.quantity_on_hand > OLD.quantity_on_hand THEN
        INSERT INTO inventory_logs (product_id, change_type, quantity_change, quantity_after, notes)
        VALUES (NEW.product_id, 'restock', NEW.quantity_on_hand - OLD.quantity_on_hand, 
                NEW.quantity_on_hand, 'Manual restock');
    END IF;
END$$

-- ============================================================
-- TRIGGER 7: Prevent orders for inactive products
-- ============================================================
CREATE TRIGGER trg_block_inactive_product_order
BEFORE INSERT ON order_items
FOR EACH ROW
BEGIN
    DECLARE v_active BOOLEAN;
    
    SELECT is_active INTO v_active
    FROM products WHERE product_id = NEW.product_id;
    
    IF v_active = FALSE THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Cannot add inactive product to order.';
    END IF;
END$$

-- ============================================================
-- TRIGGER 8: Validate order total on insert
-- ============================================================
CREATE TRIGGER trg_validate_order_total
BEFORE INSERT ON orders
FOR EACH ROW
BEGIN
    DECLARE expected_total DECIMAL(12,2);
    SET expected_total = NEW.subtotal - NEW.discount_amount + NEW.shipping_cost + NEW.tax_amount;
    
    IF ABS(NEW.total_amount - expected_total) > 0.01 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Order total does not match calculated amount.';
    END IF;
END$$

DELIMITER ;
