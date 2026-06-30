"""Database initialisation module."""

from __future__ import annotations

import logging
import sqlite3
from pathlib import Path

logger = logging.getLogger(__name__)

SCHEMA_PATH = Path(__file__).resolve().parent / "schema.sql"


def init_db(db_path: str) -> sqlite3.Connection:
    """Open or create the pipeline database, applying schema if needed.

    Args:
        db_path: Path to the SQLite database file.

    Returns:
        An open sqlite3 Connection with WAL mode enabled.
    """
    db = sqlite3.connect(db_path)
    db.execute("PRAGMA journal_mode=WAL")
    db.execute("PRAGMA foreign_keys=ON")

    # Ensure schema is applied
    schema = SCHEMA_PATH.read_text()
    db.executescript(schema)
    db.commit()

    logger.info("Database initialised: %s", db_path)
    return db