# MySQL schema execution

## Requirements

- MySQL Server 8.0.16 or newer. MySQL began enforcing `CHECK` constraints in 8.0.16.
- A MySQL account allowed to create the `food_delivery_db` database and tables.
- MySQL command-line client (`mysql`) on `PATH`.

The schema uses InnoDB for transaction-safe tables and utf8mb4 for text. The scripts are designed for MySQL 8.0, not MariaDB compatibility testing.

## Run the scripts

From the project root in PowerShell, replace `your_mysql_user` with your MySQL username. The password prompt avoids putting the password in command history:

```powershell
mysql -u your_mysql_user -p < database/schema/schema.sql
mysql -u your_mysql_user -p < database/seeds/seed_data.sql
```

If the input redirection syntax is not accepted in your shell, start the MySQL client and run `SOURCE` with an absolute path:

```text
SOURCE C:/path/to/project/database/schema/schema.sql;
SOURCE C:/path/to/project/database/seeds/seed_data.sql;
```

The schema creates the database if needed and uses `CREATE TABLE IF NOT EXISTS`; it does not drop or replace existing tables. The seed script runs its inserts inside a transaction and uses explicit sample identifiers plus upserts, so it can be run again to restore the sample records. Keep a backup before running seeds against a database where those IDs already represent your own data, because matching rows are updated.

## Verify the result

Connect to MySQL, then run:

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

To inspect declared foreign keys and indexes, use `SHOW CREATE TABLE orders;` or query `information_schema.KEY_COLUMN_USAGE` and `information_schema.STATISTICS` for `food_delivery_db`.

## Integrity and transaction notes

- Every table uses InnoDB. Foreign keys use `RESTRICT` on delete/update so referenced history cannot be removed accidentally.
- The seed transaction is atomic for its DML statements. MySQL DDL commits implicitly, so schema creation itself is not an all-or-nothing transaction.
- Check constraints validate nonnegative monetary values, order/payment/delivery statuses, country/currency casing, coordinates, date ranges, and line arithmetic.
- `customer_address` has a generated key and unique constraint enforcing at most one default address per customer.
- `delivery.order_id` is unique, enforcing no more than one delivery record per order. Partner assignment is nullable while the delivery awaits assignment.
- A submitted order's requirement to contain at least one item and the equality of `orders.subtotal` to the sum of its order items span multiple rows; those rules must be enforced in the order-placement transaction/application logic.

## Validation status

The SQL files were reviewed for table dependency order, matching parent/child FK types, unique keys, and seed references. They could not be executed in the current development environment because no MySQL/MariaDB client or server, Docker, or Podman executable/service is available. Run the verification queries above after executing both files on MySQL 8.0.16+; treat that as the runtime validation step before relying on the schema.

## Design implementation notes

The approved ER design is preserved. Implementation details added to support integrity are named status and numeric checks, supporting indexes, `ON DELETE/UPDATE RESTRICT`, and a generated `default_customer_id` column with a unique key to enforce the documented “at most one default saved address per customer” rule in MySQL. This generated column is internal to the association table and does not change its entities or relationships. No table or relationship has been added or removed.
