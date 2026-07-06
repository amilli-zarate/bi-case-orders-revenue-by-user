# BI Case Study: Orders, Revenue, and Active Users by Partner

End-to-end business intelligence case study built from an Excel source file into a PostgreSQL analytical layer and Power BI dashboard. The project shows the full workflow: ingestion, cleaning, modeling, weekly metric design, dashboard delivery, and executive storytelling.

## Business Question

How are partner orders, revenue, weekly active users, and first orders evolving over time?

The analysis focuses on operational growth signals:

- Weekly order volume
- Weekly revenue
- Weekly active users (WAU)
- First orders by week
- Average ticket
- Partner-level order history

## Portfolio Highlights

- Loaded a multi-sheet Excel workbook into PostgreSQL with a reusable Python script.
- Standardized messy raw fields into SQL-ready identifiers and clean partner IDs.
- Built partner-level and weekly analytical tables using PostgreSQL CTEs, arrays, lateral joins, and views.
- Delivered a Power BI report and presentation-ready solution deck.
- Documented assumptions, data model, and reproduction steps for reviewer-friendly handoff.

## Dataset Snapshot

From `data/raw/case_bi_source.xlsx`:

| Area | Value |
| --- | ---: |
| Registered partners | 5,209 |
| Imported order rows | 4,845 |
| Modeled weekly orders | 4,814 |
| Unique ordering partners | 1,341 |
| Partners with no orders | 3,868 |
| Modeled weekly revenue | $3,661,968.19 |
| Modeled average ticket | $760.69 |
| Order date range | 2025-05-07 to 2026-02-02 |

Note: The SQL pipeline keeps the source workbook available as the system of record and performs final typing/cleaning inside PostgreSQL. The weekly model uses Monday-start intervals from `2025-05-05` through `[2026-01-26, 2026-02-02)`, so orders on `2026-02-02` are outside the modeled reporting window.

## Repository Structure

```text
.
|-- data/
|   `-- raw/
|       `-- case_bi_source.xlsx
|-- docs/
|   |-- case_prompt.pdf
|   |-- data_dictionary.md
|   |-- methodology.md
|   `-- portfolio_summary.md
|-- reports/
|   |-- powerbi_report_AmilliZarate.pbix
|   `-- report_presentation_AmilliZarate.pptx
|-- sql/
|   |-- 00_clean_raw_tables.sql
|   |-- 01_partner_order_rollup.sql
|   |-- 02_weekly_metrics_table.sql
|   `-- 03_dashboard_views.sql
|-- src/
|   `-- excel_to_postgres.py
|-- tests/
|   `-- test_smoke.py
|-- .env.example
|-- requirements.txt
`-- README.md
```

## How To Reproduce

1. Create and activate a Python environment.

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
```

2. Create a local PostgreSQL database.

```powershell
createdb bi_case
```

3. Configure the database URL.

```powershell
Copy-Item .env.example .env
$env:DATABASE_URL="postgresql+psycopg2://postgres:postgres@localhost:5432/bi_case"
```

4. Load the workbook.

```powershell
python src/excel_to_postgres.py data/raw/case_bi_source.xlsx bi_case_raw
```

5. Run the SQL pipeline in order.

```powershell
psql -d bi_case -f sql/00_clean_raw_tables.sql
psql -d bi_case -f sql/01_partner_order_rollup.sql
psql -d bi_case -f sql/02_weekly_metrics_table.sql
psql -d bi_case -f sql/03_dashboard_views.sql
```

6. Open `reports/powerbi_report_AmilliZarate.pbix` in Power BI Desktop and refresh the data connection if needed.

## Tests

Run the smoke test suite from the repository root:

```powershell
.\.venv\Scripts\python.exe -m unittest discover -s tests
```

The tests verify the expected project files, workbook sheets, ETL helper behavior, documentation paths, and key SQL objects. A full database execution test requires PostgreSQL and `psql` to be available locally.

## Analytical Layer

The SQL model creates:

- `partners.pedidos`: one row per partner with first order date, order IDs, order totals, total order count, and lifetime invoice total.
- `weeks.outcomes`: one row per week with orders, revenue, WAU, and first orders.
- Dashboard views: `wau`, `revenue`, `num_de_pedidos`, `num_de_primeros_pedidos`, and `ticket_promedio`.

## Deliverables

- Power BI dashboard: `reports/powerbi_report_AmilliZarate.pbix`
- Case solution deck: `reports/report_presentation_AmilliZarate.pptx`
- Original prompt: `docs/case_prompt.pdf`
- Reproducible ETL and SQL: `src/` and `sql/`