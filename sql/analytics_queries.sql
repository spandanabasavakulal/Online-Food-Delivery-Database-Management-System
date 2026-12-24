-- Online Food Delivery Database Management System
-- Analytics and learning queries for MySQL 8.0+
-- Run after database/schema/schema.sql and (optionally) database/seeds/seed_data.sql.
USE food_delivery_db;

-- 01. Purpose: List active customers, newest accounts first.
-- Expected result: One row per active customer with account contact details and creation time.
SELECT customer_id, full_name, email, phone, created_at
FROM customer
WHERE is_active = TRUE
ORDER BY created_at DESC, customer_id;

-- 02. Purpose: Find restaurants in a selected city.
-- Expected result: Active restaurant names and cuisine types whose registered address is in Bengaluru.
SELECT r.restaurant_id, r.name, r.cuisine_type, a.city, a.region
FROM restaurant AS r
INNER JOIN address AS a ON a.address_id = r.address_id
WHERE r.is_active = TRUE
  AND a.city = 'Bengaluru'
ORDER BY r.name;

-- 03. Purpose: Review recently placed orders.
-- Expected result: Orders from the last 30 days, newest first, with their status and charged total.
SELECT order_id, customer_id, restaurant_id, status, placed_at, total_amount, currency_code
FROM orders
WHERE placed_at >= CURRENT_TIMESTAMP - INTERVAL 30 DAY
ORDER BY placed_at DESC;

-- 04. Purpose: Count orders by lifecycle status.
-- Expected result: One row per status represented in the data, with its order count.
SELECT status, COUNT(*) AS order_count
FROM orders
GROUP BY status
ORDER BY order_count DESC, status;

-- 05. Purpose: Summarize order values.
-- Expected result: A single row with order count, average, smallest, and largest order totals.
SELECT COUNT(*) AS order_count,
       ROUND(AVG(total_amount), 2) AS average_order_total,
       MIN(total_amount) AS smallest_order_total,
       MAX(total_amount) AS largest_order_total
FROM orders;

-- 06. Purpose: Find restaurants with at least two orders.
-- Expected result: Restaurant names and counts for restaurants meeting the threshold.
SELECT r.restaurant_id, r.name, COUNT(o.order_id) AS order_count
FROM restaurant AS r
INNER JOIN orders AS o ON o.restaurant_id = r.restaurant_id
GROUP BY r.restaurant_id, r.name
HAVING COUNT(o.order_id) >= 2
ORDER BY order_count DESC, r.name;

-- 07. Purpose: Show an order list with customer and restaurant names (INNER JOIN).
-- Expected result: One row per order that has matching customer and restaurant records.
SELECT o.order_id, o.placed_at, o.status,
       c.full_name AS customer_name, r.name AS restaurant_name,
       o.total_amount, o.currency_code
FROM orders AS o
INNER JOIN customer AS c ON c.customer_id = o.customer_id
INNER JOIN restaurant AS r ON r.restaurant_id = o.restaurant_id
ORDER BY o.placed_at DESC;

-- 08. Purpose: Include restaurants that have not received any orders (LEFT JOIN).
-- Expected result: Every restaurant appears; restaurants without orders show a count of zero.
SELECT r.restaurant_id, r.name, COUNT(o.order_id) AS order_count
FROM restaurant AS r
LEFT JOIN orders AS o ON o.restaurant_id = r.restaurant_id
GROUP BY r.restaurant_id, r.name
ORDER BY order_count DESC, r.name;

-- 09. Purpose: Inspect order lines with customer, restaurant, and menu-item snapshot details.
-- Expected result: One row per order item, including its purchased name/price, quantity, and line total.
SELECT o.order_id, o.placed_at, c.full_name AS customer_name,
       r.name AS restaurant_name, oi.item_name_snapshot,
       oi.unit_price_snapshot, oi.quantity, oi.line_total
FROM orders AS o
INNER JOIN customer AS c ON c.customer_id = o.customer_id
INNER JOIN restaurant AS r ON r.restaurant_id = o.restaurant_id
INNER JOIN order_item AS oi ON oi.order_id = o.order_id
ORDER BY o.order_id, oi.order_item_id;

-- 10. Purpose: Review every payment attempt alongside its order and customer.
-- Expected result: One row per payment attempt, including failed retries and their current status.
SELECT p.payment_id, p.order_id, c.full_name AS customer_name,
       p.provider, p.provider_reference, p.amount, p.currency_code,
       p.status AS payment_status, p.attempted_at, p.settled_at
FROM payment AS p
INNER JOIN orders AS o ON o.order_id = p.order_id
INNER JOIN customer AS c ON c.customer_id = o.customer_id
ORDER BY p.order_id, p.attempted_at;

-- 11. Purpose: Find orders whose total is above the overall average.
-- Expected result: Orders with totals greater than the single average across all orders.
SELECT order_id, customer_id, restaurant_id, total_amount
FROM orders
WHERE total_amount > (SELECT AVG(total_amount) FROM orders)
ORDER BY total_amount DESC;

-- 12. Purpose: Find customers who have never placed an order.
-- Expected result: Customer records for which no matching order exists (anti-subquery).
SELECT c.customer_id, c.full_name, c.email
FROM customer AS c
WHERE NOT EXISTS (
    SELECT 1
    FROM orders AS o
    WHERE o.customer_id = c.customer_id
)
ORDER BY c.full_name;

-- 13. Purpose: Find menu items with a current price above their menu's average item price.
-- Expected result: Items priced above the average for their own menu, not the global average.
SELECT mi.menu_item_id, mi.menu_id, mi.name, mi.current_price
FROM menu_item AS mi
WHERE mi.current_price > (
    SELECT AVG(mi2.current_price)
    FROM menu_item AS mi2
    WHERE mi2.menu_id = mi.menu_id
)
ORDER BY mi.menu_id, mi.current_price DESC;

-- 14. Purpose: Calculate daily order count and order value with a CTE.
-- Expected result: One row per calendar date with count and the sum of order totals placed that day.
WITH daily_orders AS (
    SELECT DATE(placed_at) AS order_date,
           COUNT(*) AS order_count,
           SUM(total_amount) AS gross_order_value
    FROM orders
    GROUP BY DATE(placed_at)
)
SELECT order_date, order_count, ROUND(gross_order_value, 2) AS gross_order_value
FROM daily_orders
ORDER BY order_date;

-- 15. Purpose: Calculate each restaurant's completed-order revenue with a CTE.
-- Expected result: Restaurants with completed orders and their completed order value; zero-revenue restaurants are retained.
WITH completed_revenue AS (
    SELECT restaurant_id,
           COUNT(*) AS completed_order_count,
           SUM(total_amount) AS revenue
    FROM orders
    WHERE status = 'completed'
    GROUP BY restaurant_id
)
SELECT r.restaurant_id, r.name,
       COALESCE(cr.completed_order_count, 0) AS completed_order_count,
       COALESCE(cr.revenue, 0.00) AS completed_order_revenue
FROM restaurant AS r
LEFT JOIN completed_revenue AS cr ON cr.restaurant_id = r.restaurant_id
ORDER BY completed_order_revenue DESC, r.name;

-- 16. BUSINESS ANALYTICS: Peak ordering hours.
-- Purpose: Identify hours with the most orders, using the database server's local time zone.
-- Expected result: Hour 0-23, order count, and gross order value, highest-volume hours first.
SELECT HOUR(placed_at) AS order_hour,
       COUNT(*) AS order_count,
       ROUND(SUM(total_amount), 2) AS gross_order_value
FROM orders
GROUP BY HOUR(placed_at)
ORDER BY order_count DESC, order_hour;

-- 17. BUSINESS ANALYTICS: Top five restaurants by order count.
-- Purpose: Rank restaurant demand across all order statuses.
-- Expected result: Up to five restaurants, with order counts; ties are resolved by restaurant ID.
SELECT r.restaurant_id, r.name, COUNT(o.order_id) AS order_count
FROM restaurant AS r
INNER JOIN orders AS o ON o.restaurant_id = r.restaurant_id
GROUP BY r.restaurant_id, r.name
ORDER BY order_count DESC, r.restaurant_id
LIMIT 5;

-- 18. BUSINESS ANALYTICS: Average delivery time.
-- Purpose: Measure elapsed time from pickup to customer delivery for completed delivery records.
-- Expected result: A single average duration in minutes and the number of deliveries included.
SELECT COUNT(*) AS completed_deliveries,
       ROUND(AVG(TIMESTAMPDIFF(SECOND, picked_up_at, delivered_at)) / 60, 2)
         AS average_delivery_minutes
FROM delivery
WHERE status = 'delivered'
  AND picked_up_at IS NOT NULL
  AND delivered_at IS NOT NULL;

-- 19. BUSINESS ANALYTICS: Total revenue from completed orders.
-- Purpose: Sum order totals for completed orders (the order-based sales measure).
-- Expected result: One row per currency with completed order count and revenue total.
SELECT currency_code,
       COUNT(*) AS completed_order_count,
       ROUND(SUM(total_amount), 2) AS total_revenue
FROM orders
WHERE status = 'completed'
GROUP BY currency_code
ORDER BY currency_code;

-- 20. BUSINESS ANALYTICS: Most popular menu items by units sold.
-- Purpose: Aggregate item quantities across order lines, using historical item-name snapshots.
-- Expected result: Items ranked by total units ordered and number of order lines.
SELECT oi.menu_item_id,
       oi.item_name_snapshot,
       SUM(oi.quantity) AS units_sold,
       COUNT(*) AS order_lines,
       ROUND(SUM(oi.line_total), 2) AS item_sales
FROM order_item AS oi
INNER JOIN orders AS o ON o.order_id = oi.order_id
WHERE o.status <> 'cancelled'
GROUP BY oi.menu_item_id, oi.item_name_snapshot
ORDER BY units_sold DESC, item_sales DESC, oi.item_name_snapshot
LIMIT 10;

-- 21. BUSINESS ANALYTICS: Customer order frequency.
-- Purpose: Count placed orders per customer, including customers who have not ordered.
-- Expected result: One row per customer with total orders, completed orders, and lifetime order value.
SELECT c.customer_id, c.full_name,
       COUNT(o.order_id) AS total_orders,
       SUM(CASE WHEN o.status = 'completed' THEN 1 ELSE 0 END) AS completed_orders,
       COALESCE(ROUND(SUM(CASE WHEN o.status = 'completed' THEN o.total_amount ELSE 0 END), 2), 0.00)
         AS completed_order_value
FROM customer AS c
LEFT JOIN orders AS o ON o.customer_id = c.customer_id
GROUP BY c.customer_id, c.full_name
ORDER BY total_orders DESC, c.customer_id;

-- 22. BUSINESS ANALYTICS: Delivery partner performance.
-- Purpose: Compare assigned delivery volume, successful deliveries, failures, and average pickup-to-dropoff time.
-- Expected result: One row per partner; partners with no delivery records remain with zero counts and NULL average time.
SELECT dp.delivery_partner_id, dp.full_name,
       COUNT(d.delivery_id) AS assigned_deliveries,
       SUM(CASE WHEN d.status = 'delivered' THEN 1 ELSE 0 END) AS successful_deliveries,
       SUM(CASE WHEN d.status = 'failed' THEN 1 ELSE 0 END) AS failed_deliveries,
       ROUND(AVG(CASE WHEN d.status = 'delivered' AND d.picked_up_at IS NOT NULL AND d.delivered_at IS NOT NULL
                      THEN TIMESTAMPDIFF(SECOND, d.picked_up_at, d.delivered_at) / 60 END), 2)
         AS average_delivery_minutes
FROM delivery_partner AS dp
LEFT JOIN delivery AS d ON d.delivery_partner_id = dp.delivery_partner_id
GROUP BY dp.delivery_partner_id, dp.full_name
ORDER BY successful_deliveries DESC, failed_deliveries ASC, dp.delivery_partner_id;

-- 23. Window function: ROW_NUMBER for each customer's newest orders.
-- Purpose: Number orders within each customer partition by recency.
-- Expected result: One row per order; row_number 1 is that customer's newest order.
SELECT order_id, customer_id, placed_at, status, total_amount,
       ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY placed_at DESC, order_id DESC) AS order_number
FROM orders
ORDER BY customer_id, order_number;

-- 24. Window function: RANK restaurants by completed-order revenue.
-- Purpose: Rank restaurants by sales while giving equal rank to tied revenue values.
-- Expected result: One row per restaurant; tied restaurants share a rank and later ranks can have gaps.
WITH restaurant_revenue AS (
    SELECT r.restaurant_id, r.name,
           COALESCE(SUM(CASE WHEN o.status = 'completed' THEN o.total_amount ELSE 0 END), 0.00) AS revenue
    FROM restaurant AS r
    LEFT JOIN orders AS o ON o.restaurant_id = r.restaurant_id
    GROUP BY r.restaurant_id, r.name
)
SELECT restaurant_id, name, revenue,
       RANK() OVER (ORDER BY revenue DESC) AS revenue_rank
FROM restaurant_revenue
ORDER BY revenue_rank, restaurant_id;

-- 25. Window function: DENSE_RANK menu items by historical units sold.
-- Purpose: Rank items by aggregate units sold without gaps after ties.
-- Expected result: One row per item snapshot; equal unit totals share a rank, with no skipped rank numbers.
WITH item_volume AS (
    SELECT menu_item_id, item_name_snapshot,
           SUM(quantity) AS units_sold
    FROM order_item
    GROUP BY menu_item_id, item_name_snapshot
)
SELECT menu_item_id, item_name_snapshot, units_sold,
       DENSE_RANK() OVER (ORDER BY units_sold DESC) AS popularity_rank
FROM item_volume
ORDER BY popularity_rank, item_name_snapshot;

-- 26. Window function: Compare every order to its customer's average order value.
-- Purpose: Show each order's value alongside the average value of that customer's orders.
-- Expected result: One row per order; the window average repeats across each customer's partition.
SELECT order_id, customer_id, placed_at, total_amount,
       ROUND(AVG(total_amount) OVER (PARTITION BY customer_id), 2) AS customer_average_order_total
FROM orders
ORDER BY customer_id, placed_at;

-- 27. BUSINESS ANALYTICS: Top five restaurants by completed-order revenue.
-- Purpose: Compare restaurant sales using completed orders in INR.
-- Expected result: Up to five restaurants, including zero-revenue restaurants if fewer than five have sales.
SELECT r.restaurant_id, r.name,
       COALESCE(SUM(o.total_amount), 0.00) AS completed_order_revenue
FROM restaurant AS r
LEFT JOIN orders AS o
  ON o.restaurant_id = r.restaurant_id
 AND o.status = 'completed'
 AND o.currency_code = 'INR'
GROUP BY r.restaurant_id, r.name
ORDER BY completed_order_revenue DESC, r.restaurant_id
LIMIT 5;

