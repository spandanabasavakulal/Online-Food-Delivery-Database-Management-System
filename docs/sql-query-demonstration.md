# SQL query demonstration

This document demonstrates 29 executable SQLite queries against the project database `food_delivery.db`. Results below were captured by executing each SQL statement through SQLAlchemy against the seeded database; `NULL` represents an SQL NULL.

**Database checked:** `C:/Users/HP/Desktop/Online Food Delivery Database Management System/food_delivery.db`  
**Seed context:** 5 orders, 4 customers, and 3 restaurants.  
**Query count executed:** 29 of 29.

The examples use the actual SQLite schema and complement [`database/sqlite/analytics_queries.sql`](../database/sqlite/analytics_queries.sql). The MySQL versions remain in [`sql/analytics_queries.sql`](../sql/analytics_queries.sql).

## Basic SQL

### Q01. List active customers by name.

**Business question:** List active customers by name.

**SQL logic:** Filters on the stored active flag and sorts the selected rows by name and then ID.

```sql
SELECT customer_id, full_name, email, is_active FROM customer WHERE is_active = 1 ORDER BY full_name, customer_id
```

**Actual output from `food_delivery.db`:**

|customer_id|full_name|email|is_active|
|---|---|---|---|
|1|Aarav Sharma|aarav.sharma@example.com|1|
|3|Kabir Rao|kabir.rao@example.com|1|
|2|Meera Iyer|meera.iyer@example.com|1|
|4|Nisha Patel|nisha.patel@example.com|1|

**Result:** The output contains the four active seeded customer rows in alphabetical order.

### Q02. Which cuisine types are offered?

**Business question:** Which cuisine types are offered?

**SQL logic:** DISTINCT removes duplicate cuisine values; the active filter excludes inactive restaurants.

```sql
SELECT DISTINCT cuisine_type FROM restaurant WHERE is_active = 1 ORDER BY cuisine_type
```

**Actual output from `food_delivery.db`:**

|cuisine_type|
|---|
|Asian Fusion|
|North Indian|
|South Indian|

**Result:** Three cuisine categories are present, one per seeded active restaurant.

### Q03. Which available menu items cost no more than INR 150?

**Business question:** Which available menu items cost no more than INR 150?

**SQL logic:** WHERE applies availability and price criteria. The joins attach each matching item to its restaurant.

```sql
SELECT mi.menu_item_id, mi.name, mi.current_price, r.name AS restaurant_name FROM menu_item mi JOIN menu m ON m.menu_id=mi.menu_id JOIN restaurant r ON r.restaurant_id=m.restaurant_id WHERE mi.is_available=1 AND mi.current_price<=150 ORDER BY mi.current_price, mi.name
```

**Actual output from `food_delivery.db`:**

|menu_item_id|name|current_price|restaurant_name|
|---|---|---|---|
|7|Filter Coffee|45|Dosa Corner|
|3|Gulab Jamun|110|Cedar & Spice|
|6|Masala Dosa|145|Dosa Corner|

**Result:** Three affordable available items appear: Filter Coffee, Gulab Jamun, and Masala Dosa.

### Q04. What are the latest completed or cancelled orders?

**Business question:** What are the latest completed or cancelled orders?

**SQL logic:** IN limits status values, ORDER BY sorts newest first, and LIMIT returns at most five matching rows.

```sql
SELECT order_id, status, placed_at, total_amount FROM orders WHERE status IN ('completed','cancelled') ORDER BY placed_at DESC LIMIT 5
```

**Actual output from `food_delivery.db`:**

|order_id|status|placed_at|total_amount|
|---|---|---|---|
|1005|cancelled|2026-04-09 20:45:00|340|
|1002|completed|2026-04-08 19:05:00|733.75|
|1001|completed|2026-04-08 12:15:00|449.75|

**Result:** Three rows match; the database has only two completed and one cancelled order.

## Aggregate functions

### Q05. How many orders exist?

**Business question:** How many orders exist?

**SQL logic:** COUNT(*) counts all order rows, regardless of status.

```sql
SELECT COUNT(*) AS total_orders FROM orders
```

**Actual output from `food_delivery.db`:**

|total_orders|
|---|
|5|

**Result:** The seeded database contains five orders.

### Q06. What is completed-order revenue in INR?

**Business question:** What is completed-order revenue in INR?

**SQL logic:** SUM adds totals only for completed INR orders; GROUP BY returns one row per currency.

```sql
SELECT currency_code, SUM(total_amount) AS completed_revenue FROM orders WHERE status='completed' AND currency_code='INR' GROUP BY currency_code
```

**Actual output from `food_delivery.db`:**

|currency_code|completed_revenue|
|---|---|
|INR|1183.50|

**Result:** Completed INR revenue is INR 1,183.50 across orders 1001 and 1002.

### Q07. What is the average order value across all statuses?

**Business question:** What is the average order value across all statuses?

**SQL logic:** AVG computes the mean of every stored order total and ROUND formats it to two decimal places.

```sql
SELECT ROUND(AVG(total_amount),2) AS average_order_value FROM orders
```

**Actual output from `food_delivery.db`:**

|average_order_value|
|---|
|450.15|

**Result:** The mean across five order records is INR 450.15; this includes accepted, out-for-delivery, and cancelled orders.

### Q08. What are the minimum and maximum order totals?

**Business question:** What are the minimum and maximum order totals?

**SQL logic:** MIN and MAX scan all order totals and return the endpoints in one result row.

```sql
SELECT MIN(total_amount) AS minimum_order_total, MAX(total_amount) AS maximum_order_total FROM orders
```

**Actual output from `food_delivery.db`:**

|minimum_order_total|maximum_order_total|
|---|---|
|340|733.75|

**Result:** The smallest total is INR 340.00 and the largest is INR 733.75.

### Q09. How many payment attempts and how much attempted amount are recorded by status?

**Business question:** How many payment attempts and how much attempted amount are recorded by status?

**SQL logic:** GROUP BY status creates one group per payment outcome; COUNT and SUM aggregate each group.

```sql
SELECT status, COUNT(*) AS attempts, ROUND(SUM(amount),2) AS attempted_amount FROM payment GROUP BY status ORDER BY status
```

**Actual output from `food_delivery.db`:**

|status|attempts|attempted_amount|
|---|---|---|
|authorized|1|355.50|
|failed|1|733.75|
|succeeded|3|1555.25|

**Result:** There are one authorized attempt (355.50), one failed attempt (733.75), and three succeeded attempts (1,555.25 total amount).

## Joins

### Q10. Which customer and restaurant are associated with each order?

**Business question:** Which customer and restaurant are associated with each order?

**SQL logic:** INNER JOIN follows both required order foreign keys to their parent rows.

```sql
SELECT o.order_id, c.full_name AS customer, r.name AS restaurant, o.status, o.total_amount FROM orders o INNER JOIN customer c ON c.customer_id=o.customer_id INNER JOIN restaurant r ON r.restaurant_id=o.restaurant_id ORDER BY o.order_id
```

**Actual output from `food_delivery.db`:**

|order_id|customer|restaurant|status|total_amount|
|---|---|---|---|---|
|1001|Aarav Sharma|Cedar & Spice|completed|449.75|
|1002|Meera Iyer|Basil Bento|completed|733.75|
|1003|Kabir Rao|Dosa Corner|out_for_delivery|371.75|
|1004|Aarav Sharma|Basil Bento|accepted|355.50|
|1005|Nisha Patel|Cedar & Spice|cancelled|340|

**Result:** All five orders have matching customers and restaurants, so all five appear.

### Q11. How many orders has each restaurant received?

**Business question:** How many orders has each restaurant received?

**SQL logic:** LEFT JOIN keeps every restaurant even if no order matches; COUNT(o.order_id) counts only matched orders.

```sql
SELECT r.name, COUNT(o.order_id) AS order_count FROM restaurant r LEFT JOIN orders o ON o.restaurant_id=r.restaurant_id GROUP BY r.restaurant_id,r.name ORDER BY r.restaurant_id
```

**Actual output from `food_delivery.db`:**

|name|order_count|
|---|---|
|Cedar & Spice|2|
|Basil Bento|2|
|Dosa Corner|1|

**Result:** Cedar & Spice and Basil Bento each have two orders; Dosa Corner has one. All three restaurants are retained.

### Q12. What items were purchased in each order?

**Business question:** What items were purchased in each order?

**SQL logic:** Three joins connect each order line to its customer, restaurant, and order header; the line snapshot supplies the purchased name.

```sql
SELECT o.order_id, c.full_name AS customer, r.name AS restaurant, oi.item_name_snapshot AS item, oi.quantity, oi.line_total FROM orders o JOIN customer c ON c.customer_id=o.customer_id JOIN restaurant r ON r.restaurant_id=o.restaurant_id JOIN order_item oi ON oi.order_id=o.order_id ORDER BY o.order_id,oi.order_item_id
```

**Actual output from `food_delivery.db`:**

|order_id|customer|restaurant|item|quantity|line_total|
|---|---|---|---|---|---|
|1001|Aarav Sharma|Cedar & Spice|Paneer Tikka Bowl|1|285|
|1001|Aarav Sharma|Cedar & Spice|Gulab Jamun|1|110|
|1002|Meera Iyer|Basil Bento|Teriyaki Tofu Bento|1|310|
|1002|Meera Iyer|Basil Bento|Chicken Katsu Bento|1|365|
|1003|Kabir Rao|Dosa Corner|Masala Dosa|2|290|
|1003|Kabir Rao|Dosa Corner|Filter Coffee|1|45|
|1004|Aarav Sharma|Basil Bento|Teriyaki Tofu Bento|1|310|
|1005|Nisha Patel|Cedar & Spice|Butter Chicken|1|340|

**Result:** Eight order-item rows appear, including two lines for each of orders 1001, 1002, and 1003.

### Q13. Which delivery partner is assigned to each delivery?

**Business question:** Which delivery partner is assigned to each delivery?

**SQL logic:** LEFT JOIN preserves delivery rows whose partner has not yet been assigned.

```sql
SELECT d.delivery_id,d.order_id,d.status,dp.full_name AS partner,dp.phone FROM delivery d LEFT JOIN delivery_partner dp ON dp.delivery_partner_id=d.delivery_partner_id ORDER BY d.delivery_id
```

**Actual output from `food_delivery.db`:**

|delivery_id|order_id|status|partner|phone|
|---|---|---|---|---|
|1|1001|delivered|Rohan Das|+919900001001|
|2|1002|delivered|Pooja Nair|+919900001002|
|3|1003|picked_up|Imran Khan|+919900001003|
|4|1004|awaiting_assignment|NULL|NULL|

**Result:** Three deliveries have partners; delivery 4 is awaiting assignment and shows NULL partner fields.

## GROUP BY and HAVING

### Q14. Which restaurants received at least two orders?

**Business question:** Which restaurants received at least two orders?

**SQL logic:** GROUP BY forms restaurant groups; HAVING filters groups after COUNT is calculated.

```sql
SELECT r.name,COUNT(o.order_id) AS order_count FROM restaurant r JOIN orders o ON o.restaurant_id=r.restaurant_id GROUP BY r.restaurant_id,r.name HAVING COUNT(o.order_id)>=2 ORDER BY order_count DESC,r.restaurant_id
```

**Actual output from `food_delivery.db`:**

|name|order_count|
|---|---|
|Cedar & Spice|2|
|Basil Bento|2|

**Result:** Cedar & Spice and Basil Bento each meet the two-order threshold.

### Q15. Which purchased items sold at least two units, excluding cancelled and rejected orders?

**Business question:** Which purchased items sold at least two units, excluding cancelled and rejected orders?

**SQL logic:** The query filters cancelled/rejected orders, sums quantities per item snapshot, then HAVING filters aggregate totals.

```sql
SELECT oi.item_name_snapshot,SUM(oi.quantity) AS units_sold FROM order_item oi JOIN orders o ON o.order_id=oi.order_id WHERE o.status NOT IN ('cancelled','rejected') GROUP BY oi.item_name_snapshot HAVING SUM(oi.quantity)>=2 ORDER BY units_sold DESC,oi.item_name_snapshot
```

**Actual output from `food_delivery.db`:**

|item_name_snapshot|units_sold|
|---|---|
|Masala Dosa|2|
|Teriyaki Tofu Bento|2|

**Result:** Masala Dosa and Teriyaki Tofu Bento each have two units sold.

## Subqueries

### Q16. Which orders are larger than the average order total?

**Business question:** Which orders are larger than the average order total?

**SQL logic:** The nested scalar query computes one average, which the outer query uses as a threshold.

```sql
SELECT order_id,total_amount FROM orders WHERE total_amount>(SELECT AVG(total_amount) FROM orders) ORDER BY total_amount DESC
```

**Actual output from `food_delivery.db`:**

|order_id|total_amount|
|---|---|
|1002|733.75|

**Result:** Only order 1002, at INR 733.75, is above the INR 450.15 average.

### Q17. Which customers have never placed an order?

**Business question:** Which customers have never placed an order?

**SQL logic:** The correlated NOT EXISTS subquery checks each customer for a matching order.

```sql
SELECT c.customer_id,c.full_name FROM customer c WHERE NOT EXISTS (SELECT 1 FROM orders o WHERE o.customer_id=c.customer_id) ORDER BY c.customer_id
```

**Actual output from `food_delivery.db`:**

*No rows returned.*

**Result:** No rows are returned: all four seeded customers have placed at least one order.

### Q18. Which menu items cost more than the average item on their own menu?

**Business question:** Which menu items cost more than the average item on their own menu?

**SQL logic:** The correlated subquery recalculates AVG for the menu_id of each outer menu-item row.

```sql
SELECT mi.name,mi.current_price,mi.menu_id FROM menu_item mi WHERE mi.current_price>(SELECT AVG(mi2.current_price) FROM menu_item mi2 WHERE mi2.menu_id=mi.menu_id) ORDER BY mi.menu_id,mi.current_price DESC
```

**Actual output from `food_delivery.db`:**

|name|current_price|menu_id|
|---|---|---|
|Butter Chicken|340|1|
|Paneer Tikka Bowl|285|1|
|Chicken Katsu Bento|365|2|
|Masala Dosa|145|3|

**Result:** Butter Chicken and Paneer Tikka Bowl exceed the Cedar & Spice menu average; Chicken Katsu Bento exceeds the Basil Bento average; Masala Dosa exceeds the Dosa Corner average.

## Window functions

### Q19. What is each customer?s newest-to-oldest order number?

**Business question:** What is each customer?s newest-to-oldest order number?

**SQL logic:** ROW_NUMBER assigns an ordinal independently within each customer partition, ordered by timestamp and ID descending.

```sql
SELECT customer_id,order_id,placed_at,ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY placed_at DESC,order_id DESC) AS customer_order_number FROM orders ORDER BY customer_id,customer_order_number
```

**Actual output from `food_delivery.db`:**

|customer_id|order_id|placed_at|customer_order_number|
|---|---|---|---|
|1|1004|2026-04-09 13:10:00|1|
|1|1001|2026-04-08 12:15:00|2|
|2|1002|2026-04-08 19:05:00|1|
|3|1003|2026-04-09 08:20:00|1|
|4|1005|2026-04-09 20:45:00|1|

**Result:** Aarav has two orders numbered 1 and 2; each other customer has one order numbered 1.

### Q20. How do restaurants rank by completed INR revenue?

**Business question:** How do restaurants rank by completed INR revenue?

**SQL logic:** The CTE aggregates revenue per restaurant; RANK assigns revenue positions and preserves ties.

```sql
WITH revenue AS (SELECT r.restaurant_id,r.name,COALESCE(SUM(CASE WHEN o.status='completed' AND o.currency_code='INR' THEN o.total_amount ELSE 0 END),0) AS amount FROM restaurant r LEFT JOIN orders o ON o.restaurant_id=r.restaurant_id GROUP BY r.restaurant_id,r.name) SELECT name,amount,RANK() OVER (ORDER BY amount DESC) AS revenue_rank FROM revenue ORDER BY revenue_rank,restaurant_id
```

**Actual output from `food_delivery.db`:**

|name|amount|revenue_rank|
|---|---|---|
|Basil Bento|733.75|1|
|Cedar & Spice|449.75|2|
|Dosa Corner|0|3|

**Result:** Basil Bento ranks 1 with INR 733.75, Cedar & Spice ranks 2 with INR 449.75, and Dosa Corner ranks 3 with INR 0.

### Q21. How do purchased item snapshots rank by units sold without gaps?

**Business question:** How do purchased item snapshots rank by units sold without gaps?

**SQL logic:** The CTE totals units by snapshot name after excluding cancelled/rejected orders; DENSE_RANK ranks ties without skipped ranks.

```sql
WITH volume AS (SELECT oi.item_name_snapshot,SUM(oi.quantity) AS units FROM order_item oi JOIN orders o ON o.order_id=oi.order_id WHERE o.status NOT IN ('cancelled','rejected') GROUP BY oi.item_name_snapshot) SELECT item_name_snapshot,units,DENSE_RANK() OVER (ORDER BY units DESC) AS popularity_rank FROM volume ORDER BY popularity_rank,item_name_snapshot
```

**Actual output from `food_delivery.db`:**

|item_name_snapshot|units|popularity_rank|
|---|---|---|
|Masala Dosa|2|1|
|Teriyaki Tofu Bento|2|1|
|Chicken Katsu Bento|1|2|
|Filter Coffee|1|2|
|Gulab Jamun|1|2|
|Paneer Tikka Bowl|1|2|

**Result:** Masala Dosa and Teriyaki Tofu Bento tie at rank 1 with two units; the four one-unit items tie at rank 2.

### Q22. How does each order compare with its customer?s average order value?

**Business question:** How does each order compare with its customer?s average order value?

**SQL logic:** AVG(...) OVER (PARTITION BY customer_id) computes each customer?s average without collapsing the order rows.

```sql
SELECT customer_id,order_id,total_amount,ROUND(AVG(total_amount) OVER (PARTITION BY customer_id),2) AS customer_average FROM orders ORDER BY customer_id,placed_at
```

**Actual output from `food_delivery.db`:**

|customer_id|order_id|total_amount|customer_average|
|---|---|---|---|
|1|1001|449.75|402.63|
|1|1004|355.50|402.63|
|2|1002|733.75|733.75|
|3|1003|371.75|371.75|
|4|1005|340|340|

**Result:** Aarav?s two orders average INR 402.63; each single-order customer?s average equals that order total.

## Business analytics

### Q23. At what hours do orders peak?

**Business question:** At what hours do orders peak?

**SQL logic:** strftime extracts the hour from placed_at; GROUP BY counts orders per hour, then ordering ranks busiest hours first.

```sql
SELECT CAST(strftime('%H',placed_at) AS INTEGER) AS order_hour,COUNT(*) AS order_count FROM orders GROUP BY strftime('%H',placed_at) ORDER BY order_count DESC,order_hour
```

**Actual output from `food_delivery.db`:**

|order_hour|order_count|
|---|---|
|8|1|
|12|1|
|13|1|
|19|1|
|20|1|

**Result:** All five seeded hours have one order. Hour 08 appears first because tied hours are sorted ascending.

### Q24. Which five restaurants have the highest completed INR revenue?

**Business question:** Which five restaurants have the highest completed INR revenue?

**SQL logic:** A conditional LEFT JOIN includes restaurants with no completed revenue; SUM aggregates completed INR totals and LIMIT returns at most five.

```sql
SELECT r.name,COALESCE(SUM(o.total_amount),0) AS completed_revenue FROM restaurant r LEFT JOIN orders o ON o.restaurant_id=r.restaurant_id AND o.status='completed' AND o.currency_code='INR' GROUP BY r.restaurant_id,r.name ORDER BY completed_revenue DESC,r.restaurant_id LIMIT 5
```

**Actual output from `food_delivery.db`:**

|name|completed_revenue|
|---|---|
|Basil Bento|733.75|
|Cedar & Spice|449.75|
|Dosa Corner|0|

**Result:** Three restaurants exist: Basil Bento INR 733.75, Cedar & Spice INR 449.75, and Dosa Corner INR 0.

### Q25. How do restaurants compare by order count?

**Business question:** How do restaurants compare by order count?

**SQL logic:** LEFT JOIN and COUNT provide counts for all restaurants, sorted from most to fewest.

```sql
SELECT r.name,COUNT(o.order_id) AS order_count FROM restaurant r LEFT JOIN orders o ON o.restaurant_id=r.restaurant_id GROUP BY r.restaurant_id,r.name ORDER BY order_count DESC,r.restaurant_id
```

**Actual output from `food_delivery.db`:**

|name|order_count|
|---|---|
|Cedar & Spice|2|
|Basil Bento|2|
|Dosa Corner|1|

**Result:** Cedar & Spice and Basil Bento have two orders each; Dosa Corner has one.

### Q26. What is the average delivery time from pickup to delivery?

**Business question:** What is the average delivery time from pickup to delivery?

**SQL logic:** julianday converts timestamps to day values; the difference is multiplied by 1,440 minutes per day. Only delivered rows with both timestamps are averaged.

```sql
SELECT COUNT(*) AS delivered_orders,ROUND(AVG((julianday(delivered_at)-julianday(picked_up_at))*1440),2) AS average_minutes FROM delivery WHERE status='delivered' AND picked_up_at IS NOT NULL AND delivered_at IS NOT NULL
```

**Actual output from `food_delivery.db`:**

|delivered_orders|average_minutes|
|---|---|
|2|20.50|

**Result:** Two delivered records are included; average elapsed time is 20.50 minutes.

### Q27. Which purchased items sold the most units and generated the most line sales?

**Business question:** Which purchased items sold the most units and generated the most line sales?

**SQL logic:** The query excludes cancelled/rejected orders, aggregates quantities and line totals by historical item name, then sorts by units and sales.

```sql
SELECT oi.item_name_snapshot,SUM(oi.quantity) AS units_sold,ROUND(SUM(oi.line_total),2) AS item_sales FROM order_item oi JOIN orders o ON o.order_id=oi.order_id WHERE o.status NOT IN ('cancelled','rejected') GROUP BY oi.item_name_snapshot ORDER BY units_sold DESC,item_sales DESC,oi.item_name_snapshot LIMIT 10
```

**Actual output from `food_delivery.db`:**

|item_name_snapshot|units_sold|item_sales|
|---|---|---|
|Teriyaki Tofu Bento|2|620|
|Masala Dosa|2|290|
|Chicken Katsu Bento|1|365|
|Paneer Tikka Bowl|1|285|
|Gulab Jamun|1|110|
|Filter Coffee|1|45|

**Result:** Teriyaki Tofu Bento and Masala Dosa tie at two units; Teriyaki leads sales at INR 620.00.

### Q28. How many deliveries did each partner handle, and what was their average completed delivery time?

**Business question:** How many deliveries did each partner handle, and what was their average completed delivery time?

**SQL logic:** LEFT JOIN retains partners with no delivery; conditional aggregates count delivered rows and average pickup-to-delivery minutes only for completed deliveries.

```sql
SELECT dp.full_name,COUNT(d.delivery_id) AS deliveries,SUM(CASE WHEN d.status='delivered' THEN 1 ELSE 0 END) AS delivered,ROUND(AVG(CASE WHEN d.status='delivered' AND d.picked_up_at IS NOT NULL AND d.delivered_at IS NOT NULL THEN (julianday(d.delivered_at)-julianday(d.picked_up_at))*1440 END),2) AS average_minutes FROM delivery_partner dp LEFT JOIN delivery d ON d.delivery_partner_id=dp.delivery_partner_id GROUP BY dp.delivery_partner_id,dp.full_name ORDER BY dp.delivery_partner_id
```

**Actual output from `food_delivery.db`:**

|full_name|deliveries|delivered|average_minutes|
|---|---|---|---|
|Rohan Das|1|1|19|
|Pooja Nair|1|1|22|
|Imran Khan|1|0|NULL|

**Result:** Rohan Das has one delivery averaging 19 minutes; Pooja Nair has one averaging 22 minutes; Imran Khan has one picked-up delivery but no completed-duration average.

### Q29. How much completed-order spending is attributed to each customer?

**Business question:** How much completed-order spending is attributed to each customer?

**SQL logic:** The LEFT JOIN includes all customers; conditional SUM counts only completed-order totals and COALESCE displays zero for customers without completed orders.

```sql
SELECT c.full_name,COUNT(CASE WHEN o.status='completed' THEN 1 END) AS completed_orders,COALESCE(ROUND(SUM(CASE WHEN o.status='completed' THEN o.total_amount ELSE 0 END),2),0) AS completed_spend FROM customer c LEFT JOIN orders o ON o.customer_id=c.customer_id GROUP BY c.customer_id,c.full_name ORDER BY completed_spend DESC,c.customer_id
```

**Actual output from `food_delivery.db`:**

|full_name|completed_orders|completed_spend|
|---|---|---|
|Meera Iyer|1|733.75|
|Aarav Sharma|1|449.75|
|Kabir Rao|0|0|
|Nisha Patel|0|0|

**Result:** Meera Iyer has INR 733.75 completed spend, Aarav Sharma INR 449.75, and Kabir Rao and Nisha Patel INR 0.
