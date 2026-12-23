"""Initialize the local SQLite database and load the project's sample records."""

from __future__ import annotations

import argparse
import sqlite3
from pathlib import Path

from dotenv import load_dotenv


PROJECT_ROOT = Path(__file__).resolve().parents[1]
load_dotenv(PROJECT_ROOT / ".env")


def resolve_database_path(value: str | None) -> Path:
    configured = value or "food_delivery.db"
    path = Path(configured)
    if not path.is_absolute():
        path = PROJECT_ROOT / path
    return path.resolve()


def initialize_database(database_path: Path, *, seed: bool = True) -> None:
    database_path.parent.mkdir(parents=True, exist_ok=True)
    schema_path = PROJECT_ROOT / "database" / "sqlite" / "schema.sql"
    seed_path = PROJECT_ROOT / "database" / "sqlite" / "seed_data.sql"
    if sqlite3.sqlite_version_info < (3, 25, 0):
        raise RuntimeError("SQLite 3.25 or newer is required for the application's window-function analytics.")

    with sqlite3.connect(database_path) as connection:
        connection.execute("PRAGMA foreign_keys = ON")
        connection.executescript(schema_path.read_text(encoding="utf-8"))
        if seed:
            connection.executescript(seed_path.read_text(encoding="utf-8"))
        violations = connection.execute("PRAGMA foreign_key_check").fetchall()
        if violations:
            raise RuntimeError(f"Foreign-key violations found after initialization: {violations}")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--db-path", help="Override SQLITE_DB_PATH for this initialization run.")
    parser.add_argument("--no-seed", action="store_true", help="Create tables without inserting sample data.")
    args = parser.parse_args()
    import os

    db_path = resolve_database_path(args.db_path or os.getenv("SQLITE_DB_PATH", "food_delivery.db"))
    initialize_database(db_path, seed=not args.no_seed)
    print(f"SQLite database ready: {db_path}")
    print(f"SQLite version: {sqlite3.sqlite_version}")


if __name__ == "__main__":
    main()
