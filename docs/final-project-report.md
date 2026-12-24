# Online Food Delivery Database Management System

## Final Project Report

**Database backend for local development:** SQLite  
**Application:** Python and Streamlit  
**Data access:** SQLAlchemy  
**Analytics charts:** Plotly Express  
**Report date:** 24 December 2026

## 1. Abstract

This project models the core data and workflow of an online food-delivery service. Its relational model covers customers, saved addresses, restaurants, menus, orders, payment attempts, delivery partners, and deliveries in eleven tables. The local implementation uses a SQLite database file, `food_delivery.db`, and retains a separate MySQL schema and seed script for possible future deployment. A Streamlit application provides database-backed dashboard metrics, customer and restaurant browsing, order placement, order history and tracking, and restaurant and delivery analytics. The project includes MySQL and SQLite analytics query sets, a Mermaid ER diagram, normalization analysis, and a query demonstration generated from the seeded SQLite data. Validation against SQLite 3.50.4 exercised schema creation, foreign keys and checks, application repository operations, Streamlit page navigation, order transactions, and SQL queries. MySQL scripts were reviewed but not runtime-tested because a MySQL server was not available.

## 2. Introduction

Online food delivery joins several independent activities: customer and address management, restaurant menu publication, order capture, payment attempts, restaurant preparation, delivery assignment, and fulfillment. A database must preserve the relationships between these activities while keeping changing profile/catalog data separate from historical transaction facts.

This project provides a normalized relational design and a small operational application. SQLite was selected as the default local backend so the project runs without installing a separate database server. SQLAlchemy is used for connections and parameterized queries, while the schema preserves a MySQL version for future deployment. The application exposes project data through Streamlit and uses Plotly for interactive visualizations.

## 3. Problem Statement

A simple spreadsheet or wide order record can repeat customer, restaurant, menu, payment, and delivery information across many rows. Repeating item/payment groups make the data difficult to query and can cause update, insertion, and deletion anomalies. A database-only design also does not give a user a convenient way to browse menus, place an order, or follow its delivery status.

The project addresses these problems by defining explicit entities and keys, separating independent facts, retaining transaction-time snapshots, and providing an application that reads and writes the resulting database.

## 4. Objectives

1. Model the food-delivery workflow with an ER diagram and relational schema.
2. Explain normalization from an unnormalized order record through 1NF, 2NF, and 3NF.
3. Implement the approved eleven-table schema with primary keys, foreign keys, unique indexes, and checks.
4. Load realistic sample records for repeatable local demonstrations.
5. Demonstrate SQL joins, aggregation, subqueries, CTEs, and window functions.
6. Analyze order volume, revenue, item popularity, delivery duration, and partner activity.
7. Provide a Streamlit interface for browsing, order placement, order history, and tracking.
8. Verify implementation behavior against the actual SQLite database and report MySQL runtime status accurately.

## 5. Scope of the Project

### Included

- Eleven relational tables covering customer, address, restaurant, menu, item, order, payment, and delivery data.
- SQLite schema, seed data, and initializer for local development.
- Separate MySQL schema and seed scripts for future deployment.
- SQLite and MySQL analytics SQL files.
- Streamlit dashboard, customer and menu browsing, order placement, order history, tracking, and analytics views.
- Database-backed output and charts. Dashboard metrics are selected from the database rather than embedded as constants.
- Documentation of workflow, ER relationships, normalization, setup, query outputs, tests, and limitations.

### Outside the current scope

The application does not provide customer registration or profile editing, restaurant staff status management, partner onboarding, live payment processing, authentication/authorization, or production deployment. Payment rows in the sample data represent stored payment attempts; they do not connect to a payment provider.

## 6. Existing System and Proposed System

### Existing/baseline system

At the beginning of the project there was no integrated application and database implementation. The initial design phase documented a workflow and proposed an ER model. The first implementation used MySQL SQL files, which require an installed MySQL service for runtime use. A flat-file or spreadsheet approach would also leave repeating order items and duplicated profile data difficult to manage consistently.

### Proposed system

The completed local system uses a relational SQLite database with foreign-key enforcement and a Streamlit front end. SQLAlchemy provides the database engine and parameterized query execution. A separate MySQL DDL and seed set remains available; it is not represented as runtime-tested. The model stores customer, restaurant, menu, payment, and partner facts in their own tables and stores order item and delivery facts as related rows.

## 7. Functional and Non-functional Requirements

### Functional requirements

| ID | Requirement | Implemented behavior |
|---|---|---|
| F1 | Show dashboard metrics | Displays total orders, completed INR order revenue, active customers, and recent order activity from SQLite queries. |
| F2 | Display customer information | Searches customer name, email, or phone and displays saved addresses. |
| F3 | Browse restaurants and menus | Lists active restaurants and currently available items on active/in-date menus. |
| F4 | Place an order | Selects an active customer, their saved address, a restaurant, menu items, and quantities. Prices are read from the database. |
| F5 | View order history | Lists the selected customer's orders with restaurant and delivery information. |
| F6 | Track an order | Displays order lifecycle, delivery lifecycle, partner details, and timestamps. |
| F7 | Analyze restaurant performance | Reports order counts, completed INR revenue, average completed order value, and popular purchased item snapshots. |
| F8 | Analyze delivery performance | Reports partner delivery counts and average pickup-to-delivery duration. |
| F9 | Maintain relational integrity | Uses SQLite primary keys, foreign keys, unique constraints, partial unique index, and checks. |

### Non-functional requirements

| Category | Requirement and implementation |
|---|---|
| Maintainability | Database engine, repository operations, and Streamlit views are separated into `app/db.py`, `app/repository.py`, and `app/streamlit_app.py`. |
| Data integrity | Foreign keys are enabled for each SQLite SQLAlchemy connection. Order creation is transactional. |
| Query safety | Repository SQL uses SQLAlchemy `text()` with bound parameters. User-provided item prices are not accepted. |
| Configuration | SQLite path and optional pricing values are read from environment settings; credentials are only relevant to the optional MySQL backend. |
| Local operation | SQLite is included with Python and requires no separate database server for development. |
| Analytics | Plotly charts are based on database result sets; no dashboard metric is hardcoded. |
| Compatibility | SQLite 3.25 or newer is required by the project setup for window-function query support. |

## 8. Technology Stack

| Technology | Project use |
|---|---|
| Python | Application and database initialization code. |
| SQLite / `sqlite3` | Local embedded database file and DDL/query execution. |
| SQLAlchemy | Engine management, parameterized SQL, result mapping, and transaction boundaries. |
| Streamlit | Dashboard, navigation, forms, tables, and order tracking UI. |
| pandas | Tabular result presentation and chart data frames. |
| Plotly Express | Interactive bar charts for daily order activity, restaurant revenue, item volume, and partner duration. |
| python-dotenv | Loads local `.env` settings. |
| MySQL / PyMySQL | Retained optional deployment backend and SQL scripts; no local MySQL runtime test was performed. |

SQLite is an embedded database and can be accessed through Python's `sqlite3` module [1]. SQLAlchemy documents its SQLite dialect and connection behavior [2]. Streamlit supplies the application UI API [3], and Plotly Express supplies the chart API used by the application [4].

## 9. System Architecture

The application uses a single Streamlit entry point and a repository layer. The default engine points to a local SQLite file. The initializer creates the schema and loads the seed records before the UI is started.

```mermaid
flowchart LR
    U[User] --> UI[Streamlit application<br/>app/streamlit_app.py]
    UI --> R[Repository functions<br/>app/repository.py]
    R --> SA[SQLAlchemy Engine<br/>app/db.py]
    SA --> DB[(food_delivery.db<br/>SQLite)]
    CFG[.env / environment<br/>DB_BACKEND, SQLITE_DB_PATH] --> SA
    INIT[database/init_db.py] --> SCHEMA[SQLite schema and seed scripts]
    SCHEMA --> DB
    R --> DF[pandas result frames]
    DF --> PX[Plotly Express charts]
    PX --> UI
    SA -. optional DB_BACKEND=mysql .-> MYSQL[(MySQL deployment backend<br/>runtime unverified)]
```

**Read path:** a view calls a repository function; the repository executes a parameterized SQL statement through SQLAlchemy and returns mapped rows. **Write path:** order placement validates selected rows and loads current prices, then inserts the order, order item snapshots, and delivery record in one `engine.begin()` transaction. SQLite foreign keys are enabled through a SQLAlchemy connection event. The optional MySQL engine requires `DB_BACKEND=mysql` and MySQL environment settings.

## 10. ER Diagram

The ER model contains all eleven implemented tables. Customer/address is many-to-many through `customer_address`; order/menu-item is represented through order headers and `order_item`. Each delivery belongs to exactly one order, and the unique `delivery.order_id` allows at most one delivery per order. Partner assignment and the menu-item reference on an order item are nullable.

![High-resolution SQLite ER diagram](er-diagram.png)

The complete Mermaid source, attributes, key markers, cardinalities, and validation notes are in [`er-diagram.md`](er-diagram.md). The PNG is a 3300 × 2200, 300-DPI export. No Streamlit UI screenshots are present in the project; the ER diagram is the available project visual.

## 11. Relational Database Schema

All tables use integer primary keys except the composite key on `customer_address`. Foreign keys use `ON UPDATE RESTRICT ON DELETE RESTRICT`. `INTEGER`, `TEXT`, and `NUMERIC` are SQLite storage declarations.

| Table | Primary key | Foreign keys and role |
|---|---|---|
| `customer` | `customer_id` | Customer name, unique email, phone, creation time, active flag. |
| `address` | `address_id` | Reusable postal/geographic address for saved customer and restaurant relationships. |
| `customer_address` | `(customer_id, address_id)` | Both columns are FKs; stores customer-specific label/default flag and association timestamp. |
| `restaurant` | `restaurant_id` | `address_id -> address`; restaurant identity, cuisine, hours, contact, active flag. |
| `menu` | `menu_id` | `restaurant_id -> restaurant`; menu name, date validity, active flag. |
| `menu_item` | `menu_item_id` | `menu_id -> menu`; current item name/description/price/availability/category. |
| `orders` | `order_id` | `customer_id -> customer`, `restaurant_id -> restaurant`; lifecycle, totals, currency, delivery-address snapshot. |
| `order_item` | `order_item_id` | `order_id -> orders`, nullable `menu_item_id -> menu_item`; historical name/price snapshots, quantity, line total. |
| `payment` | `payment_id` | `order_id -> orders`; provider, reference, amount, status, attempt/settlement times. |
| `delivery_partner` | `delivery_partner_id` | Unique phone; profile, vehicle type, status, joined time. |
| `delivery` | `delivery_id` | Unique `order_id -> orders`, nullable `delivery_partner_id -> delivery_partner`; delivery status and timestamps. |

Additional integrity rules include unique customer email, unique delivery-partner phone, unique `(provider, provider_reference)` where references are populated, unique delivery order ID, a partial unique index enforcing at most one default address per customer, status checks, amount checks, valid coordinate ranges, menu date order, and delivery timestamp/assignment checks. The schema deliberately does not require every order to have a line at the database row-constraint level; application order placement writes at least one selected line in the same transaction.

## 12. Normalization (UNF, 1NF, 2NF, 3NF)

### Unnormalized form (UNF)

A single order sheet could contain a customer object, restaurant object, delivery address, an item list, a payment-attempt list, and a delivery object in one row. Order 1001 illustrates two repeating item values (Paneer Tikka Bowl and Gulab Jamun). Lists are non-atomic and a flat table repeats profile/catalog data.

### First Normal Form (1NF)

1NF requires atomic column values, removal of repeating groups, and a primary key per row. The project stores each purchased item in a distinct `order_item` row, each payment attempt in a `payment` row, and each saved customer/address link in `customer_address`. The tables have their own primary keys; `customer_address` uses the composite primary key `(customer_id, address_id)`.

### Second Normal Form (2NF)

2NF removes partial dependencies on only part of a composite candidate key. The actual composite-key example is `customer_address`: `(customer_id, address_id) -> label, is_default, added_at`. Neither key component alone determines the association metadata. Customer profile fields live in `customer`, while address fields live in `address`. Most other tables use a single-column surrogate primary key, so partial dependency on part of a composite primary key does not apply to those tables. `order_item` does not declare `(order_id, menu_item_id)` as unique; it uses `order_item_id` and permits multiple lines for one item.

### Third Normal Form (3NF)

3NF separates non-key profile and catalog attributes that would otherwise be transitively dependent on transaction keys. In a flattened order row, `order_id -> customer_id -> customer_email`; the implementation stores customer email only in `customer`. Likewise restaurant name stays in `restaurant`, partner profile details in `delivery_partner`, menu identity in `menu`, and current catalog facts in `menu_item`. Independent address, payment, and delivery facts are also separate.

Historical order-item name and unit price snapshots are retained because current menu values may change after purchase. Order delivery address fields are snapshots because a customer may later edit a saved address. The schema also stores `line_total`, `subtotal`, and `total_amount`, although they are arithmetically derivable and protected by checks. Under a strict definition counting arithmetic dependencies, these are controlled redundant transaction values rather than mathematically irredundant 3NF attributes. The existing schema retains them for receipt/history use; it was not altered for this report. Full analysis appears in [`normalization-3nf.md`](normalization-3nf.md).

## 13. Database Implementation

The local initializer [`database/init_db.py`](../database/init_db.py) applies [`database/sqlite/schema.sql`](../database/sqlite/schema.sql) and [`database/sqlite/seed_data.sql`](../database/sqlite/seed_data.sql). It checks the SQLite version and runs a foreign-key check. It is safe to rerun because the sample SQL uses conflict updates. By default the database is `food_delivery.db` in the project root; `SQLITE_DB_PATH` can override the location.

The seed database contains:

| Table | Rows |
|---|---:|
| address | 5 |
| customer | 4 |
| customer_address | 5 |
| restaurant | 3 |
| menu | 3 |
| menu_item | 7 |
| orders | 5 |
| order_item | 8 |
| payment | 5 |
| delivery_partner | 3 |
| delivery | 4 |

SQLite foreign keys are enabled at connection time. The local schema has 12 declared FK references. Actual foreign-key enforcement and invalid-write behavior were tested. SQLite's foreign-key documentation describes FK checks and enabling support [5].

The MySQL implementation remains separate in [`database/schema/schema.sql`](../database/schema/schema.sql) and [`database/seeds/seed_data.sql`](../database/seeds/seed_data.sql). It creates `food_delivery_db` with InnoDB tables, MySQL types, and checks. That version was not run against a MySQL instance in this environment.

## 14. SQL Queries and Analytics

The project has 29 numbered MySQL queries in [`sql/analytics_queries.sql`](../sql/analytics_queries.sql), 26 SQLite queries in [`database/sqlite/analytics_queries.sql`](../database/sqlite/analytics_queries.sql), and 29 fully demonstrated SQLite queries with actual output in [`sql-query-demonstration.md`](sql-query-demonstration.md). The sets cover basic filtering, `DISTINCT`, aggregates, inner and left joins, multi-table joins, `GROUP BY`, `HAVING`, nested and correlated subqueries, CTEs, and `ROW_NUMBER()`, `RANK()`, `DENSE_RANK()`, and `AVG() OVER (PARTITION BY ...)`. SQLite documents `OVER` and partitioned window functions [6].

Selected results from the seeded SQLite database are:

| Analysis | Actual seeded result |
|---|---|
| Total orders | 5 |
| Completed INR order revenue | INR 1,183.50 |
| Average order total across all statuses | INR 450.15 |
| Top restaurants by order count | Cedar & Spice 2; Basil Bento 2; Dosa Corner 1 |
| Top restaurants by completed INR revenue | Basil Bento INR 733.75; Cedar & Spice INR 449.75; Dosa Corner INR 0.00 |
| Peak ordering hours | Five recorded hours (08, 12, 13, 19, 20), one order each; 08 appears first under ascending-hour tie-break. |
| Average pickup-to-delivery duration | 20.50 minutes across two delivered rows with both timestamps. |
| Best-selling item snapshots | Teriyaki Tofu Bento and Masala Dosa, two units each. Teriyaki Tofu Bento line sales total INR 620.00 in included orders. |
| Customer completed-order spend | Meera Iyer INR 733.75; Aarav Sharma INR 449.75; Kabir Rao and Nisha Patel INR 0.00. |

These results describe a small demonstration dataset; they do not establish statistically representative demand patterns. Seed orders are dated 8–9 April 2026, so they are outside the dashboard's last-14-day chart window at the report date.

## 15. Streamlit Application Modules

| Module | Responsibility |
|---|---|
| [`app/db.py`](../app/db.py) | Loads `.env`, creates a reusable SQLite-default SQLAlchemy engine, enables SQLite FKs, and supports optional MySQL configuration. Reads optional delivery fee and tax settings. |
| [`app/repository.py`](../app/repository.py) | Parameterized dashboard, customer, address, restaurant, menu, history, tracking, and analytics queries. `create_order()` verifies available items/current prices and writes order, line snapshots, and an awaiting-assignment delivery record transactionally. |
| [`app/streamlit_app.py`](../app/streamlit_app.py) | Streamlit navigation and views for dashboard, customers, restaurant/menu browsing, order placement, order history/tracking, restaurant analytics, and delivery performance. Plotly Express renders the charts. |

The current UI uses one Streamlit script with navigation functions rather than separate files per page. No separate web API or frontend framework is included.

## 16. Testing Methodology and Results

Tests were run against the actual local SQLite 3.50.4 database and isolated in-memory seeded databases for write/rollback checks. Results are taken from executed commands and recorded in [`smoke-test-report.md`](smoke-test-report.md), [`project-requirements-audit.md`](project-requirements-audit.md), and [`sql-query-demonstration.md`](sql-query-demonstration.md).

| Test | Actual result |
|---|---|
| SQLite initialization and rerun | Passed; schema/seed initialization is idempotent for the expected sample rows. |
| Entity/schema check | Passed; all 11 tables present. |
| Foreign-key check | Passed; `PRAGMA foreign_keys` returned 1, `PRAGMA foreign_key_check` returned no rows, and 12 FK declarations matched the ER model. |
| Negative integrity checks | Passed; an invalid FK, invalid order status, duplicate delivery/order, and a second default address for one customer were rejected. |
| Repository reads | Passed for dashboard, customer/address search, restaurants/menu, order history/tracking, restaurant analytics, and delivery analytics. |
| Analytics queries | Passed; all 26 SQLite analytics statements executed. All 29 demonstration queries were executed against `food_delivery.db`; Q17 returned no rows because all seeded customers have at least one order. |
| Window functions | Passed in SQLite 3.50.4 for `ROW_NUMBER`, `RANK`, `DENSE_RANK`, and `AVG() OVER`. |
| Streamlit navigation | Passed under AppTest for all seven views with zero uncaught exceptions. Three dashboard metrics rendered. |
| Order transaction | Passed on an isolated in-memory seeded database: one order, two lines, one delivery; subtotal INR 680.00, fee INR 25.00, tax INR 34.00, total INR 739.00. |
| Transaction rollback | Passed; a forced line-insert failure left neither the new order nor delivery row. |
| MySQL runtime | **Not tested.** No MySQL server/client was present. MySQL DDL and query files were inspected statically only. |

The tests are smoke/integration checks performed during development. The repository's `tests/` folder does not contain a persistent formal automated test suite. Streamlit emitted a bare-mode warning and a `use_container_width` deprecation warning during AppTest; no uncaught application error resulted.

## 17. Limitations

1. The seeded dataset has only five orders. Hourly peak results are ties with one order each and should be interpreted as query demonstrations, not business evidence.
2. MySQL runtime compatibility remains unverified in this environment, despite the separate MySQL schema and query files.
3. SQLite is intended for local development and modest single-machine workloads; concurrent production write load and deployment operations were not evaluated.
4. There is no authentication, authorization, account registration, or role separation.
5. Restaurant acceptance and later order/delivery status transitions are not controlled by an administrative UI; they must be changed in the database by an authorized operator.
6. Payment is represented by records and sample attempts; no live provider integration, capture, refund workflow, or payment security assessment is included.
7. Delivery fee and tax default to zero and are environment-configurable; no tax jurisdiction/business policy is implemented.
8. The application places an order with one restaurant at a time. Multi-restaurant carts are not represented as one order.
9. The database does not enforce at least one `order_item` per order with a cross-row constraint. The application writes at least one line as part of its order transaction.
10. The current project has an ER PNG but no saved screenshots of the Streamlit UI.

## 18. Future Enhancements

- Add authentication, role-based access, and an administrative status-update interface.
- Add customer registration/profile management and restaurant/menu management screens.
- Add payment-provider integration with idempotency, settlement, and refund handling.
- Add delivery assignment workflows, partner availability management, and customer notifications.
- Expand sample or privacy-safe production-like data before making demand comparisons; report time zone and currency explicitly.
- Add persisted unit/integration tests and a CI workflow for SQLite, plus a MySQL service-backed compatibility test.
- Add currency-specific analytics if multi-currency orders are enabled.
- Evaluate migrations, backups, deployment, observability, and a server database for higher-concurrency production use.
- Add UI screenshots and accessibility/usability review.

## 19. Conclusion

The project delivers a documented online food-delivery relational model, a local SQLite implementation, seeded records, analytics queries, and a Streamlit tracking application. The design includes eleven tables and explicit key relationships. Normalization documentation explains the transformations and identifies controlled redundancy in stored monetary totals. SQLite validation confirmed schema integrity, repository behavior, transaction rollback, application navigation, and SQL analytics on the seeded data. MySQL remains a deployment-oriented version but has not been runtime-verified. The project is suitable as an academic demonstration and local prototype; the sample data and unimplemented production workflows limit conclusions about live service behavior.

## 20. References

### Project documentation and implementation

1. Project workflow and relationship model, [`docs/workflow.md`](workflow.md).
2. Actual SQLite schema, [`database/sqlite/schema.sql`](../database/sqlite/schema.sql); MySQL schema, [`database/schema/schema.sql`](../database/schema/schema.sql).
3. ER diagram source and export, [`docs/er-diagram.md`](er-diagram.md) and [`docs/er-diagram.png`](er-diagram.png).
4. Normalization analysis, [`docs/normalization-3nf.md`](normalization-3nf.md).
5. SQLite and application smoke-test results, [`docs/smoke-test-report.md`](smoke-test-report.md) and [`docs/project-requirements-audit.md`](project-requirements-audit.md).
6. Executed SQL output demonstration, [`docs/sql-query-demonstration.md`](sql-query-demonstration.md).
7. Application setup and module responsibilities, [`docs/application-setup.md`](application-setup.md), [`app/db.py`](../app/db.py), [`app/repository.py`](../app/repository.py), and [`app/streamlit_app.py`](../app/streamlit_app.py).

### Technology references

8. Python Software Foundation, “`sqlite3` — DB-API 2.0 interface for SQLite databases,” [Python documentation](https://docs.python.org/3/library/sqlite3.html).
9. SQLAlchemy, “SQLite,” [SQLAlchemy 2.0 dialect documentation](https://docs.sqlalchemy.org/en/20/dialects/sqlite.html).
10. Streamlit, [API reference](https://docs.streamlit.io/develop/api-reference).
11. Plotly, [Plotly Express in Python](https://plotly.com/python/plotly-express/).
12. SQLite, [Foreign Key Support](https://www.sqlite.org/foreignkeys.html) and [Window Functions](https://www.sqlite.org/windowfunctions.html).

