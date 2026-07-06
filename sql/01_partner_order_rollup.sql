-- Partner-level order history used by downstream weekly metrics.

DROP SCHEMA IF EXISTS partners CASCADE;
CREATE SCHEMA partners;

CREATE TABLE partners.pedidos (
    id_socio CHAR(7) PRIMARY KEY,
    fecha_primer_pedido DATE,
    pedidos TEXT[],
    precios_pedidos NUMERIC[],
    pedidos_totales INTEGER,
    factura_total NUMERIC
);

WITH pedidos_agrupados AS (
    SELECT
        registros.id_socio,
        MIN(pedidos.fecha_pedido)::DATE AS fecha_primer_pedido,
        COALESCE(
            ARRAY_AGG(pedidos.id_pedido ORDER BY pedidos.fecha_pedido ASC)
                FILTER (WHERE pedidos.id_pedido IS NOT NULL),
            ARRAY[]::TEXT[]
        ) AS pedidos,
        COALESCE(
            ARRAY_AGG(
                ROUND(pedidos.total::NUMERIC, 2)
                ORDER BY pedidos.fecha_pedido ASC, pedidos.id_pedido ASC
            ) FILTER (WHERE pedidos.id_pedido IS NOT NULL),
            ARRAY[]::NUMERIC[]
        ) AS precios_pedidos
    FROM bi_case_raw.registros_unicos AS registros
    LEFT JOIN bi_case_raw.pedidos_unicos AS pedidos
        ON registros.id_socio = pedidos.id_socio
    GROUP BY registros.id_socio
)
INSERT INTO partners.pedidos (
    id_socio,
    fecha_primer_pedido,
    pedidos,
    precios_pedidos,
    pedidos_totales,
    factura_total
)
SELECT
    id_socio,
    fecha_primer_pedido,
    pedidos,
    precios_pedidos,
    CARDINALITY(pedidos),
    COALESCE((
        SELECT SUM(precio)
        FROM unnest(precios_pedidos) AS p(precio)
    ), 0)
FROM pedidos_agrupados;
