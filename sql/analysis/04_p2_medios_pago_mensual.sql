-- P2 · Evolución mensual de la mezcla de medios de pago (participación en el TPV de cada mes).
-- Solo pedidos no fallidos.
CREATE VIEW analysis.p2_medios_pago_mensual AS
WITH pay AS (
    SELECT d.year_month, bool_and(d.in_regular_window) AS in_regular_window,
           t.payment_type,
           count(*)             AS transactions,
           sum(p.payment_value) AS tpv
    FROM dw.fact_payments p
    JOIN dw.dim_date d USING (date_key)
    JOIN dw.dim_payment_type t USING (payment_type_key)
    JOIN dw.dim_order_status s USING (status_key)
    WHERE NOT s.is_failed
    GROUP BY d.year_month, t.payment_type
)
SELECT year_month,
       in_regular_window,
       payment_type,
       transactions,
       tpv::numeric(14,2)                                                    AS tpv,
       round(100 * tpv / sum(tpv) OVER (PARTITION BY year_month), 2)        AS tpv_share_pct,
       round(tpv / transactions, 2)                                          AS avg_ticket
FROM pay
ORDER BY year_month, tpv DESC;
