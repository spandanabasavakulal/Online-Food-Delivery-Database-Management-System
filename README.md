# Online Food Delivery Database Management System

A database-backed academic prototype for modeling online food orders, exploring relational database concepts, and tracking sample orders through a Streamlit interface.

**Local runtime:** SQLite · **Application:** Python and Streamlit · **Database access:** SQLAlchemy · **Charts:** Plotly

> SQLite is the default local backend and has been exercised against the project database. A separate MySQL schema, seed file, analytics file, and optional SQLAlchemy backend are retained for later deployment; MySQL runtime execution has **not** been verified.

## Table of contents

1. [Project overview](#project-overview)
2. [Key features](#key-features)
3. [Technology stack](#technology-stack)
4. [System architecture](#system-architecture)
5. [Project directory structure](#project-directory-structure)
6. [Installation and setup](#installation-and-setup)
7. [Database configuration](#database-configuration)
8. [Database design](#database-design)
9. [Entity relationship diagram](#entity-relationship-diagram)
10. [Database normalization](#database-normalization)
11. [Application modules](#application-modules)
12. [SQL concepts demonstrated](#sql-concepts-demonstrated)
13. [Analytics and business insights](#analytics-and-business-insights)
14. [Order processing workflow](#order-processing-workflow)
15. [Testing and validation](#testing-and-validation)
16. [Screenshots](#screenshots)
17. [Running and using the application](#running-and-using-the-application)
18. [Troubleshooting](#troubleshooting)
19. [Project documentation](#project-documentation)
20. [Limitations](#limitations)
21. [Future enhancements](#future-enhancements)
22. [Learning outcomes](#learning-outcomes)
23. [Conclusion](#conclusion)
24. [Author and project information](#author-and-project-information)

## Project overview

An online food delivery service has to connect customer profiles and addresses with restaurants, menus, orders, payment attempts, delivery partners, and deliveries. This project represents those records in a relational database so that each business fact can be stored once where appropriate and related through keys. Order and order-item records retain purchase-time address, item-name, and price details needed to describe the original transaction.

The project provides:

- An 11-table SQLite schema and realistic sample records.
- A separate MySQL schema and seed script retained for possible future deployment.
- SQLite and MySQL SQL analytics files, plus a SQLite query document with executed results.
- A Streamlit application for dashboard metrics, customer and restaurant/menu browsing, order placement, order history and tracking, and analytics.

The Streamlit entry point calls repository functions in `app/repository.py`. Those functions execute SQLAlchemy `text()` statements using bound parameters. `app/db.py` builds the engine, defaults to SQLite, and enables SQLite foreign keys for each application connection. For order placement, the repository reads current eligible menu prices and writes the order header, item snapshots, and delivery row in a transaction.

This is an academic demonstration and local prototype. Its sample data and implemented workflows do not represent a complete production delivery service.

## Key features

### Dashboard and business metrics

The dashboard queries the selected database for total orders, completed INR order revenue, and active customers. It also displays recent daily order activity in a Plotly chart. Metric values are database-derived rather than hardcoded. The seeded database currently returns 5 orders, INR 1,183.50 in completed-order revenue, and 4 active customers.

### Customer browsing

Search customer profiles by name, email, or phone and inspect a selected customer's saved addresses. The implemented UI is for browsing; it does not provide registration or profile editing.

### Restaurant and menu browsing

Browse active restaurants and their currently available menu items on active menus. Restaurant and menu editing are not included.

### Order placement

Select a customer, one of that customer's saved addresses, a restaurant, available items, and quantities. The repository validates the customer, address relationship, restaurant, item availability, and configured price values. Prices are loaded from the database, not accepted from the browser. It writes the order, item snapshots, and an `awaiting_assignment` delivery in one transaction.

`DELIVERY_FEE` and `TAX_RATE` can be configured in `.env`; both default to zero. `TAX_RATE` is a fraction, so `0.05` means 5%.

### Order history and tracking

View a selected customer's order history with restaurant, order status, delivery status, timestamps, and partner details when assigned. Look up the detailed tracking record for one of that customer's orders. No staff-facing status update interface is provided.

### Restaurant analytics

Compare restaurant order counts and completed-order revenue, inspect average completed order totals, and review purchased item snapshot sales.

### Delivery performance analytics

Review partner information, assigned/delivered/failed counts, and average pickup-to-delivery duration for deliveries with both timestamps.

## Technology stack

| Technology | Role in this project | Runtime status |
|---|---|---|
| Python | Application logic, SQLite initialization, and SQL query execution | Used locally |
| Streamlit | Dashboard, navigation, forms, tables, and tracking interface | Exercised with AppTest |
| SQLite / Python `sqlite3` | Embedded local database stored in `food_delivery.db` | Tested; SQLite 3.50.4 in recorded smoke test |
| SQLAlchemy | Engine and connection management, bound SQL parameters, and transactions | Used with SQLite; optional MySQL engine exists |
| Plotly Express | Interactive dashboard and analytics charts | Used by the Streamlit views |
| MySQL / PyMySQL | Optional backend plus separate schema, seed, and query files | Runtime not verified |

No separate SQLite server is needed. MySQL server installation is not needed for the default local workflow.

## System architecture

```mermaid
flowchart LR
    User[User] --> UI[Streamlit application<br/>app/streamlit_app.py]
    UI --> Repo[Repository functions<br/>app/repository.py]
    Repo --> Engine[SQLAlchemy engine<br/>app/db.py]
    Engine --> SQLite[(food_delivery.db<br/>SQLite)]
    Init[database/init_db.py] --> Schema[SQLite schema and seed SQL]
    Schema --> SQLite
    Repo --> Charts[Plotly charts]
    Env[.env and environment variables] --> Engine
    Engine -. optional backend<br/>runtime unverified .-> MySQL[(MySQL)]
```

On reads, a Streamlit view calls a repository function, which executes a SQL statement with bound user values and returns rows for tables or charts. On writes, the order function performs validation and inserts related records inside `engine.begin()`: the context commits on success and rolls back on an exception. A SQLAlchemy connection event runs `PRAGMA foreign_keys = ON` for SQLite connections.

## Project directory structure

The following tree lists the current project source, SQL, configuration, and documentation files. It omits the virtual environment, generated SQLite database, Python caches, and `.git` internals.

```text
.
├── app/
│   ├── __init__.py
│   ├── db.py
│   ├── repository.py
│   ├── streamlit_app.py
│   └── pages/
│       └── .gitkeep
├── data/
│   └── samples/
│       └── .gitkeep
├── database/
│   ├── init_db.py
│   ├── schema/
│   │   ├── schema.sql                 # MySQL DDL
│   │   └── .gitkeep
│   ├── seeds/
│   │   ├── seed_data.sql              # MySQL sample rows
│   │   └── .gitkeep
│   ├── queries/
│   │   └── .gitkeep
│   └── sqlite/
│       ├── analytics_queries.sql
│       ├── schema.sql
│       └── seed_data.sql
├── docs/
│   ├── application-setup.md
│   ├── database-setup.md
│   ├── er-diagram.md
│   ├── er-diagram.png
│   ├── er-diagram/
│   │   ├── food_delivery.mmd
│   │   └── .gitkeep
│   ├── final-project-report.md
│   ├── normalization-3nf.md
│   ├── normalization.md
│   ├── project-presentation.md
│   ├── project-requirements-audit.md
│   ├── relational-schema.md
│   ├── smoke-test-report.md
│   ├── sql-query-demonstration.md
│   └── workflow.md
├── sql/
│   └── analytics_queries.sql           # MySQL analytics
├── src/
│   └── food_delivery/
│       └── .gitkeep                    # Reserved; current app code is under app/
├── tests/
│   └── .gitkeep                        # No persistent test suite currently present
├── .env.example
├── .gitignore
├── README.md
└── requirements.txt
```

Important paths:

| Path | Purpose |
|---|---|
| `app/db.py` | Environment loading and SQLite-default or optional MySQL engine configuration |
| `app/repository.py` | Parameterized database reads, analytics, and transactional order creation |
| `app/streamlit_app.py` | Streamlit navigation and all seven views |
| `database/init_db.py` | Applies the SQLite schema and seed SQL and checks foreign-key integrity |
| `database/sqlite/` | Local SQLite schema, seed data, and analytics SQL |
| `database/schema/` and `database/seeds/` | Separate MySQL schema and sample data |
| `sql/analytics_queries.sql` | MySQL analytics query set |
| `docs/` | Design, normalization, validation, demonstration, report, and presentation documentation |

The `app/pages`, `data/samples`, `database/queries`, `database/schema` placeholder, `database/seeds` placeholder, `src/food_delivery`, and `tests` directories contain `.gitkeep` placeholders where shown; they are not separate implemented application pages, data sets, or a persistent test suite.

## Installation and setup

### Prerequisites

- Windows 10/11 with PowerShell.
- Python 3.10 or newer. Python supplies the SQLite driver used by this project.
- Git if cloning from GitHub.
- Internet access during package installation.

MySQL and MySQL Workbench are not prerequisites for local SQLite use.

### Clone the project

The repository URL below is the `origin` URL configured in this project's Git configuration:

```powershell
Set-Location "$HOME\Desktop"
git clone https://github.com/spandanabasavakulal/Online-Food-Delivery-Database-Management-System.git
Set-Location '.\Online-Food-Delivery-Database-Management-System'
```

If the repository is already on your computer, open PowerShell in its project root instead.

### Create a virtual environment and install packages

Run from the project root:

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install --upgrade pip
python -m pip install -r requirements.txt
```

`venv` creates an isolated Python environment. Activation makes the following `python` and `pip` commands use it. `requirements.txt` installs Streamlit, SQLAlchemy, PyMySQL, python-dotenv, Plotly, and pandas. PyMySQL is only used if the optional MySQL backend is selected.

If activation is blocked by the current PowerShell policy, a process-scoped workaround is:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
.\.venv\Scripts\Activate.ps1
```

This setting applies only to the current PowerShell process. Alternatively, skip activation and use `.\.venv\Scripts\python.exe` in place of `python` in the commands below.

### Configure and initialize SQLite

```powershell
Copy-Item .env.example .env
python database/init_db.py
```

The first command creates the local environment file. SQLite is selected by default and stores the database at `food_delivery.db` in the project root. The second command creates the tables, loads or updates the sample records, checks the SQLite version required for window-function analytics, and checks foreign-key integrity. It is safe to rerun with the project's seed scripts.

To create the schema without sample rows:

```powershell
python database/init_db.py --no-seed
```

Do not commit `.env` or the generated `food_delivery.db`; both are ignored by `.gitignore`.

### Start the application

```powershell
python -m streamlit run app/streamlit_app.py
```

Streamlit prints a local address in the terminal and normally opens it in a browser. The command is run from the project root so package imports and relative project configuration resolve correctly.

## Database configuration

### Default SQLite backend

The app reads `.env` from the project root. The relevant defaults from `.env.example` are:

```dotenv
DB_BACKEND=sqlite
SQLITE_DB_PATH=food_delivery.db
DELIVERY_FEE=0.00
TAX_RATE=0.00
```

`SQLITE_DB_PATH` may be absolute or relative to the project root. SQLite foreign-key enforcement is enabled for each SQLAlchemy SQLite connection. The initializer also enables foreign keys while loading/checking the schema. The schema declares keys and constraints; the initializer requires SQLite 3.25 or newer for the analytic window functions.

### Optional MySQL backend

MySQL scripts are preserved separately:

- DDL: `database/schema/schema.sql` (creates/uses `food_delivery_db`).
- Seed records: `database/seeds/seed_data.sql`.
- Analytics: `sql/analytics_queries.sql`.

The DDL targets MySQL 8.0.16 or newer. To select the optional application connection, configure the following `.env` values and provide a reachable MySQL service:

```dotenv
DB_BACKEND=mysql
DB_HOST=localhost
DB_PORT=3306
DB_NAME=food_delivery_db
DB_USER=your_mysql_user
DB_PASSWORD=your_mysql_password
```

Fill in real credentials locally and keep them private. The SQLAlchemy MySQL URL uses the PyMySQL driver. The supplied MySQL DDL and query files have been inspected, but this project's MySQL runtime has not been tested. SQLite execution results must not be interpreted as MySQL compatibility results.

### Environment variables

| Variable | Purpose | Default / requirement |
|---|---|---|
| `DB_BACKEND` | Selects `sqlite` or `mysql` | `sqlite` |
| `SQLITE_DB_PATH` | SQLite database file path | `food_delivery.db` |
| `DB_HOST` | MySQL server host | Required when using MySQL |
| `DB_PORT` | MySQL port | `3306` |
| `DB_NAME` | MySQL database | `food_delivery_db` in `.env.example` |
| `DB_USER` | MySQL username | Required when using MySQL |
| `DB_PASSWORD` | MySQL password | Required when using MySQL |
| `DELIVERY_FEE` | Fee used for new orders | `0` |
| `TAX_RATE` | Fractional tax rate for new orders, from 0 through 1 | `0` |

## Database design

The SQLite schema is in [`database/sqlite/schema.sql`](database/sqlite/schema.sql). All tables use integer primary keys except `customer_address`, which has a composite primary key. The `orders` table has a unique `order_id` relationship from `delivery` (at most one delivery row per order). There are 12 declared foreign-key references. Foreign keys use `ON UPDATE RESTRICT ON DELETE RESTRICT`.

| Table | Purpose and important columns | Primary key | Foreign keys and relationships | Notable constraints |
|---|---|---|---|---|
| `customer` | Customer identity and profile: `full_name`, `email`, `phone`, `created_at`, `is_active` | `customer_id` | Referenced by `customer_address` and `orders` | Email unique; non-empty name/email; active flag check |
| `address` | Reusable postal/geographic address: `line1`, `line2`, `city`, `region`, `postal_code`, `country_code`, `latitude`, `longitude`, `created_at` | `address_id` | Referenced by `customer_address` and `restaurant` | Country code length/case; latitude/longitude ranges |
| `customer_address` | Customer-to-address association with `label`, `is_default`, and `added_at` | `(customer_id, address_id)` | `customer_id` → `customer`; `address_id` → `address` | Pair is unique by PK; partial unique index permits at most one default address per customer |
| `restaurant` | Restaurant profile and opening-time facts: `address_id`, `name`, `phone`, `email`, `cuisine_type`, `opens_at`, `closes_at`, `is_active`, `created_at` | `restaurant_id` | `address_id` → `address`; referenced by `menu` and `orders` | Required non-empty name; active flag check |
| `menu` | Restaurant menu and validity period: `restaurant_id`, `name`, `valid_from`, `valid_to`, `is_active` | `menu_id` | `restaurant_id` → `restaurant`; referenced by `menu_item` | Valid-to cannot precede valid-from when both are set |
| `menu_item` | Current catalog items: `menu_id`, `name`, `description`, `current_price`, `is_available`, `category` | `menu_item_id` | `menu_id` → `menu`; optionally referenced by `order_item` | Non-empty name; nonnegative price; availability check |
| `orders` | Order header, lifecycle times (`placed_at`, `accepted_at`, `ready_at`, `completed_at`), delivery-address snapshot (`delivery_address_line1`, `delivery_address_line2`, `delivery_city`, `delivery_region`, `delivery_postal_code`, `delivery_country_code`), and totals (`subtotal`, `delivery_fee`, `tax_amount`, `total_amount`, `currency_code`); also `customer_id`, `restaurant_id`, `status` | `order_id` | `customer_id` → `customer`; `restaurant_id` → `restaurant`; referenced by `order_item`, `payment`, and `delivery` | Status and currency checks; nonnegative totals; total must equal subtotal + fee + tax to 2 decimals |
| `order_item` | Purchased order lines with historical values: `order_id`, nullable `menu_item_id`, `item_name_snapshot`, `unit_price_snapshot`, `quantity`, `line_total`, `special_instructions` | `order_item_id` | `order_id` → `orders`; `menu_item_id` → `menu_item` | Positive quantity; nonnegative price/line total; line total matches snapshot price × quantity to 2 decimals |
| `payment` | Payment attempts: `order_id`, `provider`, `provider_reference`, `amount`, `currency_code`, `status`, `attempted_at`, `settled_at` | `payment_id` | `order_id` → `orders` | Nonnegative amount; status/currency checks; unique `(provider, provider_reference)`; settlement time check |
| `delivery_partner` | Partner profile and availability: `full_name`, `phone`, `vehicle_type`, `status`, `joined_at` | `delivery_partner_id` | Referenced optionally by `delivery` | Phone unique; partner status check; non-empty name |
| `delivery` | Delivery assignment and timestamps: `order_id`, nullable `delivery_partner_id`, `status`, `assigned_at`, `picked_up_at`, `delivered_at`, `pickup_notes`, `dropoff_notes` | `delivery_id` | `order_id` → `orders`; optional `delivery_partner_id` → `delivery_partner` | `order_id` unique; status/time checks; non-awaiting/non-cancelled statuses require a partner |

### Relationships

- One customer can have many orders; each order references one customer.
- One restaurant can have many menus and orders; each menu and order references one restaurant.
- One menu can have many menu items; each menu item belongs to one menu.
- Customers and addresses are many-to-many through `customer_address`.
- One order can have many order items and payment attempts.
- A menu item can appear on many order-item rows; its order-item reference is nullable so the snapshot can remain if the catalog association is absent.
- One order can have zero or one delivery row because `delivery.order_id` is unique; each delivery belongs to one order.
- A delivery partner can be associated with many deliveries; a delivery's partner is nullable before assignment.
- Each restaurant has a required address reference, while an address may be referenced by multiple restaurants.

An `orders` row stores a copy of destination address fields by design. That snapshot preserves the address used when the order was placed even if the customer's saved address is later edited. The order-item name and unit-price snapshots similarly represent purchase-time values.

## Entity relationship diagram

The PNG below is the existing high-resolution diagram generated from the actual SQLite schema. The source and FK relationship validation are documented in [`docs/er-diagram.md`](docs/er-diagram.md).

![Crow's Foot ER diagram of the 11-table SQLite schema](docs/er-diagram.png)

The diagram shows all 11 entities, primary and foreign keys, and Crow's Foot cardinality. `customer_address` resolves the customer/address many-to-many relationship. The schema and diagram list 12 FK references; the relationship validation is recorded in the ER document and normalization document.

## Database normalization

Normalization reduces repeated facts and the risk of update, insertion, and deletion anomalies.

- **UNF:** A single order record with a repeating list of item names, quantities, and prices is not a suitable relational row structure. It mixes customer, restaurant, address, and multiple item facts.
- **1NF:** Store atomic values and one order item per row. Give entity rows a key; use `(customer_id, address_id)` as the actual association-table key.
- **2NF:** For composite-key relations, every non-key attribute must depend on the whole key. In `customer_address`, association metadata depends on the customer/address pair. Other entity tables have single-column primary keys, so partial dependency does not apply to them.
- **3NF:** Keep customer, restaurant, menu, item, partner, payment, and order facts in their own relations instead of repeating descriptive attributes through an order. Foreign keys connect those facts.

The actual-schema analysis, table-by-table discussion, functional dependencies, and examples are in [`docs/normalization-3nf.md`](docs/normalization-3nf.md). One documented qualification is that `line_total`, `subtotal`, and `total_amount` are derivable monetary values retained as transaction/receipt values and constrained by checks where declared. They are controlled redundancy; the document does not claim that every stored derived value has been eliminated. Price and item-name snapshots in `order_item` and the address snapshot in `orders` preserve history rather than copy the current profile as a mutable fact.

## Application modules

The application uses one Streamlit entry point with navigation functions rather than separate page files.

| Module / view | User input | Processing and database work | Output |
|---|---|---|---|
| `app/db.py` | Environment configuration | Loads `.env`; creates SQLite or optional MySQL SQLAlchemy engine; enables SQLite FKs | Reusable database engine or a configuration error |
| Dashboard (`render_dashboard`) | Navigation selection | Calls dashboard metric and daily-order repository queries | Order, completed INR revenue, active-customer metrics, and recent activity chart |
| Customers (`render_customers`) | Search text and customer selection | Searches name/email/phone and loads saved addresses | Customer details and address table |
| Restaurants & menus (`render_restaurants`) | Restaurant selection | Reads active restaurant and currently available menu rows | Restaurant details and menu-item table |
| Place an order (`render_order_placement`) | Customer, saved address, restaurant, item selections, quantities | Validates selections; repository reads current prices and writes order, item snapshots, and delivery transactionally | New order identifier or validation/database error |
| Order history & tracking (`render_tracking`) | Customer and one of that customer's orders | Loads order history and joined order/delivery/partner details | Order lifecycle, delivery state, timestamps, and partner info when present |
| Restaurant analytics (`render_analytics`) | Navigation selection | Runs restaurant and menu-sales queries | Restaurant performance tables and Plotly charts |
| Delivery performance (`render_delivery`) | Navigation selection | Aggregates partner and delivery records | Partner metrics and delivery-duration chart |
| `app/repository.py` | Values passed by the view | Parameterized SQL through SQLAlchemy `text()`; `create_order()` uses `engine.begin()` | Mapped rows or created order ID |

There is no separate REST API. SQL data access lives in the repository module, not in a page-per-file layout.

## SQL concepts demonstrated

The project contains 26 numbered SQLite analytics statements in `database/sqlite/analytics_queries.sql`, 29 MySQL analytics statements in `sql/analytics_queries.sql`, and 29 SQLite demonstration queries with actual output in [`docs/sql-query-demonstration.md`](docs/sql-query-demonstration.md). The demonstration document records execution against `food_delivery.db`; its query 17 (`NOT EXISTS`, customers with no orders) correctly returns no rows for the current seed because all four seeded customers have at least one order.

The included query sets demonstrate:

- `SELECT`, `WHERE`, `ORDER BY`, `DISTINCT`, and bound filter parameters.
- `COUNT`, `SUM`, `AVG`, `MIN`, and `MAX` with `GROUP BY` and `HAVING`.
- `INNER JOIN`, `LEFT JOIN`, and multi-table joins across customers, restaurants, orders, items, payments, and deliveries.
- Scalar, nested, and correlated subqueries including `EXISTS` / `NOT EXISTS` patterns.
- Common table expressions (`WITH`) for daily and restaurant aggregates.
- Window functions `ROW_NUMBER()`, `RANK()`, `DENSE_RANK()`, and `AVG() OVER (PARTITION BY ...)`.
- Schema constraints and transactions used by application writes.

Representative SQLite examples are taken from `database/sqlite/analytics_queries.sql`:

**Restaurants with at least two orders (`JOIN`, `GROUP BY`, `HAVING`):**

```sql
SELECT r.restaurant_id, r.name, COUNT(o.order_id) AS order_count
FROM restaurant AS r
JOIN orders AS o ON o.restaurant_id = r.restaurant_id
GROUP BY r.restaurant_id, r.name
HAVING COUNT(o.order_id) >= 2
ORDER BY order_count DESC, r.name;
```

**Customers with no orders (correlated `NOT EXISTS`):**

```sql
SELECT c.customer_id, c.full_name
FROM customer AS c
WHERE NOT EXISTS (
    SELECT 1
    FROM orders AS o
    WHERE o.customer_id = c.customer_id
);
```

**Number each customer's orders newest first (`ROW_NUMBER`):**

```sql
SELECT order_id, customer_id, placed_at,
       ROW_NUMBER() OVER (
           PARTITION BY customer_id
           ORDER BY placed_at DESC, order_id DESC
       ) AS order_number
FROM orders;
```

See the query demonstration for the full executable set, explanation, and seeded output.

## Analytics and business insights

The following are actual results documented from the seeded SQLite database. They are a small demonstration sample, not estimates for a real delivery market.

| Metric | Seeded result | Meaning / qualification |
|---|---:|---|
| Total orders | 5 | Number of rows in `orders` |
| Completed INR order revenue | INR 1,183.50 | Sum of `total_amount` for completed INR orders, not payment-provider settlement data |
| Average order total, all statuses | INR 450.15 | Mean order total across all five seeded orders |
| Restaurants by order count | Cedar & Spice 2; Basil Bento 2; Dosa Corner 1 | Count of associated order rows; the first two tie |
| Completed revenue by restaurant | Basil Bento INR 733.75; Cedar & Spice INR 449.75; Dosa Corner INR 0.00 | Completed INR order totals grouped by restaurant |
| Average delivery duration | 20.50 minutes | Average from pickup to delivery over two delivered rows with both timestamps |
| Highest item snapshot unit counts | Teriyaki Tofu Bento 2; Masala Dosa 2 | Item-name snapshots in the demonstrated sales query; seed is too small for demand conclusions |
| Customer completed-order spending | Meera Iyer INR 733.75; Aarav Sharma INR 449.75; Kabir Rao INR 0.00; Nisha Patel INR 0.00 | Completed INR order totals grouped by customer |

The five recorded ordering hours (08, 12, 13, 19, and 20) each contain one order. This is a tie, not an established peak period. Delivery duration is specifically pickup-to-delivery elapsed time, not time from order placement to arrival. The full query outputs are in [`docs/sql-query-demonstration.md`](docs/sql-query-demonstration.md).

## Order processing workflow

```mermaid
flowchart TD
    A[Choose customer, saved address, restaurant, items, quantities] --> B{Input and quantity rules valid?}
    B -- No --> X[Show validation error]
    B -- Yes --> C[Begin SQLAlchemy transaction]
    C --> D{Customer active and address belongs to customer?}
    D -- No --> R[Raise error and roll back]
    D -- Yes --> E{Restaurant/menu/items active and available?}
    E -- No --> R
    E -- Yes --> F[Read current item prices from database]
    F --> G[Calculate subtotal, configured fee, tax, and total]
    G --> H[Insert order and delivery-address snapshot]
    H --> I[Insert order-item name and price snapshots]
    I --> J[Insert awaiting-assignment delivery]
    J --> K{All writes succeed?}
    K -- No --> R
    K -- Yes --> L[Commit and return order ID]
```

Implementation details in `app/repository.py`:

1. Require at least one item, at most 30 distinct item IDs, and integer quantities from 1 to 99.
2. Check that the customer is active and that the selected address is associated with that customer.
3. Query current menu-item prices for the selected active restaurant/menu and verify all selected items remain available.
4. Calculate monetary values with `Decimal` and round to cents. Fee and tax use environment settings.
5. Within one `engine.begin()` block, insert the order and delivery-address snapshot, each item row with name/price snapshots, then a delivery row in `awaiting_assignment` state.
6. A successful transaction commits. A validation or SQL exception exits the context without commit, so partial order rows roll back.

The recorded smoke test created an order with two item lines and one delivery on an isolated in-memory seeded database. A forced item-insert integrity error rolled back both the order header and delivery row. The shared `food_delivery.db` was not changed by those write tests.

## Testing and validation

Results below are from [`docs/smoke-test-report.md`](docs/smoke-test-report.md), the final project report, and the executed query demonstration. These are recorded smoke/integration checks, not a persistent automated suite; `tests/` currently contains only `.gitkeep`.

| Check | Actual recorded result |
|---|---|
| SQLite initialization and rerun | Passed; initializer created the database and rerun retained expected seed counts |
| SQLite runtime | SQLite 3.50.4 through Python `sqlite3` and SQLAlchemy |
| Tables and seed data | All 11 tables present; counts: address 5, customer 4, customer_address 5, restaurant 3, menu 3, menu_item 7, orders 5, order_item 8, payment 5, delivery_partner 3, delivery 4 |
| Foreign keys | `PRAGMA foreign_keys` returned 1; `PRAGMA foreign_key_check` returned no violations; 12 FK references documented |
| Constraint checks | Reported rejection of an invalid FK, invalid order status, duplicate delivery/order, and a second default address for one customer |
| Repository operations | Dashboard, customer/address, restaurant/menu, history/tracking, restaurant analytics, and delivery analytics queries returned seeded data |
| SQLite analytics file | Final report records all 26 statements executed, including CTE and window-function queries |
| Query demonstration | All 29 documented SQLite queries were executed against `food_delivery.db`; Q17 returned no rows because each seeded customer has an order |
| Streamlit navigation | AppTest visited all seven views with zero uncaught exceptions; three dashboard metrics rendered |
| Transaction success | In-memory test created one order, two order-item rows, and one delivery: subtotal INR 680.00, fee INR 25.00, tax INR 34.00, total INR 739.00 |
| Transaction rollback | Forced line-insert integrity failure left neither the newly inserted order nor delivery row |
| MySQL runtime | **Not tested.** SQL files were inspected but not executed against a MySQL service |

During AppTest, Streamlit emitted a bare-mode context warning and a `use_container_width` deprecation warning; the report records no uncaught application exception from these warnings.

## Screenshots

No genuine Streamlit application screenshots are currently present in the project. The repository does contain the ER diagram image embedded above; it is a design diagram, not an application screenshot.

For a future README update, capture real images from the running app for:

- Dashboard with the database-backed metrics and chart.
- Customer and restaurant/menu browsing.
- Order placement form before submission.
- Order history/tracking with a seeded order.
- Restaurant and delivery performance analytics.

Use screenshots captured from the actual running application and add them under a documented relative path before embedding them here.

## Running and using the application

From the project root, initialize if needed and launch:

```powershell
python database/init_db.py
python -m streamlit run app/streamlit_app.py
```

Use the sidebar to open these implemented views:

1. **Dashboard** — review order count, completed INR revenue, active customers, and recent activity.
2. **Customers** — search customer contact details and inspect saved addresses.
3. **Restaurants & menus** — browse restaurant and available menu items.
4. **Place an order** — select a customer, saved address, restaurant, menu items, and quantities, then submit.
5. **Order history & tracking** — select a customer and inspect order and delivery details.
6. **Restaurant analytics** — compare order/revenue results and item sales.
7. **Delivery performance** — inspect partner delivery counts and duration metrics.

To verify the seed database from PowerShell without opening a database GUI:

```powershell
python -c "import sqlite3; c=sqlite3.connect('food_delivery.db'); print(c.execute('SELECT COUNT(*) FROM orders').fetchone()); c.close()"
```

## Troubleshooting

### `python` is not recognized

Check whether the Python launcher is available:

```powershell
py --version
```

If it is, replace `python` with `py` for environment creation, or run the virtual environment interpreter directly (`.\.venv\Scripts\python.exe`). If neither command exists, install Python 3.10+ and enable the installer option that adds Python to `PATH`, then open a new terminal.

### PowerShell blocks virtual environment activation

Use a process-scoped policy change for the current terminal, then activate:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
.\.venv\Scripts\Activate.ps1
```

Or skip activation and prefix Python commands with `.\.venv\Scripts\python.exe`.

### A Python dependency is missing

Confirm the environment is active, then run:

```powershell
python -m pip install -r requirements.txt
```

Using `python -m pip` ensures pip installs into the interpreter selected by `python`.

### `streamlit` command is not found

Run Streamlit as a Python module from the project root:

```powershell
python -m streamlit run app/streamlit_app.py
```

If that reports a missing module, install `requirements.txt` in the same environment.

### Database file or tables are missing

Initialize the local schema and sample data from the project root:

```powershell
python database/init_db.py
```

Check `SQLITE_DB_PATH` in `.env` if the application appears to open a different file. Relative SQLite paths resolve from the project root. Ensure that directory is writable.

### MySQL connection fails

The default local backend is SQLite. If MySQL was selected intentionally, verify that the MySQL service is running, the schema and seed scripts were applied, and `DB_BACKEND`, `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER`, and `DB_PASSWORD` are correct. MySQL runtime behavior has not been verified in this project, so connection setup may require deployment-specific validation.

## Project documentation

- [Final project report](docs/final-project-report.md)
- [ER diagram source and schema relationship validation](docs/er-diagram.md)
- [ER diagram image](docs/er-diagram.png)
- [3NF normalization analysis](docs/normalization-3nf.md)
- [Earlier normalization document](docs/normalization.md)
- [Executed SQL query demonstration and outputs](docs/sql-query-demonstration.md)
- [Project requirements audit](docs/project-requirements-audit.md)
- [SQLite/application smoke-test report](docs/smoke-test-report.md)
- [Relational schema notes](docs/relational-schema.md)
- [Business workflow](docs/workflow.md)
- [Database setup notes](docs/database-setup.md)
- [Application setup and behavior](docs/application-setup.md)
- [Project presentation](docs/project-presentation.md)
- [SQLite schema](database/sqlite/schema.sql), [SQLite seed data](database/sqlite/seed_data.sql), and [SQLite analytics](database/sqlite/analytics_queries.sql)
- [MySQL schema](database/schema/schema.sql), [MySQL seed data](database/seeds/seed_data.sql), and [MySQL analytics](sql/analytics_queries.sql)

## Limitations

- SQLite is the default local backend and the only backend with recorded runtime checks in this project.
- MySQL schema/query files and optional connection code exist, but a MySQL service-backed runtime test has not been performed.
- The seed contains only five orders. Ordering-hour results are tied and cannot support representative demand conclusions.
- There is no authentication, role-based access, customer registration, restaurant/menu editing, staff order-status management, live payment gateway, delivery assignment UI, or customer notification workflow.
- Delivery tracking shows records and timestamps from the database; real-time GPS tracking is not implemented.
- `tests/` has no persistent automated test suite. Recorded validation is documented smoke/integration evidence.
- Production concurrency, deployment, backups, monitoring, and operational security were not evaluated.

## Future enhancements

The following are proposals, not implemented features:

- Add authentication, roles, and customer profile management.
- Build restaurant-owner and administrator screens for menu and order-status updates.
- Integrate a payment provider with idempotency, settlements, and refunds.
- Add delivery partner assignment, availability management, GPS updates, and customer notifications.
- Add persisted automated tests and CI, including a MySQL service-backed compatibility test.
- Evaluate cloud/server database deployment, migrations, backups, monitoring, and production operations.
- Capture genuine application screenshots and review accessibility and usability.

## Learning outcomes

This project demonstrates relational modeling, entity and relationship identification, keys and constraints, normalization through 3NF, SQLite and MySQL dialect separation, SQL joins and aggregation, subqueries and CTEs, window functions, indexes, parameterized SQL, SQLAlchemy connections, transaction commit/rollback, and a database-backed Streamlit interface with Plotly charts. It also illustrates the importance of recording evidence and distinguishing tested behavior from unverified deployment paths.

## Conclusion

The project brings together a documented food-delivery data model, an 11-table SQLite implementation, sample records, analytical queries, and a Streamlit prototype for browsing, order placement, tracking, and analytics. The recorded SQLite checks support the schema-integrity and application behaviors described here. The sample data is intentionally limited, and MySQL runtime and production workflows remain unverified. The implementation is therefore best understood as an academic database project and local prototype.

## Author and project information

The repository identifies the GitHub project owner through its configured remote URL, but the checked-in project documents do not provide verified author display-name, institution, department, or course details. Add those manually if an academic submission requires them; none are inferred here.
