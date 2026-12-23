# Online Food Delivery Database Management System

A beginner-friendly project for exploring the workflow behind online food delivery, designing a normalized database, analyzing order data, and building a small order-tracking app with Streamlit.

> **Current status:** SQLite is the default local database. MySQL scripts are retained for future deployment.

## Project structure

```text
online-food-delivery-dbms/
├── app/
│   ├── pages/                 # Streamlit pages for tracking and analytics
│   └── streamlit_app.py       # Application entry point
├── data/
│   └── samples/               # Small, safe-to-share sample data files
├── database/
│   ├── sqlite/                 # Local schema, seed data, and analytics queries
│   ├── schema/                # MySQL schema and migration scripts
│   ├── seeds/                 # Sample-data SQL scripts
│   └── init_db.py             # Creates/seeds the local SQLite database
├── sql/
│   └── analytics_queries.sql  # MySQL analytics queries
├── docs/
│   ├── workflow.md            # Food delivery workflow notes
│   └── er-diagram/            # ER diagram source and exported diagram
├── src/
│   └── food_delivery/         # Reusable Python modules (database, services)
├── tests/                     # Automated tests
├── .env.example               # Example local database configuration
├── .gitignore                 # Excludes local secrets and generated files
├── README.md
└── requirements.txt           # Python dependencies
```

## Requirements

- Python 3.10 or newer (SQLite is included with Python)
- Git (optional, for version control)

Python packages are listed in `requirements.txt`:

- **Streamlit** — local web application interface
- **SQLAlchemy** — database access and connection management
- **PyMySQL** — optional driver for the retained MySQL deployment backend
- **python-dotenv** — reads local settings from `.env`
- **Plotly** — interactive charts
- **pandas** — dataframes for Streamlit tables and charts

## Environment setup

Run these commands from the project root. Use `py` instead of `python` on Windows if that is how Python is installed.

### 1. Create and activate a virtual environment

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
```

If PowerShell blocks activation, use the activation command for your shell or adjust the execution policy for your user according to your local setup.

### 2. Install dependencies

```powershell
python -m pip install --upgrade pip
pip install -r requirements.txt
```

### 3. Configure the local database

Copy `.env.example` to `.env`. SQLite is the default and stores data in `food_delivery.db` in the project root. No MySQL installation or credentials are required. Keep `.env` private; it is excluded by `.gitignore`.

```powershell
Copy-Item .env.example .env
```

Initialize the SQLite file, tables, and sample data with:

```powershell
python database/init_db.py
```

SQLite schema and analytics files are under `database/sqlite/`; the original MySQL deployment scripts remain under `database/schema/` and `database/seeds/`. See [database setup instructions](docs/database-setup.md).

### 4. Start the app

```powershell
python -m streamlit run app/streamlit_app.py
```

Open the local URL printed by Streamlit. The app provides a dashboard, customer and restaurant browsing, order placement, order history/tracking, and restaurant/delivery analytics. All displayed counts and charts are queried from SQLite; the app does not use hardcoded dashboard metrics.

Order delivery fee and tax are configured with optional `DELIVERY_FEE` and `TAX_RATE` values in `.env`. `TAX_RATE` is a fraction (`0.05` means five percent); both values default to zero so the app does not invent pricing policy.

The app uses `database/sqlite/schema.sql`; `database/init_db.py` creates and seeds the database before launch.

### App modules

- `app/db.py` — environment loading and SQLite-default SQLAlchemy engine setup (with optional MySQL backend).
- `app/repository.py` — parameterized database reads and transactional order creation for SQLite/MySQL.
- `app/streamlit_app.py` — Streamlit views and charts.

## Development plan

1. Workflow, ER diagram, and 3NF normalization are documented in `docs/`.
2. The SQLite schema and sample records are in `database/sqlite/`; MySQL deployment files remain in `database/` and `sql/`.
3. MySQL and SQLite analytics query sets cover joins, subqueries, aggregation, CTEs, and window functions.
4. The Streamlit order-tracking app and database-backed analytics are available in `app/`.
