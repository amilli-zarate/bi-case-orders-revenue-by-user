-- Metric views that can be consumed directly by BI tools.

CREATE OR REPLACE VIEW semanas AS
SELECT generate_series(
    DATE '2025-05-05',
    DATE '2026-01-26',
    INTERVAL '1 week'
)::DATE AS inicio_semana;

CREATE OR REPLACE VIEW wau AS
SELECT
    semanas.inicio_semana,
    COUNT(*) FILTER (WHERE orders.num_de_pedidos > 0)::INTEGER AS wau
FROM semanas
CROSS JOIN LATERAL orders_over(
    semanas.inicio_semana,
    semanas.inicio_semana + 7
) AS orders
GROUP BY semanas.inicio_semana;

CREATE OR REPLACE VIEW num_de_primeros_pedidos AS
SELECT
    semanas.inicio_semana,
    COUNT(partners_pedidos.id_socio)::INTEGER AS num_de_primeros_pedidos
FROM semanas
LEFT JOIN partners.pedidos AS partners_pedidos
    ON partners_pedidos.fecha_primer_pedido >= semanas.inicio_semana
    AND partners_pedidos.fecha_primer_pedido < semanas.inicio_semana + 7
GROUP BY semanas.inicio_semana;

CREATE OR REPLACE VIEW revenue AS
SELECT
    semanas.inicio_semana,
    COALESCE(ROUND(SUM(orders.ticket_total), 2), 0::NUMERIC) AS revenue
FROM semanas
CROSS JOIN LATERAL orders_over(
    semanas.inicio_semana,
    semanas.inicio_semana + 7
) AS orders
GROUP BY semanas.inicio_semana;

CREATE OR REPLACE VIEW num_de_pedidos AS
SELECT
    semanas.inicio_semana,
    COALESCE(SUM(orders.num_de_pedidos), 0)::INTEGER AS num_de_pedidos
FROM semanas
CROSS JOIN LATERAL orders_over(
    semanas.inicio_semana,
    semanas.inicio_semana + 7
) AS orders
GROUP BY semanas.inicio_semana;

CREATE OR REPLACE VIEW ticket_promedio AS
SELECT
    rev.inicio_semana,
    CASE
        WHEN num.num_de_pedidos = 0 THEN 0::NUMERIC
        ELSE ROUND(rev.revenue / num.num_de_pedidos::NUMERIC, 2)
    END AS ticket_promedio
FROM revenue AS rev
LEFT JOIN num_de_pedidos AS num
    ON rev.inicio_semana = num.inicio_semana;
