# Methodology

## 1. Ingestion

The workbook is loaded with `src/excel_to_postgres.py`. The script reads every sheet, normalizes sheet and column names, adds a `loaded_at` timestamp, and writes the result into PostgreSQL.

Target raw schema:

```text
bi_case_raw
```

## 2. Raw Cleanup

`sql/00_clean_raw_tables.sql` standardizes the registration table:

- Renames imported placeholder columns.
- Cleans partner IDs to a 7-character format.
- Removes invalid registration records.
- Adds a primary key on `id_socio`.
- Aligns order partner IDs to the same type.

## 3. Partner Rollup

`sql/01_partner_order_rollup.sql` creates `partners.pedidos`, a partner-level table containing first order date, order IDs, order prices, lifetime order count, and lifetime revenue.

This table supports user-level analysis and simplifies first-order cohort logic.

## 4. Weekly Metrics

`sql/02_weekly_metrics_table.sql` creates:

- `orders_over(date1, date2)`: reusable order-window function.
- `weeks.outcomes`: weekly table for dashboarding.

Weekly periods start on Monday and cover the range from `2025-05-05` to `2026-01-26`, matching the analytical window used in the original case solution.

## 5. Dashboard Views

`sql/03_dashboard_views.sql` exposes metric-specific views for Power BI:

- `wau`
- `revenue`
- `num_de_pedidos`
- `num_de_primeros_pedidos`
- `ticket_promedio`

## Assumptions

- Partner ID is the primary join key between registrations and orders.
- Weekly intervals are inclusive at the start and exclusive at the end.
- Revenue is based on the order total field in the source workbook.
- Partners with zero orders are retained in the partner population for WAU and conversion context.
- Average ticket returns zero for weeks with zero orders.

## Quality Checks

Suggested checks before publishing dashboard numbers:

```sql
SELECT COUNT(*) FROM bi_case_raw.registros_unicos;
SELECT COUNT(*) FROM bi_case_raw.pedidos_unicos;
SELECT COUNT(*) FROM partners.pedidos;
SELECT MIN(inicio_semana), MAX(inicio_semana), COUNT(*) FROM weeks.outcomes;
SELECT SUM(num_de_pedidos), SUM(revenue) FROM weeks.outcomes;
```
