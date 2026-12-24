# Project requirements audit

**Audit date:** 2026-12-24  
**Local runtime tested:** Python virtual environment, SQLite 3.50.4  
**Scope:** Original project requirements, approved ER model, normalization, SQL analytics, and database integrity.

## Executive result

The project implements the 11 approved entities, records the relationships and normalization reasoning, and has 27 MySQL analytics queries plus 26 SQLite analytics queries. All 26 SQLite analytics statements were executed against the local seeded database. SQLite schema, seed, application repository reads, Streamlit page navigation, and integrity constraints were also exercised.

One requirement gap was found and fixed during this audit: the query sets ranked restaurants by revenue but did not explicitly select the top five by revenue. Query 27 was added to the MySQL set and query 26 to the SQLite set. No application functionality was changed.

The MySQL schema and query files were not run against MySQL because no MySQL server/client is available in this environment. Their entity/query structure was checked statically; runtime verification is recorded separately from SQLite results.

## Requirement-by-requirement audit

| Requirement | Implementation location | SQL/design example | Verification result |
|---|---|---|---|
| All 11 entities | [`database/schema/schema.sql`](../database/schema/schema.sql), [`database/sqlite/schema.sql`](../database/sqlite/schema.sql), [`docs/er-diagram/food_delivery.mmd`](er-diagram/food_delivery.mmd) | `CREATE TABLE customer`, `address`, `customer_address`, `restaurant`, `menu`, `menu_item`, `orders`, `order_item`, `payment`, `delivery_partner`, `delivery` | **Verified.** Static MySQL check found 11 `CREATE TABLE` definitions. SQLite `sqlite_master` returned the same 11 tables. |
| Entity relationships and cardinalities | [`docs/er-diagram/food_delivery.mmd`](er-diagram/food_delivery.mmd), [`docs/workflow.md`](workflow.md), [`docs/relational-schema.md`](relational-schema.md) | `customer ||--o{ orders`, `restaurant ||--o{ menu`, `orders ||--|{ order_item`, `orders ||--o{ payment`, `orders ||--o| delivery`, customer/address through `customer_address` | **Reviewed.** ER notation documents 1:M, optional 1:1, and M:N relationships. SQLite FK metadata exposes 12 FK references across child tables. |
| Normalization through 3NF with explanations | [`docs/normalization.md`](normalization.md), [`docs/relational-schema.md`](relational-schema.md) | Example dependencies: `order_id -> customer_id, restaurant_id, status, totals`; `customer_id -> email`; `order_item_id -> order_id, menu_item_id, quantity, item_name_snapshot, unit_price_snapshot` | **Reviewed.** UNF, 1NF, 2NF, and 3NF stages, functional dependencies, partial/transitive dependencies, and anomaly prevention are explained. Purchase-time snapshots are explicitly justified as historical transaction facts. |
| At least 15 meaningful SQL queries | [`sql/analytics_queries.sql`](../sql/analytics_queries.sql), [`database/sqlite/analytics_queries.sql`](../database/sqlite/analytics_queries.sql) | Example: completed-order value grouped by currency: `SELECT currency_code, SUM(total_amount) FROM orders WHERE status='completed' GROUP BY currency_code` | **Verified.** MySQL file has 27 numbered queries. SQLite file has 26 numbered statements; all 26 executed successfully against SQLite 3.50.4. |
| `INNER JOIN` and `LEFT JOIN` | Both analytics files; query 7/9 and 8/20 in SQLite | `FROM orders o JOIN customer c ... JOIN restaurant r ...`; `FROM restaurant r LEFT JOIN orders o ...` | **Verified.** Present in both dialect sets; every SQLite statement executed. |
| `GROUP BY` and `HAVING` | MySQL query 6; SQLite query 6 | `GROUP BY r.restaurant_id, r.name HAVING COUNT(o.order_id) >= 2` | **Verified.** Statement executed successfully in SQLite. |
| Subqueries | MySQL queries 11–13; SQLite queries 11–13 | `WHERE total_amount > (SELECT AVG(total_amount) FROM orders)` and correlated `NOT EXISTS` for customers without orders | **Verified.** Subquery statements executed successfully in SQLite. |
| CTEs | MySQL queries 14–15 and 24–25; SQLite queries 14, 23–24 | `WITH restaurant_revenue AS (...) SELECT ... FROM restaurant_revenue` | **Verified.** CTE statements executed successfully in SQLite. |
| `ROW_NUMBER()` | MySQL query 23; SQLite query 22 | `ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY placed_at DESC, order_id DESC)` | **Verified.** Executed successfully in SQLite 3.50.4. |
| `RANK()` | MySQL query 24; SQLite query 23 | `RANK() OVER (ORDER BY revenue DESC)` | **Verified.** Executed successfully in SQLite 3.50.4. |
| `DENSE_RANK()` | MySQL query 25; SQLite query 24 | `DENSE_RANK() OVER (ORDER BY units_sold DESC)` | **Verified.** Executed successfully in SQLite 3.50.4. |
| Peak ordering hours | MySQL query 16; SQLite query 15 | MySQL: `HOUR(placed_at)`; SQLite: `CAST(strftime('%H', placed_at) AS INTEGER)` grouped and ordered by count | **Verified in SQLite.** Seeded data returned hour 8 with count 1 as the first tied hour (there are five hours with one order each). MySQL runtime not tested. |
| Top restaurants by order count | MySQL query 17; SQLite query 16 | `GROUP BY restaurant ... ORDER BY COUNT(o.order_id) DESC LIMIT 5` | **Verified in SQLite.** Results: Cedar & Spice 2, Basil Bento 2, Dosa Corner 1 (count tie broken by restaurant ID). |
| Top restaurants by revenue | MySQL query 27; SQLite query 26 (added during this audit) | `LEFT JOIN orders ... AND o.status='completed' ... GROUP BY restaurant ... ORDER BY SUM(o.total_amount) DESC LIMIT 5` | **Verified in SQLite.** Results: Basil Bento INR 733.75, Cedar & Spice INR 449.75, Dosa Corner INR 0. MySQL query is present but was not runtime-tested. |
| Average delivery time | MySQL query 18; SQLite query 17; repository analytics | SQLite: `AVG((julianday(delivered_at)-julianday(picked_up_at))*1440)` for delivered rows | **Verified in SQLite.** Seeded sample average pickup-to-delivery time is 20.50 minutes. MySQL runtime not tested. |
| Dashboard, browsing, tracking, and analytics application | [`app/streamlit_app.py`](../app/streamlit_app.py), [`app/repository.py`](../app/repository.py), [`app/db.py`](../app/db.py) | Dashboard uses `COUNT(*)` and completed INR `SUM`; repository uses bound SQLAlchemy `text()` queries | **Verified.** All seven Streamlit navigation views loaded under AppTest without uncaught exceptions. Repository reads for dashboard, customer/address, restaurant/menu, history/tracking, restaurant analytics, and delivery performance returned successfully. |
| Referential integrity and foreign keys | Both schema files; SQLite initializer in [`database/init_db.py`](../database/init_db.py) | Example: `FOREIGN KEY (customer_id) REFERENCES customer(customer_id) ON UPDATE RESTRICT ON DELETE RESTRICT` | **Verified in SQLite.** `PRAGMA foreign_keys` returned 1; `PRAGMA foreign_key_check` returned no violations; 12 FK references were found. Invalid FK, invalid status `CHECK`, duplicate delivery/order `UNIQUE`, and second default address writes were rejected. MySQL DDL was not executed locally. |

## Database and application test record

| Test | Actual result |
|---|---|
| SQLite initializer | Passed on SQLite 3.50.4; rerun was idempotent. |
| Seed counts | address 5, customer 4, customer_address 5, restaurant 3, menu 3, menu_item 7, orders 5, order_item 8, payment 5, delivery_partner 3, delivery 4. |
| Dashboard metrics | Passed: total orders 5, completed INR order revenue 1,183.50, active customers 4. |
| Empty-state dashboard | Previously tested for zero-order and populated DB cases; empty message only appears for zero orders. |
| All SQLite analytical statements | Passed: 26 statements executed, including all specified join, aggregation, subquery, CTE, and window-function forms. |
| Order creation | Passed on an isolated in-memory seeded database: created one order, two line items, and one delivery row; computed subtotal 680.00, fee 25.00, tax 34.00, total 739.00 INR. |
| Transaction rollback | Passed: a forced order-item insertion failure left neither the new order header nor delivery row behind. |
| Streamlit navigation | Passed: Dashboard, Customers, Restaurants & menus, Place an order, Order history & tracking, Restaurant analytics, Delivery performance. |
| MySQL runtime | Not run: no MySQL server/client is available in the local environment. No claim of MySQL execution is made. |

## Audit changes

- Added explicit top-five-by-completed-revenue queries to both SQL dialect query sets.
- Updated two normalization/schema documentation introductions that still described SQL implementation as future work.
- No application functionality or database model was changed during this audit.
