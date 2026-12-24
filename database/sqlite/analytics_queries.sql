-- SQLite counterparts to sql/analytics_queries.sql (MySQL deployment version).
-- Requires SQLite 3.25+ for window functions.

-- 01. Active customers.
SELECT customer_id, full_name, email, phone, created_at
FROM customer WHERE is_active = 1 ORDER BY created_at DESC;

-- 02. Active restaurants in Bengaluru.
SELECT r.restaurant_id, r.name, r.cuisine_type, a.city
FROM restaurant r JOIN address a ON a.address_id = r.address_id
WHERE r.is_active = 1 AND a.city = :city ORDER BY r.name;

-- 03. Orders from the last 30 days.
SELECT order_id, customer_id, restaurant_id, status, placed_at, total_amount
FROM orders WHERE placed_at >= datetime('now', '-30 days') ORDER BY placed_at DESC;

-- 04. Orders by status.
SELECT status, COUNT(*) AS order_count FROM orders GROUP BY status ORDER BY order_count DESC;

-- 05. Overall order value summary.
SELECT COUNT(*) AS order_count, ROUND(AVG(total_amount), 2) AS average_order_total,
       MIN(total_amount) AS smallest_order_total, MAX(total_amount) AS largest_order_total
FROM orders;

-- 06. Restaurants with at least two orders.
SELECT r.restaurant_id, r.name, COUNT(o.order_id) AS order_count
FROM restaurant r JOIN orders o ON o.restaurant_id = r.restaurant_id
GROUP BY r.restaurant_id, r.name HAVING COUNT(o.order_id) >= 2
ORDER BY order_count DESC, r.name;

-- 07. Orders with customer and restaurant names.
SELECT o.order_id, o.placed_at, o.status, c.full_name AS customer_name,
       r.name AS restaurant_name, o.total_amount
FROM orders o JOIN customer c ON c.customer_id = o.customer_id
JOIN restaurant r ON r.restaurant_id = o.restaurant_id ORDER BY o.placed_at DESC;

-- 08. All restaurants, including those with no orders.
SELECT r.restaurant_id, r.name, COUNT(o.order_id) AS order_count
FROM restaurant r LEFT JOIN orders o ON o.restaurant_id = r.restaurant_id
GROUP BY r.restaurant_id, r.name ORDER BY order_count DESC, r.name;

-- 09. Order item detail with customer and restaurant.
SELECT o.order_id, c.full_name, r.name AS restaurant_name,
       oi.item_name_snapshot, oi.unit_price_snapshot, oi.quantity, oi.line_total
FROM orders o JOIN customer c ON c.customer_id = o.customer_id
JOIN restaurant r ON r.restaurant_id = o.restaurant_id
JOIN order_item oi ON oi.order_id = o.order_id ORDER BY o.order_id, oi.order_item_id;

-- 10. Payment attempt history.
SELECT p.payment_id, p.order_id, p.provider, p.amount, p.status, p.attempted_at
FROM payment p ORDER BY p.order_id, p.attempted_at;

-- 11. Orders above average value.
SELECT order_id, customer_id, total_amount FROM orders
WHERE total_amount > (SELECT AVG(total_amount) FROM orders) ORDER BY total_amount DESC;

-- 12. Customers with no orders.
SELECT c.customer_id, c.full_name FROM customer c
WHERE NOT EXISTS (SELECT 1 FROM orders o WHERE o.customer_id = c.customer_id);

-- 13. Menu items priced above their menu average.
SELECT mi.menu_item_id, mi.menu_id, mi.name, mi.current_price FROM menu_item mi
WHERE mi.current_price > (SELECT AVG(m2.current_price) FROM menu_item m2 WHERE m2.menu_id = mi.menu_id);

-- 14. Daily order totals using a CTE.
WITH daily_orders AS (
    SELECT date(placed_at) AS order_date, COUNT(*) AS order_count, SUM(total_amount) AS order_value
    FROM orders GROUP BY date(placed_at)
)
SELECT order_date, order_count, ROUND(order_value, 2) AS order_value FROM daily_orders ORDER BY order_date;

-- 15. Peak ordering hours (00-23).
SELECT CAST(strftime('%H', placed_at) AS INTEGER) AS order_hour,
       COUNT(*) AS order_count, ROUND(SUM(total_amount), 2) AS gross_order_value
FROM orders GROUP BY strftime('%H', placed_at) ORDER BY order_count DESC, order_hour;

-- 16. Top five restaurants by order count.
SELECT r.restaurant_id, r.name, COUNT(o.order_id) AS order_count
FROM restaurant r JOIN orders o ON o.restaurant_id = r.restaurant_id
GROUP BY r.restaurant_id, r.name ORDER BY order_count DESC, r.restaurant_id LIMIT 5;

-- 17. Average pickup-to-delivery time in minutes.
SELECT COUNT(*) AS completed_deliveries,
       ROUND(AVG((julianday(delivered_at) - julianday(picked_up_at)) * 1440), 2) AS average_delivery_minutes
FROM delivery WHERE status = 'delivered' AND picked_up_at IS NOT NULL AND delivered_at IS NOT NULL;

-- 18. Completed-order revenue, grouped by currency.
SELECT currency_code, COUNT(*) AS completed_order_count, ROUND(SUM(total_amount), 2) AS total_revenue
FROM orders WHERE status = 'completed' GROUP BY currency_code;

-- 19. Most popular purchased menu item snapshots.
SELECT menu_item_id, item_name_snapshot, SUM(quantity) AS units_sold,
       ROUND(SUM(line_total), 2) AS item_sales
FROM order_item oi JOIN orders o ON o.order_id = oi.order_id
WHERE o.status NOT IN ('cancelled', 'rejected')
GROUP BY menu_item_id, item_name_snapshot ORDER BY units_sold DESC, item_sales DESC LIMIT 10;

-- 20. Customer order frequency including customers without orders.
SELECT c.customer_id, c.full_name, COUNT(o.order_id) AS total_orders,
       SUM(CASE WHEN o.status = 'completed' THEN 1 ELSE 0 END) AS completed_orders,
       COALESCE(SUM(CASE WHEN o.status = 'completed' THEN o.total_amount ELSE 0 END), 0) AS completed_order_value
FROM customer c LEFT JOIN orders o ON o.customer_id = c.customer_id
GROUP BY c.customer_id, c.full_name ORDER BY total_orders DESC;

-- 21. Delivery partner performance.
SELECT dp.delivery_partner_id, dp.full_name, COUNT(d.delivery_id) AS assigned_deliveries,
       SUM(CASE WHEN d.status = 'delivered' THEN 1 ELSE 0 END) AS successful_deliveries,
       SUM(CASE WHEN d.status = 'failed' THEN 1 ELSE 0 END) AS failed_deliveries,
       ROUND(AVG(CASE WHEN d.status = 'delivered' AND d.picked_up_at IS NOT NULL AND d.delivered_at IS NOT NULL
                      THEN (julianday(d.delivered_at) - julianday(d.picked_up_at)) * 1440 END), 2) AS average_delivery_minutes
FROM delivery_partner dp LEFT JOIN delivery d ON d.delivery_partner_id = dp.delivery_partner_id
GROUP BY dp.delivery_partner_id, dp.full_name ORDER BY successful_deliveries DESC;

-- 22. ROW_NUMBER: newest order number within each customer.
SELECT order_id, customer_id, placed_at, total_amount,
       ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY placed_at DESC, order_id DESC) AS order_number
FROM orders ORDER BY customer_id, order_number;

-- 23. RANK: restaurant completed-order revenue (ties share rank; gaps are possible).
WITH restaurant_revenue AS (
    SELECT r.restaurant_id, r.name,
           COALESCE(SUM(CASE WHEN o.status = 'completed' THEN o.total_amount ELSE 0 END), 0) AS revenue
    FROM restaurant r LEFT JOIN orders o ON o.restaurant_id = r.restaurant_id
    GROUP BY r.restaurant_id, r.name
)
SELECT restaurant_id, name, revenue, RANK() OVER (ORDER BY revenue DESC) AS revenue_rank
FROM restaurant_revenue ORDER BY revenue_rank, restaurant_id;

-- 24. DENSE_RANK: item popularity, ties share rank without gaps.
WITH item_volume AS (
    SELECT menu_item_id, item_name_snapshot, SUM(quantity) AS units_sold
    FROM order_item GROUP BY menu_item_id, item_name_snapshot
)
SELECT menu_item_id, item_name_snapshot, units_sold,
       DENSE_RANK() OVER (ORDER BY units_sold DESC) AS popularity_rank
FROM item_volume ORDER BY popularity_rank, item_name_snapshot;

-- 25. AVG OVER: compare each order with its customer's average order total.
SELECT order_id, customer_id, total_amount,
       ROUND(AVG(total_amount) OVER (PARTITION BY customer_id), 2) AS customer_average_order_total
FROM orders ORDER BY customer_id, placed_at;

-- 26. Top five restaurants by completed-order revenue in INR.
SELECT r.restaurant_id, r.name, COALESCE(SUM(o.total_amount), 0) AS completed_order_revenue
FROM restaurant r LEFT JOIN orders o
  ON o.restaurant_id = r.restaurant_id AND o.status = 'completed' AND o.currency_code = 'INR'
GROUP BY r.restaurant_id, r.name
ORDER BY completed_order_revenue DESC, r.restaurant_id LIMIT 5;
