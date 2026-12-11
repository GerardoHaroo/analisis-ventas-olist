-- P1 · Volumen, TPV y ticket promedio por mes.
-- Transacción = fila de fact_payments. TPV = pagos de pedidos no fallidos (sin canceled ni unavailable).
-- Los meses fuera de in_regular_window (antes de 2017 y desde sept. 2018) tienen muy pocos pedidos:
-- se muestran, pero no se calcula su crecimiento.
CREATE VIEW analysis.p1_tpv_mensual AS
WITH months AS (
    SELECT year_month, bool_and(in_regular_window) AS in_regular_window
    FROM dw.dim_date
    GROUP BY year_month
),
ord AS (
    SELECT d.year_month,
           count(*)                             AS orders,
           count(*) FILTER (WHERE s.is_failed)  AS failed_orders
    FROM dw.fact_orders f
    JOIN dw.dim_date d USING (date_key)
    JOIN dw.dim_order_status s USING (status_key)
    GROUP BY d.year_month
),
pay AS (
    SELECT d.year_month,
           count(*)             AS transactions,
           sum(p.payment_value) AS tpv
    FROM dw.fact_payments p
    JOIN dw.dim_date d USING (date_key)
    JOIN dw.dim_order_status s USING (status_key)
    WHERE NOT s.is_failed
    GROUP BY d.year_month
)
SELECT m.year_month,
       m.in_regular_window,
       coalesce(o.orders, 0)                         AS orders,
       coalesce(o.orders - o.failed_orders, 0)       AS valid_orders,
       coalesce(p.transactions, 0)                   AS transactions,
       coalesce(p.tpv, 0)::numeric(14,2)             AS tpv,
       round(p.tpv / nullif(o.orders - o.failed_orders, 0), 2) AS avg_ticket_order,
       round(p.tpv / nullif(p.transactions, 0), 2)   AS avg_ticket_transaction,
       round(100.0 * o.failed_orders / nullif(o.orders, 0), 2) AS failed_rate_pct,
       CASE WHEN m.in_regular_window AND lag(m.in_regular_window) OVER w
            THEN round(100 * (p.tpv / nullif(lag(p.tpv) OVER w, 0) - 1), 2)
       END                                           AS tpv_mom_pct
FROM months m
LEFT JOIN ord o USING (year_month)
LEFT JOIN pay p USING (year_month)
WINDOW w AS (ORDER BY m.year_month)
ORDER BY m.year_month;
