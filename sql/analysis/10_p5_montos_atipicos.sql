-- P5 · Lista de pagos atípicos (sobre el umbral de analysis.p5_umbrales_monto), del mayor al menor.
CREATE VIEW analysis.p5_montos_atipicos AS
SELECT o.order_id,
       o.purchased_at,
       s.status,
       s.is_failed,
       t.payment_type,
       p.payment_seq,
       p.installments,
       p.payment_value,
       u.threshold,
       round(p.payment_value / u.threshold, 2) AS times_threshold,
       dc.state                                AS customer_state,
       o.items_qty
FROM dw.fact_payments p
JOIN dw.fact_orders o USING (order_key)
JOIN dw.dim_payment_type t ON t.payment_type_key = p.payment_type_key
JOIN dw.dim_order_status s ON s.status_key = p.status_key
JOIN dw.dim_customer dc ON dc.customer_key = p.customer_key
JOIN analysis.p5_umbrales_monto u ON u.payment_type = t.payment_type
WHERE p.payment_value > u.threshold
ORDER BY p.payment_value DESC;
