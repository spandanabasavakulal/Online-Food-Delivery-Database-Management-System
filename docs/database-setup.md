# Local database setup

## Default: SQLite

SQLite is included with Python. The app uses SQLAlchemy's SQLite support and creates `food_delivery.db` in the project root by default. No database server, Workbench, username, or password is needed.

From the project root:

```powershell
Copy-Item .env.example .env
python database/init_db.py
```

`database/init_db.py` creates the schema and inserts/upserts the sample data. Running it again is safe. To create an empty database without sample rows, run `python database/init_db.py --no-seed`. Set `SQLITE_DB_PATH` in `.env` to change the database file; relative paths resolve from the project root.

Inspect the local database with Python's built-in sqlite3 module:

```powershell
python -c "import sqlite3; c=sqlite3.connect('food_delivery.db'); print(c.execute('SELECT COUNT(*) FROM orders').fetchone()); c.close()"
```

The initializer verifies SQLite 3.25+ for window-function support and checks foreign-key integrity. The schema enables foreign keys in SQLAlchemy connections and uses SQLite `INTEGER PRIMARY KEY`, `CHECK`, `UNIQUE`, foreign keys, and a partial unique index to preserve the approved relationships and constraints.

## Optional MySQL deployment backend

The MySQL scripts remain unchanged for future deployment:

- Schema: `database/schema/schema.sql`
- Seed data: `database/seeds/seed_data.sql`
- MySQL analytics: `sql/analytics_queries.sql`

To use the app's optional MySQL engine, install/start MySQL 8.0.16+, set `DB_BACKEND=mysql`, and fill in `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER`, and `DB_PASSWORD` in `.env`. Run the MySQL scripts as described by your MySQL client. This setup is not required for local SQLite use.

## Files

- `database/sqlite/schema.sql` — SQLite DDL for all approved tables and constraints.
- `database/sqlite/seed_data.sql` — sample records corresponding to the retained MySQL seed data.
- `database/sqlite/analytics_queries.sql` — SQLite analytics including CTEs and window functions.
- `database/init_db.py` — initializes/updates the configured SQLite database and checks FK integrity.
