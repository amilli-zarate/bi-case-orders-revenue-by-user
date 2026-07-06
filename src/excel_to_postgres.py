#!/usr/bin/env python3
"""
Load every sheet from the Excel case file into PostgreSQL.

Example:
    python src/excel_to_postgres.py data/raw/case_bi_source.xlsx bi_case_raw

Set DATABASE_URL in the environment to override the default local connection.
"""

from __future__ import annotations

import os
import re
import sys
import unicodedata
from pathlib import Path

import pandas as pd
from sqlalchemy import create_engine, text


DEFAULT_DATABASE_URL = "postgresql+psycopg2://postgres:postgres@localhost:5432/bi_case"


def normalize_name(name: object) -> str:
    """Convert sheet and column names into stable SQL identifiers."""
    text_value = str(name).strip().lower()
    text_value = unicodedata.normalize("NFKD", text_value)
    text_value = "".join(ch for ch in text_value if not unicodedata.combining(ch))
    text_value = re.sub(r"[^a-z0-9]+", "_", text_value)
    text_value = re.sub(r"_+", "_", text_value).strip("_")
    return text_value or "column"


def validate_schema_name(schema_name: str) -> str:
    if not re.fullmatch(r"[a-zA-Z_][a-zA-Z0-9_]*", schema_name):
        raise ValueError("Schema name must be a valid SQL identifier.")
    return schema_name


def deduplicate_columns(columns: list[str]) -> list[str]:
    seen: dict[str, int] = {}
    result: list[str] = []

    for column in columns:
        if column not in seen:
            seen[column] = 0
            result.append(column)
            continue

        seen[column] += 1
        result.append(f"{column}_{seen[column]}")

    return result


def clean_dataframe(df: pd.DataFrame) -> pd.DataFrame:
    df = df.copy()
    df.columns = deduplicate_columns([normalize_name(col) for col in df.columns])
    df["loaded_at"] = pd.Timestamp.now("UTC")
    return df


def main() -> None:
    if len(sys.argv) != 3:
        raise SystemExit("Usage: python src/excel_to_postgres.py <excel_file> <schema_name>")

    excel_path = Path(sys.argv[1])
    schema_name = validate_schema_name(sys.argv[2])
    database_url = os.getenv("DATABASE_URL", DEFAULT_DATABASE_URL)

    if not excel_path.exists():
        raise FileNotFoundError(f"Excel file not found: {excel_path.resolve()}")

    print(f"Reading workbook: {excel_path.resolve()}")
    sheets = pd.read_excel(excel_path, sheet_name=None)
    engine = create_engine(database_url)

    with engine.begin() as connection:
        connection.execute(text(f"CREATE SCHEMA IF NOT EXISTS {schema_name}"))

    for sheet_name, df in sheets.items():
        table_name = normalize_name(sheet_name)
        df_clean = clean_dataframe(df)
        df_clean.to_sql(
            name=table_name,
            con=engine,
            schema=schema_name,
            if_exists="replace",
            index=False,
            method="multi",
            chunksize=1_000,
        )
        print(
            f"Created {schema_name}.{table_name}: "
            f"{len(df_clean):,} rows, {len(df_clean.columns):,} columns"
        )

    print("Load completed successfully.")


if __name__ == "__main__":
    main()
