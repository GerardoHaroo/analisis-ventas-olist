-- P3 · Transacciones y TPV por día de la semana, hora y medio de pago (base del mapa de calor).
-- Hora de compra tal como viene en el dato (se asume hora local de Brasil). Solo pedidos no fallidos.
-- Formato largo: una fila por día × hora × medio de pago, para agregar en la herramienta de BI.
CREATE VIEW analysis.p3_hora_dia AS
SELECT d.iso_dow,
       d.day_name,
       p.hour,
       h.day_part,
       t.payment_type,
       count(*)                          AS transactions,
       sum(p.payment_value)::numeric(14,2) AS tpv
FROM dw.fact_payments p
JOIN dw.dim_date d USING (date_key)
JOIN dw.dim_hour h USING (hour)
JOIN dw.dim_payment_type t USING (payment_type_key)
JOIN dw.dim_order_status s USING (status_key)
WHERE NOT s.is_failed
GROUP BY d.iso_dow, d.day_name, p.hour, h.day_part, t.payment_type
ORDER BY d.iso_dow, p.hour, t.payment_type;
