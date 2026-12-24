# Online Food Delivery Database Management System

## Slide 1 — Title

**Online Food Delivery Database Management System**  
Academic project presentation

- Local database: SQLite (`food_delivery.db`)
- Application: Python, SQLAlchemy, and Streamlit
- Analytics visualizations: Plotly

> **Speaker notes:** This project combines a relational database, seeded sample records, SQL analytics, and a small Streamlit order-tracking application. SQLite is the tested local backend; MySQL is retained as a separate deployment version.

---

## Slide 2 — Introduction

- Online ordering connects customers, restaurants, menu items, payments, and deliveries.
- The project represents this workflow in an 11-table relational schema.
- A Streamlit interface reads and writes project data through SQLAlchemy.
- Seed records support repeatable local demonstrations and query examples.

> **Speaker notes:** The system demonstrates how related business records can be stored and queried without keeping customer, restaurant, and order-line details in one repeating record.

---

## Slide 3 — Problem Statement

- A flat order record repeats customer, restaurant, and item details.
- Repeated data can lead to inconsistent updates and harder reporting.
- Staff and customers need a clear way to browse records and follow order status.
- The project needs integrity checks and useful analytics over related data.

> **Speaker notes:** The database design separates independent entities and links them with keys. The application is a local demonstration; it does not implement a complete commercial delivery operation.

---

## Slide 4 — Objectives

- Model the food-order workflow using a normalized relational schema.
- Enforce primary keys, foreign keys, uniqueness, and value checks.
- Demonstrate joins, aggregates, subqueries, CTEs, and window functions.
- Provide database-backed browsing, order placement, history, tracking, and analytics.
- Validate the SQLite schema, queries, application navigation, and order transaction behavior.

> **Speaker notes:** The objectives cover both database concepts and a small working interface. The evidence presented later comes from the actual seeded SQLite database and recorded smoke checks.

---

## Slide 5 — Proposed System

- Customers browse restaurants and available menu items.
- An order stores customer, restaurant, status, address snapshot, and monetary totals.
- Order-item rows retain item-name and unit-price snapshots.
- Payment attempts and delivery assignments are recorded in related tables.
- Users can browse order history, tracking details, and restaurant or delivery analytics.

> **Speaker notes:** The schema captures the core order lifecycle. Order placement reads current item prices and creates the order, line snapshots, and an awaiting-assignment delivery record in one transaction. It does not process live payments.

---

## Slide 6 — Technology Stack

| Technology | Project role |
|---|---|
| SQLite and Python `sqlite3` | Default local database and embedded SQL engine |
| SQLAlchemy | Engine management, bound SQL parameters, and transaction boundary |
| Python | Database initialization and application logic |
| Streamlit | Dashboard, forms, browsing, tracking, and analytics views |
| Plotly Express | Database-backed charts |
| MySQL / PyMySQL | Separate retained schema and optional backend; runtime not verified |

> **Speaker notes:** The tested environment used SQLite 3.50.4 through SQLAlchemy and Python’s SQLite driver. The MySQL files remain available, but no MySQL server-backed execution is claimed.

---

## Slide 7 — System Architecture

```mermaid
flowchart LR
    U[User] --> UI[Streamlit views]
    UI --> R[Repository queries]
    R --> SA[SQLAlchemy engine]
    SA --> DB[(food_delivery.db<br/>SQLite)]
    INIT[SQLite initializer<br/>schema and seed] --> DB
    R --> P[Plotly charts]
    SA -. optional, runtime unverified .-> MYSQL[(MySQL backend)]
```

- Reads use repository functions with SQLAlchemy-bound parameters.
- Order creation groups related inserts in a database transaction.
- SQLite foreign-key enforcement is enabled on application connections.

> **Speaker notes:** The Streamlit entry point calls repository functions; database configuration and engine creation are kept in `app/db.py`. The optional MySQL path is shown for completeness and was not runtime-tested.

---

## Slide 8 — ER Diagram

![ER diagram for the actual 11-table SQLite schema](er-diagram.png)

**Entities:** Customer, Address, Customer_Address, Restaurant, Menu, Menu_Item, Orders, Order_Item, Payment, Delivery_Partner, and Delivery.

> **Speaker notes:** This is the project’s existing 3300 × 2200 pixel ER export. It marks primary and foreign keys and Crow’s Foot relationships. Its relationship list was checked against the SQLite schema’s foreign-key declarations.

---

## Slide 9 — Database Schema and Normalization

- Eleven SQLite tables separate customer/address, restaurant/menu, order, payment, and delivery facts.
- `customer_address` resolves the many-to-many relationship between customers and addresses.
- `order_item` resolves order-to-menu-item lines and stores the purchased name and price snapshot.
- The normalization document analyzes UNF, 1NF, 2NF, and 3NF, including the composite key `(customer_id, address_id)`.
- Monetary totals and line values remain stored as transaction/receipt values; the document notes their controlled redundancy.

> **Speaker notes:** The normalization claims follow the actual schema and document the composite-key dependency. The price snapshots preserve historical order details if a menu item’s current name or price later changes.

---

## Slide 10 — SQL Queries and Analytics

- The SQLite demonstration contains **29 executed queries** with captured output.
- Coverage includes joins, `GROUP BY` / `HAVING`, nested and correlated subqueries, CTEs, and window functions.
- Seeded database: **5 orders**, **INR 1,183.50** completed-order revenue.
- Restaurant order counts: Cedar & Spice **2**, Basil Bento **2**, Dosa Corner **1**.
- Average pickup-to-delivery duration: **20.50 minutes** across two qualifying delivery rows.

**Interpretation:** the five seeded ordering hours (08, 12, 13, 19, 20) each have one order; there is no meaningful peak in this sample.

> **Speaker notes:** These are actual SQLite demonstration results, not production forecasts. The SQL set includes `ROW_NUMBER()`, `RANK()`, `DENSE_RANK()`, and `AVG() OVER (PARTITION BY ...)`. The tiny sample makes the hourly result a tie.

---

## Slide 11 — Application Modules and Testing Results

- **Modules:** `app/db.py` configures the engine; `app/repository.py` contains parameterized reads and transactional order creation; `app/streamlit_app.py` provides seven views.
- **SQLite checks:** 11 tables present; foreign keys enabled; `foreign_key_check` returned no violations.
- **Application checks:** AppTest navigated all seven views with zero uncaught exceptions.
- **Order transaction:** isolated seeded-database test created one order, two lines, and one delivery; a forced line-insert failure rolled back the order and delivery.
- **MySQL:** schema and scripts reviewed; MySQL runtime execution was not verified.

> **Speaker notes:** The order-write and rollback checks used an isolated in-memory seeded database, so they did not add records to the project’s sample database. AppTest emitted warnings, but no uncaught application errors. The smoke-test report contains the detailed cases and observations.

---

## Slide 12 — Conclusion and Future Enhancements

- The project delivers a documented 11-table design, SQLite implementation, seeded data, analytics, and a Streamlit prototype.
- Recorded SQLite checks cover schema integrity, query execution, navigation, and transactional rollback.
- The five-order sample supports demonstration, not representative demand conclusions.
- MySQL deployment remains unverified.
- Future work documented in the report includes persisted automated tests, MySQL service-backed validation, authentication, and production payment/workflow integration.

> **Speaker notes:** The project is suitable as an academic database and application prototype. The next steps should strengthen operational workflows and validation before any production use.

---

## Project evidence

- [Final project report](final-project-report.md)
- [ER diagram source and relationship validation](er-diagram.md)
- [Normalization analysis](normalization-3nf.md)
- [Executed SQLite query demonstration](sql-query-demonstration.md)
- [SQLite and application smoke-test report](smoke-test-report.md)
- [Requirements audit](project-requirements-audit.md)
