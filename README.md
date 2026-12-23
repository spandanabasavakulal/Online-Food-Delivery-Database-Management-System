# Online Food Delivery Database Management System

A beginner-friendly project for exploring the workflow behind online food delivery, designing a normalized MySQL database, analyzing order data, and building a small order-tracking app with Streamlit.

> **Current status:** MySQL schema and sample data scripts are available. Application features have not been implemented yet.

## Planned project structure

```text
online-food-delivery-dbms/
├── app/
│   ├── pages/                 # Streamlit pages for tracking and analytics
│   └── streamlit_app.py       # Application entry point
├── data/
│   └── samples/               # Small, safe-to-share sample data files
├── database/
│   ├── schema/                # MySQL schema and migration scripts
│   ├── seeds/                 # Sample-data SQL scripts
│   └── queries/               # Reusable SQL analysis queries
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

- Python 3.10 or newer
- MySQL Server 8.0 or newer
- Git (optional, for version control)

Python packages are listed in `requirements.txt`:

- **Streamlit** — local web application interface
- **SQLAlchemy** — database access and connection management
- **PyMySQL** — MySQL driver for Python
- **python-dotenv** — reads local settings from `.env`
- **Plotly** — interactive charts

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

### 3. Configure MySQL settings

Copy `.env.example` to `.env` and update the values to match a local MySQL account and database. Keep `.env` private; it is excluded by `.gitignore`.

```powershell
Copy-Item .env.example .env
```

The example connection settings use the `mysql+pymysql` SQLAlchemy dialect. Create the database and tables with `database/schema/schema.sql`, then load sample rows with `database/seeds/seed_data.sql`. See [database execution instructions](docs/database-setup.md).

### 4. Start the app (once implemented)

```powershell
streamlit run app/streamlit_app.py
```

Open the local URL printed by Streamlit. The app provides a dashboard, customer and restaurant browsing, order placement, order history/tracking, and restaurant/delivery analytics. All displayed counts and charts are queried from MySQL; the app does not use hardcoded dashboard metrics.

Order delivery fee and tax are configured with optional `DELIVERY_FEE` and `TAX_RATE` values in `.env`. `TAX_RATE` is a fraction (`0.05` means five percent); both values default to zero so the app does not invent pricing policy.

The app uses the tables from `database/schema/schema.sql`. Run the schema and seed instructions in [docs/database-setup.md](docs/database-setup.md) before launching it.

### App modules

- `app/db.py` — environment loading and SQLAlchemy engine setup.
- `app/repository.py` — parameterized database reads and transactional order creation.
- `app/streamlit_app.py` — Streamlit views and charts.

## Development plan

1. Workflow, ER diagram, and 3NF normalization are documented in `docs/`.
2. MySQL schema and realistic sample records are in `database/`.
3. Add SQL examples covering joins, subqueries, aggregation, and window functions.
4. Analyze peak ordering hours, leading restaurants, and average delivery time.
5. Build the Streamlit order-tracking application.
