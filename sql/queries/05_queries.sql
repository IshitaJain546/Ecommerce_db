-- ============================================================
-- OPTIMIZED SQL QUERIES
-- ============================================================

USE ecommerce_db;

-- ============================================================
-- Q1: Product listing with stock, avg rating, primary image
--     (Optimized: uses covering indexes + LEFT JOINs)
-- ============================================================
SELECT
    p.product_id,
    p.product_name,
    p.sku,
    p.base_price,
    b.brand_name,
    c.category_name,
    COALESCE(i.quantity_on_hand, 0)              AS stock,
    ROUND(AVG(r.rating), 1)                       AS avg_rating,
    COUNT(DISTINCT r.review_id)                   AS review_count,
    pi.image_url                                  AS primary_image
FROM products p
LEFT JOIN brands         b   ON p.brand_id    = b.brand_id
LEFT JOIN categories     c   ON p.category_id = c.category_id
LEFT JOIN inventory      i   ON p.product_id  = i.product_id
LEFT JOIN reviews        r   ON p.product_id  = r.product_id AND r.is_approved = TRUE
LEFT JOIN product_images pi  ON p.product_id  = pi.product_id AND pi.is_primary = TRUE
WHERE p.is_active = TRUE
GROUP BY p.product_id, p.product_name, p.sku, p.base_price, b.brand_name,
         c.category_name, i.quantity_on_hand, pi.image_url
ORDER BY p.created_at DESC
LIMIT 20 OFFSET 0;


-- ============================================================
-- Q2: Full-text product search with relevance score
-- ============================================================
SELECT
    p.product_id,
    p.product_name,
    p.base_price,
    MATCH(p.product_name, p.description) AGAINST ('iphone apple' IN BOOLEAN MODE) AS relevance_score
FROM products p
WHERE MATCH(p.product_name, p.description) AGAINST ('iphone apple' IN BOOLEAN MODE)
  AND p.is_active = TRUE
ORDER BY relevance_score DESC
LIMIT 10;


-- ============================================================
-- Q3: Customer order history with shipment tracking
-- ============================================================
SELECT
    o.order_id,
    o.created_at,
    o.order_status,
    o.payment_status,
    o.total_amount,
    GROUP_CONCAT(p.product_name ORDER BY p.product_name SEPARATOR ', ') AS products,
    SUM(oi.quantity)                                                      AS total_items,
    s.tracking_number,
    s.carrier,
    s.status AS shipment_status
FROM orders o
JOIN order_items  oi ON o.order_id = oi.order_id
JOIN products     p  ON oi.product_id = p.product_id
LEFT JOIN shipments s ON o.order_id = s.order_id
WHERE o.user_id = 2   -- parameterize
GROUP BY o.order_id, o.created_at, o.order_status, o.payment_status,
         o.total_amount, s.tracking_number, s.carrier, s.status
ORDER BY o.created_at DESC;


-- ============================================================
-- Q4: Top 10 best-selling products (by revenue)
-- ============================================================
SELECT
    p.product_id,
    p.product_name,
    p.sku,
    b.brand_name,
    SUM(oi.quantity)                         AS units_sold,
    SUM(oi.total_price)                      AS total_revenue,
    ROUND(AVG(r.rating), 1)                  AS avg_rating
FROM order_items oi
JOIN products p ON oi.product_id = p.product_id
JOIN orders   o ON oi.order_id   = o.order_id
LEFT JOIN brands b ON p.brand_id = b.brand_id
LEFT JOIN reviews r ON p.product_id = r.product_id AND r.is_approved = TRUE
WHERE o.order_status NOT IN ('cancelled', 'refunded')
GROUP BY p.product_id, p.product_name, p.sku, b.brand_name
ORDER BY total_revenue DESC
LIMIT 10;


-- ============================================================
-- Q5: Revenue by category (hierarchical)
-- ============================================================
WITH RECURSIVE category_tree AS (
    SELECT category_id, category_name, parent_id, category_name AS path
    FROM categories WHERE parent_id IS NULL
    UNION ALL
    SELECT c.category_id, c.category_name, c.parent_id,
           CONCAT(ct.path, ' > ', c.category_name)
    FROM categories c
    JOIN category_tree ct ON c.parent_id = ct.category_id
)
SELECT
    ct.path                     AS category_path,
    COUNT(DISTINCT o.order_id)  AS total_orders,
    SUM(oi.quantity)            AS units_sold,
    SUM(oi.total_price)         AS revenue
FROM category_tree ct
JOIN products   p  ON ct.category_id = p.category_id
JOIN order_items oi ON p.product_id = oi.product_id
JOIN orders     o  ON oi.order_id   = o.order_id
WHERE o.order_status NOT IN ('cancelled', 'refunded')
GROUP BY ct.category_id, ct.path
ORDER BY revenue DESC;


-- ============================================================
-- Q6: Low inventory alert with reorder suggestions
-- ============================================================
SELECT
    p.product_id,
    p.sku,
    p.product_name,
    b.brand_name,
    i.quantity_on_hand,
    i.reorder_point,
    i.reorder_quantity,
    CASE
        WHEN i.quantity_on_hand = 0           THEN 'OUT OF STOCK'
        WHEN i.quantity_on_hand <= i.reorder_point / 2 THEN 'CRITICAL'
        ELSE                                           'LOW'
    END AS stock_alert
FROM inventory i
JOIN products p ON i.product_id = p.product_id
LEFT JOIN brands b ON p.brand_id = b.brand_id
WHERE i.quantity_on_hand <= i.reorder_point AND p.is_active = TRUE
ORDER BY i.quantity_on_hand ASC;


-- ============================================================
-- Q7: Customer lifetime value (CLV)
-- ============================================================
SELECT
    u.user_id,
    CONCAT(u.first_name, ' ', u.last_name) AS customer_name,
    u.email,
    u.created_at                           AS member_since,
    COUNT(o.order_id)                      AS total_orders,
    SUM(o.total_amount)                    AS lifetime_value,
    ROUND(AVG(o.total_amount), 2)          AS avg_order_value,
    MAX(o.created_at)                      AS last_order_date,
    DATEDIFF(NOW(), MAX(o.created_at))     AS days_since_last_order
FROM users u
LEFT JOIN orders o ON u.user_id = o.user_id 
                   AND o.order_status NOT IN ('cancelled', 'refunded')
WHERE u.role_id = 1
GROUP BY u.user_id, u.first_name, u.last_name, u.email, u.created_at
ORDER BY lifetime_value DESC;


-- ============================================================
-- Q8: Monthly revenue trend (last 12 months)
-- ============================================================
SELECT
    DATE_FORMAT(o.created_at, '%Y-%m')   AS month,
    COUNT(DISTINCT o.order_id)            AS orders,
    COUNT(DISTINCT o.user_id)             AS unique_buyers,
    SUM(o.total_amount)                   AS revenue,
    SUM(o.discount_amount)                AS discounts_given,
    SUM(oi.quantity)                      AS units_sold
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.created_at >= DATE_SUB(NOW(), INTERVAL 12 MONTH)
  AND o.order_status NOT IN ('cancelled', 'refunded')
GROUP BY DATE_FORMAT(o.created_at, '%Y-%m')
ORDER BY month;


-- ============================================================
-- Q9: Product review summary with sentiment
-- ============================================================
SELECT
    p.product_id,
    p.product_name,
    COUNT(r.review_id)                                          AS total_reviews,
    ROUND(AVG(r.rating), 2)                                     AS avg_rating,
    SUM(CASE WHEN r.rating = 5 THEN 1 ELSE 0 END)               AS five_star,
    SUM(CASE WHEN r.rating = 4 THEN 1 ELSE 0 END)               AS four_star,
    SUM(CASE WHEN r.rating = 3 THEN 1 ELSE 0 END)               AS three_star,
    SUM(CASE WHEN r.rating <= 2 THEN 1 ELSE 0 END)              AS low_rated,
    ROUND(SUM(CASE WHEN r.rating >= 4 THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS positive_pct
FROM products p
LEFT JOIN reviews r ON p.product_id = r.product_id AND r.is_approved = TRUE
WHERE p.is_active = TRUE
GROUP BY p.product_id, p.product_name
HAVING total_reviews > 0
ORDER BY avg_rating DESC, total_reviews DESC;


-- ============================================================
-- Q10: Abandoned cart analysis
-- ============================================================
SELECT
    u.user_id,
    CONCAT(u.first_name, ' ', u.last_name) AS customer_name,
    u.email,
    COUNT(c.cart_id)                        AS items_in_cart,
    SUM(c.quantity * p.base_price)          AS cart_value,
    MAX(c.updated_at)                       AS last_activity
FROM cart c
JOIN users    u ON c.user_id   = u.user_id
JOIN products p ON c.product_id = p.product_id
WHERE c.updated_at < DATE_SUB(NOW(), INTERVAL 1 DAY)  -- abandoned > 24h
GROUP BY u.user_id, u.first_name, u.last_name, u.email
ORDER BY cart_value DESC;


-- ============================================================
-- Q11: Discount code performance report
-- ============================================================
SELECT
    dc.code,
    dc.discount_type,
    dc.discount_value,
    dc.uses_count,
    dc.max_uses,
    ROUND(dc.uses_count * 100.0 / NULLIF(dc.max_uses, 0), 1) AS utilization_pct,
    COALESCE(SUM(o.discount_amount), 0)                        AS total_savings_given,
    COALESCE(SUM(o.total_amount), 0)                           AS revenue_with_discount,
    dc.valid_until
FROM discount_codes dc
LEFT JOIN orders o ON dc.discount_id = o.discount_id
                   AND o.order_status NOT IN ('cancelled')
GROUP BY dc.discount_id, dc.code, dc.discount_type, dc.discount_value,
         dc.uses_count, dc.max_uses, dc.valid_until
ORDER BY dc.uses_count DESC;


-- ============================================================
-- Q12: Product inventory movement history (audit)
-- ============================================================
SELECT
    il.log_id,
    p.sku,
    p.product_name,
    il.change_type,
    il.quantity_change,
    il.quantity_after,
    il.reference_id AS order_id,
    il.notes,
    il.created_at
FROM inventory_logs il
JOIN products p ON il.product_id = p.product_id
WHERE il.product_id = 1   -- parameterize
ORDER BY il.created_at DESC
LIMIT 50;


-- ============================================================
-- Q13: Cross-sell recommendations (users who bought X also bought Y)
-- ============================================================
SELECT
    target_product.product_id,
    target_product.product_name,
    COUNT(DISTINCT paired_orders.order_id) AS co_purchase_count
FROM order_items base_item
JOIN order_items paired_item ON base_item.order_id = paired_item.order_id
                              AND base_item.product_id != paired_item.product_id
JOIN orders     paired_orders ON paired_item.order_id = paired_orders.order_id
JOIN products   target_product ON paired_item.product_id = target_product.product_id
WHERE base_item.product_id = 1   -- anchor product; parameterize
  AND paired_orders.order_status NOT IN ('cancelled', 'refunded')
GROUP BY target_product.product_id, target_product.product_name
ORDER BY co_purchase_count DESC
LIMIT 5;


-- ============================================================
-- Q14: New vs returning customer ratio by month
-- ============================================================
WITH first_orders AS (
    SELECT user_id, MIN(DATE(created_at)) AS first_order_date
    FROM orders WHERE order_status != 'cancelled'
    GROUP BY user_id
)
SELECT
    DATE_FORMAT(o.created_at, '%Y-%m') AS month,
    COUNT(DISTINCT CASE WHEN DATE(o.created_at) = fo.first_order_date THEN o.user_id END) AS new_customers,
    COUNT(DISTINCT CASE WHEN DATE(o.created_at) > fo.first_order_date  THEN o.user_id END) AS returning_customers
FROM orders o
JOIN first_orders fo ON o.user_id = fo.user_id
WHERE o.order_status != 'cancelled'
GROUP BY DATE_FORMAT(o.created_at, '%Y-%m')
ORDER BY month;


-- ============================================================
-- VIEWS for common reporting use-cases
-- ============================================================

-- View: vw_product_summary
CREATE OR REPLACE VIEW vw_product_summary AS
SELECT
    p.product_id, p.sku, p.product_name, p.base_price, p.is_active,
    b.brand_name,
    c.category_name,
    COALESCE(i.quantity_on_hand, 0) AS stock,
    ROUND(AVG(r.rating), 1)          AS avg_rating,
    COUNT(DISTINCT r.review_id)      AS review_count
FROM products p
LEFT JOIN brands     b ON p.brand_id    = b.brand_id
LEFT JOIN categories c ON p.category_id = c.category_id
LEFT JOIN inventory  i ON p.product_id  = i.product_id
LEFT JOIN reviews    r ON p.product_id  = r.product_id AND r.is_approved = TRUE
GROUP BY p.product_id, p.sku, p.product_name, p.base_price, p.is_active,
         b.brand_name, c.category_name, i.quantity_on_hand;

-- View: vw_order_summary
CREATE OR REPLACE VIEW vw_order_summary AS
SELECT
    o.order_id, o.user_id, o.order_status, o.payment_status,
    CONCAT(u.first_name, ' ', u.last_name) AS customer_name,
    u.email,
    o.total_amount, o.created_at,
    COUNT(oi.item_id) AS item_count,
    s.tracking_number, s.carrier
FROM orders o
JOIN users       u  ON o.user_id  = u.user_id
LEFT JOIN order_items oi ON o.order_id = oi.order_id
LEFT JOIN shipments   s  ON o.order_id = s.order_id
GROUP BY o.order_id, o.user_id, o.order_status, o.payment_status,
         u.first_name, u.last_name, u.email, o.total_amount, o.created_at,
         s.tracking_number, s.carrier;
