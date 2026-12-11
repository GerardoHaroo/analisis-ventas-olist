-- P5 · Días con volumen inusual: transacciones del día frente a los 28 días anteriores.
-- Solo días de in_regular_window y pedidos no fallidos. Alerta cuando |z| > 3; los primeros
-- 28 días no tienen historia suficiente y no se marcan.
CREATE VIEW analysis.p5_picos_diarios AS
WITH pay AS (
    SELECT p.date_key, p.payment_value
    FROM dw.fact_payments p
    JOIN dw.dim_order_status s USING (status_key)
    WHERE NOT s.is_failed
),
d AS (
    SELECT dd.date, dd.day_name,
           count(pay.date_key)                         AS transactions,
           coalesce(sum(pay.payment_value), 0)         AS tpv
    FROM dw.dim_date dd
    LEFT JOIN pay USING (date_key)
    WHERE dd.in_regular_window
    GROUP BY dd.date, dd.day_name
),
w AS (
    SELECT d.*,
           count(*)                  OVER prev AS history_days,
           avg(transactions)         OVER prev AS avg_prev_28d,
           stddev_samp(transactions) OVER prev AS sd_prev_28d
    FROM d
    WINDOW prev AS (ORDER BY date ROWS BETWEEN 28 PRECEDING AND 1 PRECEDING)
)
SELECT date,
       day_name,
       transactions,
       tpv::numeric(14,2)                                        AS tpv,
       round(avg_prev_28d, 1)                                    AS avg_prev_28d,
       round((transactions - avg_prev_28d) / nullif(sd_prev_28d, 0), 2) AS z_score,
       CASE WHEN history_days < 28 THEN NULL
            WHEN (transactions - avg_prev_28d) / nullif(sd_prev_28d, 0) > 3  THEN 'alto'
            WHEN (transactions - avg_prev_28d) / nullif(sd_prev_28d, 0) < -3 THEN 'bajo'
       END                                                       AS spike
FROM w
ORDER BY date;
