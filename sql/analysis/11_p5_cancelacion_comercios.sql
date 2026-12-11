-- P5 · Tasa de cancelación por comercio frente a la tasa base de todos los comercios.
-- Fallo = pedido canceled o unavailable (proxy de rechazo). Los pedidos sin ítems no tienen comercio
-- y quedan fuera. Alerta: al menos 20 pedidos, al menos 3 fallidos y puntaje z > 3 (la tasa está a más
-- de 3 desviaciones estándar de la base, según el número de pedidos del comercio). El mínimo de 3 fallidos
-- evita alertas por 1 o 2 cancelaciones, que bastan para z > 3 con una tasa base tan baja.
CREATE VIEW analysis.p5_cancelacion_comercios AS
WITH so AS (
    SELECT DISTINCT i.seller_key, i.order_key, st.is_failed
    FROM dw.fact_order_items i
    JOIN dw.dim_order_status st USING (status_key)
),
agg AS (
    SELECT seller_key,
           count(*)                            AS orders,
           count(*) FILTER (WHERE is_failed)   AS failed_orders
    FROM so
    GROUP BY seller_key
),
base AS (
    SELECT sum(failed_orders)::numeric / sum(orders) AS p0 FROM agg
),
z AS (
    SELECT a.*, b.p0,
           (a.failed_orders::numeric / a.orders - b.p0) / sqrt(b.p0 * (1 - b.p0) / a.orders) AS z_score
    FROM agg a CROSS JOIN base b
)
SELECT ds.seller_id,
       ds.state,
       z.orders,
       z.failed_orders,
       round(100.0 * z.failed_orders / z.orders, 2) AS failed_rate_pct,
       round(100 * z.p0, 2)                         AS base_rate_pct,
       round(z.z_score, 2)                          AS z_score,
       (z.orders >= 20 AND z.failed_orders >= 3 AND z.z_score > 3)           AS is_alert
FROM z
JOIN dw.dim_seller ds USING (seller_key)
ORDER BY z.z_score DESC, z.orders DESC;
