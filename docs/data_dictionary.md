# Data Dictionary

## Source Workbook

File: `data/raw/case_bi_source.xlsx`

### Sheet: `registros_Unicos`

Partner registration table.

| Field | Meaning | Notes |
| --- | --- | --- |
| `Id_Socio` | Partner identifier | Cleaned to 7-character partner ID in PostgreSQL. |
| `origen` | Partner source city or municipality | Used for geographic segmentation. |
| `Estado` | Partner state | Used for regional context. |
| `Registro` | Registration date | Excel serial date in the source workbook. |

### Sheet: `pedidos_unicos`

Order transaction table.

| Field | Meaning | Notes |
| --- | --- | --- |
| `origen` | Order source city or municipality | Can be compared with partner origin. |
| `ID Pedido` | Order identifier | Used to count orders. |
| `Fecha Pedido` | Order date | Excel serial date in the source workbook. |
| `ID_SOCIO` | Partner identifier | Join key to registrations. |
| `Total $` | Order total | Used for revenue and average ticket. |

## PostgreSQL Objects

### `bi_case_raw.registros_unicos`

Raw registration table after import and cleanup.

### `bi_case_raw.pedidos_unicos`

Raw order table after import. Used as the transaction source for partner and weekly metrics.

### `partners.pedidos`

Partner-level analytical table.

| Field | Meaning |
| --- | --- |
| `id_socio` | Partner identifier. |
| `fecha_primer_pedido` | First observed order date. |
| `pedidos` | Array of order IDs for the partner. |
| `precios_pedidos` | Array of order totals. |
| `pedidos_totales` | Lifetime order count. |
| `factura_total` | Lifetime revenue from the partner. |

### `weeks.outcomes`

Weekly metric table.

| Field | Meaning |
| --- | --- |
| `inicio_semana` | Week start date. |
| `num_de_pedidos` | Orders in the week. |
| `revenue` | Revenue in the week. |
| `wau` | Partners with at least one order in the week. |
| `num_de_primeros_pedidos` | Partners whose first order happened in the week. |

## Metric Definitions

| Metric | Definition |
| --- | --- |
| Orders | Count of order IDs in the selected week. |
| Revenue | Sum of order totals in the selected week. |
| WAU | Count of distinct partners with one or more orders in the selected week. |
| First orders | Count of partners whose first order date falls inside the selected week. |
| Average ticket | Revenue divided by orders. |
