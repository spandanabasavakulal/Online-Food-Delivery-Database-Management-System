# Database connectivity and application smoke-test report

**Run date:** 2026-12-23  
**Project:** Online Food Delivery Database Management System  
**Target database:** `food_delivery_db`  
**Environment:** Windows project workspace, project virtual environment (`venv`)

## Summary

The application import path and its connection-error handling were exercised. A real database smoke test could not proceed because the project has no `.env` file, the required `DB_HOST`, `DB_NAME`, `DB_USER`, and `DB_PASSWORD` variables are not present in the process environment, and no MySQL/MariaDB client or service was detected. Therefore database existence, schema contents, seed availability, data-backed pages, and order creation remain **blocked/unverified**, not passed.

## Test cases and actual results

| ID | Test | Actual result | Notes |
|---|---|---|---|
| ST-01 | Load app modules (`app.db`, `app.repository`, `app.streamlit_app`) | **Passed** | `venv\Scripts\python.exe` imported the modules. The Streamlit test run also loaded the app without an uncaught app exception. |
| ST-02 | Load DB config from project `.env` | **Blocked** | `.env` is absent. `get_engine()` raised `DatabaseConfigurationError` listing `DB_HOST`, `DB_NAME`, `DB_USER`, and `DB_PASSWORD` as missing. No credential values were printed. |
| ST-03 | Connect to MySQL through SQLAlchemy | **Blocked** | Could not create an engine because required environment variables are missing. A database connection attempt was not made. |
| ST-04 | Confirm `food_delivery_db` exists | **Not run** | Requires a working MySQL connection. |
| ST-05 | Confirm all approved tables exist | **Not run** | Requires a working connection to `food_delivery_db`. |
| ST-06 | Confirm sample seed rows exist | **Not run** | Requires a working connection; no seed counts are claimed. |
| ST-07 | Load dashboard metrics and chart | **Blocked** | The app stopped at its connection guard before querying the dashboard. |
| ST-08 | Browse customers and saved addresses | **Blocked** | Requires database connection and records. |
| ST-09 | Browse active restaurants and menus | **Blocked** | Requires database connection and records. |
| ST-10 | Place an order | **Not attempted** | This is a write operation and was not attempted without a configured database. |
| ST-11 | Load order history and tracking | **Blocked** | Requires database connection and orders. |
| ST-12 | Run restaurant and delivery analytics | **Blocked** | Requires database connection; analytics SQL was not executed. |
| ST-13 | Verify UI connection failure handling | **Passed** | `streamlit.testing.v1.AppTest` showed “Could not connect to the configured MySQL database.” and had zero uncaught exceptions. The first run hit AppTest's default 3-second timeout; rerunning with a 10-second timeout completed. |
| ST-14 | Check local MySQL tooling/service availability | **Blocked** | `mysql`, `mysqlsh`, `mariadb`, Docker, and Podman were unavailable, and no MySQL/MariaDB Windows service was detected. |

## Failure and fix

The concrete failure is environment setup, not a confirmed schema or application query failure: no `.env` exists, so SQLAlchemy cannot construct the MySQL engine. There is no local MySQL client/server detected to verify server availability. No source code was changed during this smoke-test review because the application correctly reports the missing configuration and there is no database evidence to justify a code change.

## Exact setup steps to unblock testing

1. Install and start MySQL Server 8.0.16 or newer. The project schema uses enforced `CHECK` constraints. Ensure the server is listening on the host/port you will configure.
2. From the project root, create a private environment file:

   ```powershell
   Copy-Item .env.example .env
   ```

   Edit `.env` and set valid values for `DB_HOST`, `DB_PORT`, `DB_NAME=food_delivery_db`, `DB_USER`, and `DB_PASSWORD`. Keep `.env` private; `.gitignore` excludes it. Optional pricing settings can remain at zero for smoke testing.
3. Open the MySQL client with an account that has permission to create the database and tables, then execute both scripts. For example:

   ```text
   mysql -u your_mysql_user -p
   SOURCE C:/Users/HP/Desktop/Online Food Delivery Database Management System/database/schema/schema.sql;
   SOURCE C:/Users/HP/Desktop/Online Food Delivery Database Management System/database/seeds/seed_data.sql;
   ```

   If the space-containing path is rejected by the client, use the actual absolute path and quote it as supported by your MySQL client, or place the project under a path without spaces.
4. Check the database and table setup in the MySQL prompt:

   ```sql
   USE food_delivery_db;
   SHOW TABLES;
   SELECT 'customer' AS table_name, COUNT(*) AS row_count FROM customer
   UNION ALL SELECT 'restaurant', COUNT(*) FROM restaurant
   UNION ALL SELECT 'orders', COUNT(*) FROM orders
   UNION ALL SELECT 'order_item', COUNT(*) FROM order_item
   UNION ALL SELECT 'payment', COUNT(*) FROM payment
   UNION ALL SELECT 'delivery', COUNT(*) FROM delivery;
   ```

5. From the project root, activate the project environment and run the application:

   ```powershell
   .\venv\Scripts\Activate.ps1
   python -m streamlit run app/streamlit_app.py
   ```

6. Repeat ST-03 through ST-12. Verify dashboard values against SQL aggregates, browse a seeded customer and restaurant, place one test order, confirm the resulting rows in `orders`, `order_item`, and `delivery`, then open its history/tracking view. Confirm analytics pages return database-derived rows.

## Follow-up execution record

Once the setup above is complete, append the date, MySQL version, test results, and any fixes below. Do not mark a test passed until its query or UI action has actually run against the local database.

```text
Date:
MySQL version:
ST-03 connection:
ST-04 database:
ST-05 tables:
ST-06 seed rows:
ST-07 dashboard:
ST-08 customers:
ST-09 restaurant/menu:
ST-10 order placement:
ST-11 tracking:
ST-12 analytics:
Failures/fixes:
```
