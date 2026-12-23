# Streamlit order tracking application

## Start locally

1. Install Python dependencies and create `.env` using the steps in the root README.
2. Start MySQL and execute `database/schema/schema.sql` and `database/seeds/seed_data.sql` as described in [database-setup.md](database-setup.md).
3. Set the optional pricing rules in `.env` if needed:

   ```dotenv
   DELIVERY_FEE=0.00
   TAX_RATE=0.00
   ```

   `TAX_RATE` is a fraction, so `0.05` means 5%. Defaults are zero; no tax or delivery-fee policy is assumed by the code.

4. Start the application from the project root:

   ```powershell
   streamlit run app/streamlit_app.py
   ```

## Features

- **Dashboard:** Database-backed order count, completed-order INR revenue, active customer count, and recent daily order chart.
- **Customers:** Search customer profiles and inspect their saved addresses.
- **Restaurants & menus:** Browse active restaurants and menu items available on active menus.
- **Place an order:** Select a customer, that customer's saved delivery address, one restaurant, menu items, and quantities. The repository verifies current availability and reads prices from MySQL. Order, line snapshots, address snapshot, and an awaiting-assignment delivery record are written in one InnoDB transaction.
- **Order history & tracking:** View a customer's orders, order status timestamps, delivery state, assigned delivery partner, and delivery timestamps.
- **Restaurant analytics:** Compare order counts and completed-order revenue; inspect popular item snapshots.
- **Delivery performance:** View partner profile, delivery counts, failures, and average pickup-to-delivery minutes.

All SQL goes through SQLAlchemy `text()` statements with bound values. Item ID placeholders for the selected item list are generated as named bind parameters; values themselves are still bound, not interpolated. User-provided prices are never accepted. Inputs have quantity, count, port, pricing, and association validation. Database credentials are read from `.env` and never displayed in the interface.

## Data and business rules

- Dashboard and restaurant revenue analytics sum `orders.total_amount` for completed INR orders. The application creates new orders in INR; keep analytics in one currency or add currency-specific grouping before inserting other currencies.
- Delivery duration is measured from `delivery.picked_up_at` to `delivery.delivered_at` for delivered records.
- Order placement requires an existing active restaurant, active menu, available item(s), customer, and saved customer address. The order is created with status `placed`; restaurant acceptance and delivery status changes currently come from database updates because no staff status-management workflow was requested.
- Delivery and tax calculations use local optional environment settings, defaulting to zero. Confirm local business rates before using the app for real transactions.

## Connection errors

The app checks the connection at startup. If settings are missing or MySQL cannot be reached, it displays the configuration/connection error and the schema/seed commands. Verify MySQL is running, the database named by `DB_NAME` exists, the user can read/write the required tables, and `.env` values match the local server.
