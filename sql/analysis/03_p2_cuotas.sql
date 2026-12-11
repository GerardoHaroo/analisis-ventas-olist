-- P2 · Cuotas en tarjeta de crédito: cuánto se usa cada plazo y cómo cambia el ticket.
-- Solo credit_card y pedidos no fallidos. Los pagos con 0 cuotas se cuentan como 1 (pago de contado).
CREATE VIEW analysis.p2_cuotas AS
WITH pay AS (
    SELECT p.payment_value,
           CASE WHEN p.installments <= 1  THEN 1
                WHEN p.installments <= 3  THEN 2
                WHEN p.installments <= 6  THEN 3
                WHEN p.installments <= 9  THEN 4
                WHEN p.installments = 10  THEN 5
                ELSE 6 END AS group_order
    FROM dw.fact_payments p
    JOIN dw.dim_payment_type t USING (payment_type_key)
    JOIN dw.dim_order_status s USING (status_key)
    WHERE NOT s.is_failed AND t.payment_type = 'credit_card'
)
SELECT group_order,
       (ARRAY['1', '2-3', '4-6', '7-9', '10', '11+'])[group_order]  AS installments_group,
       count(*)                                                    AS transactions,
       round(100.0 * count(*) / sum(count(*)) OVER (), 2)          AS transactions_pct,
       sum(payment_value)::numeric(14,2)                           AS tpv,
       round(100 * sum(payment_value) / sum(sum(payment_value)) OVER (), 2) AS tpv_pct,
       round(avg(payment_value), 2)                                AS avg_ticket,
       round(percentile_cont(0.5) WITHIN GROUP (ORDER BY payment_value)::numeric, 2) AS median_ticket
FROM pay
GROUP BY group_order
ORDER BY group_order;
