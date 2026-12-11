-- Pruebas del esquema analysis: las vistas cuadran con el modelo dw. Una fila por prueba con OK o FALLA.
WITH k AS (
  SELECT (SELECT sum(p.payment_value) FROM dw.fact_payments p JOIN dw.dim_order_status s USING (status_key) WHERE NOT s.is_failed) AS tpv,
         (SELECT count(*) FROM dw.fact_payments p JOIN dw.dim_order_status s USING (status_key) WHERE NOT s.is_failed)::numeric AS txn,
         (SELECT sum(i.allocated_payment) FROM dw.fact_order_items i JOIN dw.dim_order_status s USING (status_key) WHERE NOT s.is_failed) AS seller_tpv
),
t(prueba, esperado, real) AS (
  SELECT 'TPV total = 15,739,137.01', 15739137.01, tpv FROM k
  UNION ALL SELECT 'P1 TPV = TPV total', tpv, (SELECT sum(tpv) FROM analysis.p1_tpv_mensual) FROM k
  UNION ALL SELECT 'P1 pedidos = fact_orders', (SELECT count(*) FROM dw.fact_orders)::numeric, (SELECT sum(orders) FROM analysis.p1_tpv_mensual)
  UNION ALL SELECT 'P1 meses sin huecos', (SELECT count(DISTINCT year_month) FROM dw.dim_date)::numeric, (SELECT count(*) FROM analysis.p1_tpv_mensual)::numeric
  UNION ALL SELECT 'P2 medios TPV = TPV total', tpv, (SELECT sum(tpv) FROM analysis.p2_medios_pago) FROM k
  UNION ALL SELECT 'P2 medios transacciones = total', txn, (SELECT sum(transactions) FROM analysis.p2_medios_pago) FROM k
  UNION ALL SELECT 'P2 cuotas = TPV de credit_card', (SELECT tpv FROM analysis.p2_medios_pago WHERE payment_type = 'credit_card'), (SELECT sum(tpv) FROM analysis.p2_cuotas)
  UNION ALL SELECT 'P2 mensual TPV = TPV total', tpv, (SELECT sum(tpv) FROM analysis.p2_medios_pago_mensual) FROM k
  UNION ALL SELECT 'P3 transacciones = total', txn, (SELECT sum(transactions) FROM analysis.p3_hora_dia) FROM k
  UNION ALL SELECT 'P3 TPV = TPV total', tpv, (SELECT sum(tpv) FROM analysis.p3_hora_dia) FROM k
  UNION ALL SELECT 'P4 comercios TPV = ítems no fallidos', round(seller_tpv, 2), (SELECT sum(tpv) FROM analysis.p4_comercios) FROM k
  UNION ALL SELECT 'P4 Pareto llega a 100 %', 100, (SELECT max(cum_tpv_pct) FROM analysis.p4_comercios)
  UNION ALL SELECT 'P4 estados TPV comercio = P4 comercios', (SELECT sum(tpv) FROM analysis.p4_comercios), (SELECT sum(seller_tpv) FROM analysis.p4_estados)
  UNION ALL SELECT 'P4 estados TPV comprador = TPV total', tpv, (SELECT sum(customer_tpv) FROM analysis.p4_estados) FROM k
  UNION ALL SELECT 'P5 umbrales cubren todos los pagos', (SELECT count(*) FROM dw.fact_payments)::numeric, (SELECT sum(payments) FROM analysis.p5_umbrales_monto)
  UNION ALL SELECT 'P5 lista atípicos = conteo de umbrales', (SELECT sum(outliers) FROM analysis.p5_umbrales_monto), (SELECT count(*) FROM analysis.p5_montos_atipicos)::numeric
  UNION ALL SELECT 'P5 cancelación: un registro por comercio', (SELECT count(*) FROM dw.dim_seller)::numeric, (SELECT count(*) FROM analysis.p5_cancelacion_comercios)::numeric
  UNION ALL SELECT 'P5 picos: un registro por día regular', (SELECT count(*) FROM dw.dim_date WHERE in_regular_window)::numeric, (SELECT count(*) FROM analysis.p5_picos_diarios)::numeric
)
SELECT prueba, esperado, real,
       CASE WHEN round(esperado, 2) = round(real, 2) THEN 'OK' ELSE 'FALLA' END AS resultado
FROM t;
