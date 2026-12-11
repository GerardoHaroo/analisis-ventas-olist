-- Pruebas del modelo dimensional (esquema dw): una fila por prueba con OK o FALLA.
WITH t(prueba, esperado, real) AS (
  VALUES
  ('fact_orders = clean.orders',        (SELECT count(*) FROM clean.orders)::numeric,        (SELECT count(*) FROM dw.fact_orders)::numeric),
  ('fact_payments = clean.order_payments', (SELECT count(*) FROM clean.order_payments)::numeric, (SELECT count(*) FROM dw.fact_payments)::numeric),
  ('fact_order_items = clean.order_items', (SELECT count(*) FROM clean.order_items)::numeric,  (SELECT count(*) FROM dw.fact_order_items)::numeric),
  ('TPV de fact_payments = clean',      (SELECT sum(payment_value) FROM clean.order_payments), (SELECT sum(payment_value) FROM dw.fact_payments)),
  ('Precio de fact_order_items = clean', (SELECT sum(price) FROM clean.order_items),          (SELECT sum(price) FROM dw.fact_order_items)),
  ('Flete de fact_order_items = clean', (SELECT sum(freight_value) FROM clean.order_items),   (SELECT sum(freight_value) FROM dw.fact_order_items)),
  ('Pago asignado a ítems ≈ pagos de pedidos con ítems (tolerancia 5)',
      (SELECT sum(payment_total) FROM dw.fact_orders WHERE items_qty > 0),
      (SELECT sum(allocated_payment) FROM dw.fact_order_items)),
  ('Pedidos con 1 fila en fact_orders por order_id', (SELECT count(DISTINCT order_id) FROM dw.fact_orders)::numeric, (SELECT count(*) FROM dw.fact_orders)::numeric),
  ('Pagos sin medio de pago',           0, (SELECT count(*) FROM dw.fact_payments WHERE payment_type_key IS NULL)::numeric),
  ('Pedidos fuera de dim_date',         0, (SELECT count(*) FROM dw.fact_orders f LEFT JOIN dw.dim_date d USING (date_key) WHERE d.date_key IS NULL)::numeric),
  ('Días en dim_date sin huecos',       (SELECT max(date) - min(date) + 1 FROM dw.dim_date)::numeric, (SELECT count(*) FROM dw.dim_date)::numeric),
  ('Estados failed = canceled + unavailable', (SELECT count(*) FROM clean.orders WHERE status IN ('canceled','unavailable'))::numeric,
      (SELECT count(*) FROM dw.fact_orders f JOIN dw.dim_order_status s USING (status_key) WHERE s.is_failed)::numeric),
  ('Entregas del día estimado marcadas tarde', 0, (SELECT count(*) FROM dw.fact_orders WHERE is_late AND delivered_at::date = estimated_delivery_at::date)::numeric),
  ('Nombres de mes y día en inglés', 19, (SELECT count(DISTINCT month_name) + count(DISTINCT day_name) FROM dw.dim_date WHERE month_name IN ('January','February','March','April','May','June','July','August','September','October','November','December') AND day_name IN ('Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday'))::numeric),
  ('Clientes duplicados en dim_customer', 0, (SELECT count(*) - count(DISTINCT customer_id) FROM dw.dim_customer)::numeric),
  ('Comercios con ítems sin dim_seller', 0, (SELECT count(*) FROM clean.order_items i LEFT JOIN dw.dim_seller s USING (seller_id) WHERE s.seller_key IS NULL)::numeric)
)
SELECT prueba, esperado, real,
       CASE WHEN abs(esperado - real) <= CASE WHEN prueba LIKE 'Pago asignado%' THEN 5 ELSE 0 END
            THEN 'OK' ELSE 'FALLA' END AS resultado
FROM t;
