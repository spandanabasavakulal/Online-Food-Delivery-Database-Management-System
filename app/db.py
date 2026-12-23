"""SQLAlchemy engine configuration for the Streamlit application."""

from __future__ import annotations

import os
from functools import lru_cache
from pathlib import Path

from dotenv import load_dotenv
from sqlalchemy import Engine, URL, create_engine, event


PROJECT_ROOT = Path(__file__).resolve().parents[1]
load_dotenv(PROJECT_ROOT / ".env")


class DatabaseConfigurationError(RuntimeError):
    """Raised when required local database settings are missing or invalid."""


@lru_cache(maxsize=1)
def get_engine() -> Engine:
    """Build a reusable SQLite (default) or MySQL engine from environment variables."""
    backend = os.getenv("DB_BACKEND", "sqlite").strip().lower()
    if backend == "sqlite":
        database_path = Path(os.getenv("SQLITE_DB_PATH", "food_delivery.db"))
        if not database_path.is_absolute() and str(database_path) != ":memory:":
            database_path = PROJECT_ROOT / database_path
        if str(database_path) != ":memory:":
            database_path.parent.mkdir(parents=True, exist_ok=True)
        engine = create_engine(
            f"sqlite:///{database_path.as_posix()}" if str(database_path) != ":memory:" else "sqlite://",
            connect_args={"check_same_thread": False},
            pool_pre_ping=True,
        )

        @event.listens_for(engine, "connect")
        def _enable_sqlite_foreign_keys(dbapi_connection, _connection_record) -> None:
            cursor = dbapi_connection.cursor()
            cursor.execute("PRAGMA foreign_keys = ON")
            cursor.close()

        return engine

    if backend != "mysql":
        raise DatabaseConfigurationError("DB_BACKEND must be either 'sqlite' or 'mysql'.")

    required = ("DB_HOST", "DB_NAME", "DB_USER", "DB_PASSWORD")
    missing = [key for key in required if not os.getenv(key)]
    if missing:
        raise DatabaseConfigurationError(
            "Missing database setting(s): " + ", ".join(missing) + ". Copy .env.example to .env and fill it in."
        )

    try:
        port = int(os.getenv("DB_PORT", "3306"))
    except ValueError as exc:
        raise DatabaseConfigurationError("DB_PORT must be a whole number.") from exc
    if not 1 <= port <= 65535:
        raise DatabaseConfigurationError("DB_PORT must be between 1 and 65535.")

    url = URL.create(
        drivername="mysql+pymysql",
        username=os.environ["DB_USER"],
        password=os.environ["DB_PASSWORD"],
        host=os.environ["DB_HOST"],
        port=port,
        database=os.environ["DB_NAME"],
        query={"charset": "utf8mb4"},
    )
    return create_engine(url, pool_pre_ping=True, pool_recycle=1800)


def get_app_pricing() -> tuple[float, float]:
    """Return delivery fee and tax rate configured in local environment."""
    try:
        delivery_fee = float(os.getenv("DELIVERY_FEE", "0"))
        tax_rate = float(os.getenv("TAX_RATE", "0"))
    except ValueError as exc:
        raise DatabaseConfigurationError("DELIVERY_FEE and TAX_RATE must be numeric.") from exc
    if delivery_fee < 0 or tax_rate < 0 or tax_rate > 1:
        raise DatabaseConfigurationError("DELIVERY_FEE must be nonnegative and TAX_RATE must be from 0 to 1.")
    return delivery_fee, tax_rate
