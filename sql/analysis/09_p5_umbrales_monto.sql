-- P5 · Umbral de monto atípico por medio de pago: pago > Q3 + 3·IQR.
-- Se usan todos los pagos, también los de pedidos fallidos, para comparar la tasa de fallo
-- de los pagos atípicos con la del resto.
CREATE VIEW analysis.p5_umbrales_monto AS
WITH pay AS (
    SELECT t.payment_type, p.payment_value, s.is_failed
    FROM dw.fact_payments p
    JOIN dw.dim_payment_type t USING (payment_type_key)
    JOIN dw.dim_order_status s USING (status_key)
),
q AS (
    SELECT payment_type,
           percentile_cont(0.25) WITHIN GROUP (ORDER BY payment_value)::numeric AS q1,
           percentile_cont(0.75) WITHIN GROUP (ORDER BY payment_value)::numeric AS q3
    FROM pay
    GROUP BY payment_type
),
th AS (
    SELECT payment_type, q1, q3, q3 - q1 AS iqr, q3 + 3 * (q3 - q1) AS threshold
    FROM q
)
SELECT th.payment_type,
       round(th.q1, 2)        AS q1,
       round(th.q3, 2)        AS q3,
       round(th.iqr, 2)       AS iqr,
       round(th.threshold, 2) AS threshold,
       count(*)                                                        AS payments,
       count(*) FILTER (WHERE p.payment_value > th.threshold)          AS outliers,
       round(100.0 * count(*) FILTER (WHERE p.payment_value > th.threshold) / count(*), 2) AS outliers_pct,
       sum(p.payment_value) FILTER (WHERE p.payment_value > th.threshold)::numeric(14,2)   AS outliers_amount,
       round(100 * sum(p.payment_value) FILTER (WHERE p.payment_value > th.threshold) / sum(p.payment_value), 2) AS outliers_amount_pct,
       round(100.0 * count(*) FILTER (WHERE p.payment_value > th.threshold AND p.is_failed)
             / nullif(count(*) FILTER (WHERE p.payment_value > th.threshold), 0), 2)       AS outliers_failed_pct,
       round(100.0 * count(*) FILTER (WHERE p.payment_value <= th.threshold AND p.is_failed)
             / nullif(count(*) FILTER (WHERE p.payment_value <= th.threshold), 0), 2)      AS others_failed_pct
FROM pay p
JOIN th USING (payment_type)
GROUP BY th.payment_type, th.q1, th.q3, th.iqr, th.threshold
ORDER BY payments DESC;
