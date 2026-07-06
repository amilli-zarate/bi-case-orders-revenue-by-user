-- Weekly outcomes table for dashboarding.

CREATE OR REPLACE FUNCTION orders_over(date1 DATE, date2 DATE)
RETURNS TABLE (
    id_socio CHAR(7),
    num_de_pedidos INTEGER,
    ticket_total NUMERIC
)
LANGUAGE sql
AS $$
    SELECT
        registros.id_socio,
        COUNT(pedidos.id_pedido)::INTEGER AS num_de_pedidos,
        CASE
            WHEN COUNT(pedidos.id_pedido) = 0 THEN ROUND(0::NUMERIC, 2)
            ELSE ROUND(SUM(pedidos.total::NUMERIC), 2)
        END AS ticket_total
    FROM bi_case_raw.registros_unicos AS registros
    LEFT JOIN bi_case_raw.pedidos_unicos AS pedidos
        ON registros.id_socio = pedidos.id_socio
        AND pedidos.fecha_pedido >= date1
        AND pedidos.fecha_pedido < date2
    GROUP BY registros.id_socio;
$$;

DROP SCHEMA IF EXISTS weeks CASCADE;
CREATE SCHEMA weeks;

CREATE TABLE weeks.outcomes (
    inicio_semana DATE PRIMARY KEY,
    num_de_pedidos INTEGER,
    revenue NUMERIC,
    wau INTEGER,
    num_de_primeros_pedidos INTEGER
);

WITH semanas AS (
    SELECT generate_series(
        DATE '2025-05-05',
        DATE '2026-01-26',
        INTERVAL '1 week'
    )::DATE AS inicio_semana
),
metricas_pedidos AS (
    SELECT
        semanas.inicio_semana,
        COALESCE(SUM(orders.num_de_pedidos), 0)::INTEGER AS num_de_pedidos,
        COALESCE(ROUND(SUM(orders.ticket_total), 2), 0::NUMERIC) AS revenue,
        COUNT(*) FILTER (WHERE orders.num_de_pedidos > 0)::INTEGER AS wau
    FROM semanas
    CROSS JOIN LATERAL orders_over(
        semanas.inicio_semana,
        semanas.inicio_semana + 7
    ) AS orders
    GROUP BY semanas.inicio_semana
),
primeros_pedidos_por_semana AS (
    SELECT
        semanas.inicio_semana,
        COUNT(partners_pedidos.id_socio)::INTEGER AS num_de_primeros_pedidos
    FROM semanas
    LEFT JOIN partners.pedidos AS partners_pedidos
        ON partners_pedidos.fecha_primer_pedido >= semanas.inicio_semana
        AND partners_pedidos.fecha_primer_pedido < semanas.inicio_semana + 7
    GROUP BY semanas.inicio_semana
)
INSERT INTO weeks.outcomes (
    inicio_semana,
    num_de_pedidos,
    revenue,
    wau,
    num_de_primeros_pedidos
)
SELECT
    metricas_pedidos.inicio_semana,
    metricas_pedidos.num_de_pedidos,
    metricas_pedidos.revenue,
    metricas_pedidos.wau,
    primeros_pedidos_por_semana.num_de_primeros_pedidos
FROM metricas_pedidos
LEFT JOIN primeros_pedidos_por_semana
    ON metricas_pedidos.inicio_semana = primeros_pedidos_por_semana.inicio_semana;
