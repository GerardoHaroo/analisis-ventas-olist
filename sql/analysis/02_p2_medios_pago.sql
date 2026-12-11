-- P2 · Mezcla de medios de pago: transacciones, TPV, ticket y uso de cuotas.
-- Solo pedidos no fallidos. Un pedido puede tener varios pagos (p. ej. varios vouchers):
-- cada pago cuenta como una transacción.
CREATE VIEW analysis.p2_medios_pago AS
WITH pay AS (
    SELECT t.payment_type, p.installments, p.payment_value
    FROM dw.fact_payments p
    JOIN dw.dim_payment_type t USING (payment_type_key)
    JOIN dw.dim_order_status s USING (status_key)
    WHERE NOT s.is_failed
)
SELECT payment_type,
       count(*)                                                    AS transactions,
       round(100.0 * count(*) / sum(count(*)) OVER (), 2)          AS transactions_pct,
       sum(payment_value)::numeric(14,2)                           AS tpv,
       round(100 * sum(payment_value) / sum(sum(payment_value)) OVER (), 2) AS tpv_pct,
       round(avg(payment_value), 2)                                AS avg_ticket,
       round(avg(installments), 2)                                 AS avg_installments,
       round(100.0 * count(*) FILTER (WHERE installments > 1) / count(*), 2) AS installments_gt1_pct
FROM pay
GROUP BY payment_type
ORDER BY tpv DESC;
