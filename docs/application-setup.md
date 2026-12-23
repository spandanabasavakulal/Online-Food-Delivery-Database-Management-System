# Streamlit order tracking application

## Start locally

1. Install Python dependencies and copy `.env.example` to `.env` as described in the root README.
2. Initialize the SQLite database and load the sample data:

   ```powershell
   python database/init_db.py
   ```

3. Set optional pricing rules in `.env` if needed. `TAX_RATE` is a fraction (`0.05` means 5%); both values default to zero.
4. Start the app from the project root:

   ```powershell
   python -m streamlit run app/streamlit_app.py
   ```

## Features

- **Dashboard:** Database-backed order count, completed-order INR revenue, active customer count, and recent daily order chart.
- **Customers:** Search customer profiles and inspect saved addresses.
- **Restaurants & menus:** Browse active restaurants and menu items available on active menus.
- **Place an order:** Select a customer, saved address, restaurant, menu items, and quantities. Prices are read from SQLite. The order, item snapshots, address snapshot, and awaiting-assignment delivery row are written in one SQLAlchemy transaction.
- **Order history & tracking:** View a customer's orders, lifecycle timestamps, delivery state, and assigned partner details.
- **Restaurant analytics:** Compare order counts and completed-order revenue; inspect popular item snapshots.
- **Delivery performance:** View partner profiles, delivery counts, failures, and average pickup-to-delivery time.

All SQL goes through SQLAlchemy `text()` statements with bound values. The dynamic item list uses generated bind-parameter names; submitted values remain bound. Prices are never accepted from the browser. SQLite foreign keys are enabled on every SQLAlchemy connection.

## Database and business rules

- `DB_BACKEND` defaults to `sqlite`; `SQLITE_DB_PATH` defaults to project-root `food_delivery.db`.
- Dashboard/restaurant revenue covers completed INR orders. New orders use INR.
- Delivery duration is measured from `picked_up_at` to `delivered_at`.
- Order placement requires an active customer/restaurant, a saved customer address, and currently available items on an active menu. Restaurant acceptance and subsequent order/delivery status transitions are updated in the database; no staff status-management interface is included.
- `DELIVERY_FEE` and `TAX_RATE` default to zero and are read from `.env`.
- SQLite 3.25+ is required for analytics window functions. Python includes SQLite, so no separate installation is needed.

## Connection and setup errors

If the database file or tables are missing, run `python database/init_db.py`. If the app points at a different file, check `SQLITE_DB_PATH` in `.env`. MySQL is an optional backend selected with `DB_BACKEND=mysql`; use the retained MySQL schema and seed scripts for that backend.
