-- P4 · TPV por comercio, ranking y curva de Pareto.
-- TPV del comercio = allocated_payment de sus ítems (el pago del pedido repartido por ítem), solo pedidos no fallidos.
-- Un pedido con ítems de dos comercios cuenta como pedido para ambos.
CREATE VIEW analysis.p4_comercios AS
WITH s AS (
    SELECT i.seller_key,
           count(DISTINCT i.order_key) AS orders,
           count(*)                    AS items,
           sum(i.allocated_payment)    AS tpv
    FROM dw.fact_order_items i
    JOIN dw.dim_order_status st USING (status_key)
    WHERE NOT st.is_failed
    GROUP BY i.seller_key
)
SELECT row_number() OVER w                                             AS tpv_rank,
       ds.seller_id,
       ds.state,
       ds.city,
       s.orders,
       s.items,
       s.tpv::numeric(14,2)                                            AS tpv,
       round(s.tpv / s.orders, 2)                                      AS avg_ticket_order,
       round(100 * s.tpv / sum(s.tpv) OVER (), 4)                      AS tpv_pct,
       round(100 * sum(s.tpv) OVER w / sum(s.tpv) OVER (), 2)          AS cum_tpv_pct,
       round(100.0 * row_number() OVER w / count(*) OVER (), 2)        AS seller_percentile
FROM s
JOIN dw.dim_seller ds USING (seller_key)
WINDOW w AS (ORDER BY s.tpv DESC, ds.seller_id)
ORDER BY tpv_rank;
