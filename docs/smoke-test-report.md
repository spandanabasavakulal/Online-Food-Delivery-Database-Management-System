# SQLite and application smoke-test report

**Run date:** 2026-12-23  
**Backend:** SQLite 3.50.4 using Python's built-in `sqlite3` through SQLAlchemy  
**Database file:** `food_delivery.db` in the project root

## Results

| Test | Result | Actual observation |
|---|---|---|
| Python app imports | **Passed** | `app.db`, `app.repository`, and `app.streamlit_app` imported through the Streamlit test runner. |
| Default database backend | **Passed** | `get_engine()` selected SQLite with no `.env` or MySQL service configured. |
| Database file and initialization | **Passed** | `database/init_db.py` created `food_delivery.db`; SQLite version reported as 3.50.4. Re-running initialization retained the expected counts. |
| Schema and foreign keys | **Passed** | All 11 approved tables were present. `PRAGMA foreign_keys` returned 1 and `PRAGMA foreign_key_check` returned no violations. |
| Seed records | **Passed** | address 5, customer 4, customer_address 5, restaurant 3, menu 3, menu_item 7, orders 5, order_item 8, payment 5, delivery_partner 3, delivery 4. |
| Dashboard repository data | **Passed** | Dashboard metrics and recent daily order query executed against the seeded database. |
| Customer/address browsing | **Passed** | Customer search and saved-address repository queries returned seeded rows. |
| Restaurant/menu browsing | **Passed** | Active restaurant and menu item queries returned seeded rows. |
| Order history/tracking | **Passed** | Customer order history and order 1001 tracking returned joined delivery/restaurant/customer details. |
| Restaurant and delivery analytics | **Passed** | Both repository analytics queries executed and returned rows. |
| SQLite analytics SQL | **Passed** | All 25 statements in `database/sqlite/analytics_queries.sql` executed, including CTE, `ROW_NUMBER`, `RANK`, `DENSE_RANK`, and `AVG() OVER` queries. |
| Streamlit navigation | **Passed** | AppTest visited Dashboard, Customers, Restaurants & menus, Place an order, Order history & tracking, Restaurant analytics, and Delivery performance with zero uncaught exceptions. Three dashboard metrics rendered. |
| Order placement transaction | **Passed** | On an isolated in-memory seeded database, created an order with two order-item rows and one awaiting-assignment delivery. Subtotal, delivery fee, tax, and total were 680.00, 25.00, 34.00, and 739.00 INR. |
| Order transaction rollback | **Passed** | A forced error during order-item insertion raised an integrity error; the order header and delivery row were rolled back and counts remained unchanged. |
| Main seed DB mutation during order test | **None** | The order-placement write test ran in an isolated in-memory database. The project `food_delivery.db` retains only its seeded sample rows. |

The Streamlit test runner emitted its standard bare-mode context warning and a deprecation warning for `use_container_width`; neither caused an app exception or failed a check.

## Fixes made for SQLite compatibility

- Made SQLite the default SQLAlchemy backend, enabled SQLite foreign keys for every pooled connection, and retained optional MySQL backend support.
- Added SQLite schema/seed/analytics scripts and an idempotent database initializer.
- Adapted the dashboard date cutoff and delivery-duration calculation for SQLite functions while preserving MySQL alternatives.
- Stored Decimal order values as decimal strings at the SQLAlchemy text boundary, which SQLite accepts and converts to NUMERIC values.
- Kept the MySQL schema, MySQL seed script, and MySQL analytics file in place.

## Run commands

```powershell
Copy-Item .env.example .env
.\venv\Scripts\python.exe database/init_db.py
.\venv\Scripts\python.exe -m streamlit run app/streamlit_app.py
```

No MySQL Server or MySQL Workbench installation is needed for local development.
