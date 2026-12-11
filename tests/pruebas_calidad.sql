-- Pruebas de calidad sobre el esquema clean.
-- Cada fila: prueba, valor esperado, valor real y resultado (OK / FALLA).
-- Grupo "volumen": filas por tabla. Grupo "integridad": llaves y huérfanos.
-- Grupo "dominio": valores válidos. Grupo "consistencia": fechas y coordenadas.
-- Grupo "conocido": casos del origen que se conservan a propósito (ver docs/04_calidad.md).
SELECT grupo, prueba, esperado, real,
       CASE WHEN esperado = real THEN 'OK' ELSE 'FALLA' END AS resultado
FROM (
    -- volumen
    SELECT 'volumen' grupo, 'orders' prueba, 99441::bigint esperado, (SELECT count(*) FROM clean.orders) real
    UNION ALL SELECT 'volumen', 'order_items', 112650, (SELECT count(*) FROM clean.order_items)
    UNION ALL SELECT 'volumen', 'order_payments (103,886 menos 9 de monto 0)', 103877, (SELECT count(*) FROM clean.order_payments)
    UNION ALL SELECT 'volumen', 'order_reviews', 99224, (SELECT count(*) FROM clean.order_reviews)
    UNION ALL SELECT 'volumen', 'customers', 99441, (SELECT count(*) FROM clean.customers)
    UNION ALL SELECT 'volumen', 'sellers', 3095, (SELECT count(*) FROM clean.sellers)
    UNION ALL SELECT 'volumen', 'products', 32951, (SELECT count(*) FROM clean.products)
    UNION ALL SELECT 'volumen', 'geolocation (un registro por prefijo)', 19010, (SELECT count(*) FROM clean.geolocation)

    -- integridad: llaves nulas y duplicadas
    UNION ALL SELECT 'integridad', 'orders.order_id nulo o duplicado', 0, (SELECT count(*) - count(DISTINCT order_id) + count(*) FILTER (WHERE order_id IS NULL) FROM clean.orders)
    UNION ALL SELECT 'integridad', 'customers.customer_id nulo o duplicado', 0, (SELECT count(*) - count(DISTINCT customer_id) + count(*) FILTER (WHERE customer_id IS NULL) FROM clean.customers)
    UNION ALL SELECT 'integridad', 'sellers.seller_id nulo o duplicado', 0, (SELECT count(*) - count(DISTINCT seller_id) + count(*) FILTER (WHERE seller_id IS NULL) FROM clean.sellers)
    UNION ALL SELECT 'integridad', 'products.product_id nulo o duplicado', 0, (SELECT count(*) - count(DISTINCT product_id) + count(*) FILTER (WHERE product_id IS NULL) FROM clean.products)
    UNION ALL SELECT 'integridad', 'order_items (order_id, item_seq) duplicado', 0, (SELECT count(*) - count(DISTINCT (order_id, item_seq)) FROM clean.order_items)
    UNION ALL SELECT 'integridad', 'order_payments (order_id, payment_seq) duplicado', 0, (SELECT count(*) - count(DISTINCT (order_id, payment_seq)) FROM clean.order_payments)
    UNION ALL SELECT 'integridad', 'order_reviews (review_id, order_id) duplicado', 0, (SELECT count(*) - count(DISTINCT (review_id, order_id)) FROM clean.order_reviews)
    UNION ALL SELECT 'integridad', 'geolocation.zip_prefix duplicado', 0, (SELECT count(*) - count(DISTINCT zip_prefix) FROM clean.geolocation)
    -- integridad: huérfanos
    UNION ALL SELECT 'integridad', 'orders sin cliente', 0, (SELECT count(*) FROM clean.orders o WHERE NOT EXISTS (SELECT 1 FROM clean.customers c WHERE c.customer_id = o.customer_id))
    UNION ALL SELECT 'integridad', 'items sin pedido', 0, (SELECT count(*) FROM clean.order_items i WHERE NOT EXISTS (SELECT 1 FROM clean.orders o WHERE o.order_id = i.order_id))
    UNION ALL SELECT 'integridad', 'items sin vendedor', 0, (SELECT count(*) FROM clean.order_items i WHERE NOT EXISTS (SELECT 1 FROM clean.sellers s WHERE s.seller_id = i.seller_id))
    UNION ALL SELECT 'integridad', 'items sin producto', 0, (SELECT count(*) FROM clean.order_items i WHERE NOT EXISTS (SELECT 1 FROM clean.products p WHERE p.product_id = i.product_id))
    UNION ALL SELECT 'integridad', 'pagos sin pedido', 0, (SELECT count(*) FROM clean.order_payments p WHERE NOT EXISTS (SELECT 1 FROM clean.orders o WHERE o.order_id = p.order_id))
    UNION ALL SELECT 'integridad', 'reseñas sin pedido', 0, (SELECT count(*) FROM clean.order_reviews r WHERE NOT EXISTS (SELECT 1 FROM clean.orders o WHERE o.order_id = r.order_id))

    -- dominio
    UNION ALL SELECT 'dominio', 'status fuera de los 8 valores', 0, (SELECT count(*) FROM clean.orders WHERE status NOT IN ('delivered','shipped','canceled','unavailable','invoiced','processing','created','approved'))
    UNION ALL SELECT 'dominio', 'payment_type fuera de los 4 valores', 0, (SELECT count(*) FROM clean.order_payments WHERE payment_type NOT IN ('credit_card','boleto','voucher','debit_card'))
    UNION ALL SELECT 'dominio', 'pagos con monto <= 0', 0, (SELECT count(*) FROM clean.order_payments WHERE payment_value <= 0)
    UNION ALL SELECT 'dominio', 'pagos con cuotas < 1', 0, (SELECT count(*) FROM clean.order_payments WHERE installments < 1)
    UNION ALL SELECT 'dominio', 'items con precio <= 0', 0, (SELECT count(*) FROM clean.order_items WHERE price <= 0)
    UNION ALL SELECT 'dominio', 'items con flete < 0', 0, (SELECT count(*) FROM clean.order_items WHERE freight_value < 0)
    UNION ALL SELECT 'dominio', 'reseñas con score fuera de 1-5', 0, (SELECT count(*) FROM clean.order_reviews WHERE score NOT BETWEEN 1 AND 5)
    UNION ALL SELECT 'dominio', 'prefijos postales que no son de 5 dígitos', 0, (
        SELECT (SELECT count(*) FROM clean.customers WHERE zip_prefix !~ '^[0-9]{5}$')
             + (SELECT count(*) FROM clean.sellers WHERE zip_prefix !~ '^[0-9]{5}$')
             + (SELECT count(*) FROM clean.geolocation WHERE zip_prefix !~ '^[0-9]{5}$'))
    UNION ALL SELECT 'dominio', 'estados con formato distinto a 2 letras', 0, (
        SELECT (SELECT count(*) FROM clean.customers WHERE state !~ '^[A-Z]{2}$')
             + (SELECT count(*) FROM clean.sellers WHERE state !~ '^[A-Z]{2}$'))
    UNION ALL SELECT 'dominio', 'productos sin category_en', 0, (SELECT count(*) FROM clean.products WHERE category_en IS NULL)

    -- consistencia
    UNION ALL SELECT 'consistencia', 'aprobado antes de la compra', 0, (SELECT count(*) FROM clean.orders WHERE approved_at < purchased_at)
    UNION ALL SELECT 'consistencia', 'entrega antes de la compra', 0, (SELECT count(*) FROM clean.orders WHERE delivered_at < purchased_at)
    UNION ALL SELECT 'consistencia', 'coordenadas fuera de Brasil', 0, (SELECT count(*) FROM clean.geolocation WHERE lat NOT BETWEEN -34 AND 6 OR lng NOT BETWEEN -74 AND -34)

    -- conocido: casos del origen que se conservan
    UNION ALL SELECT 'conocido', 'pedidos sin ítems (unavailable, canceled y otros)', 775, (SELECT count(*) FROM clean.orders o WHERE NOT EXISTS (SELECT 1 FROM clean.order_items i WHERE i.order_id = o.order_id))
    UNION ALL SELECT 'conocido', 'pedidos delivered sin fecha de entrega', 8, (SELECT count(*) FROM clean.orders WHERE status = 'delivered' AND delivered_at IS NULL)
    UNION ALL SELECT 'conocido', 'pedidos sin pago (1 del origen y 3 con solo pagos de monto 0)', 4, (SELECT count(*) FROM clean.orders o WHERE NOT EXISTS (SELECT 1 FROM clean.order_payments p WHERE p.order_id = o.order_id))
    UNION ALL SELECT 'conocido', 'pedidos canceled con fecha de entrega', 6, (SELECT count(*) FROM clean.orders WHERE status <> 'delivered' AND delivered_at IS NOT NULL)
    UNION ALL SELECT 'conocido', 'pedidos fuera de la ventana 2017-01 a 2018-08', 349, (SELECT count(*) FROM clean.orders WHERE NOT in_regular_window)
    UNION ALL SELECT 'conocido', 'review_id repetido en pedidos distintos', 789, (SELECT count(*) FROM (SELECT review_id FROM clean.order_reviews GROUP BY review_id HAVING count(*) > 1) t)
    UNION ALL SELECT 'conocido', 'prefijos de clientes sin coordenadas', 158, (SELECT count(*) FROM (SELECT DISTINCT zip_prefix FROM clean.customers) c WHERE NOT EXISTS (SELECT 1 FROM clean.geolocation g WHERE g.zip_prefix = c.zip_prefix))
) pruebas
ORDER BY CASE grupo WHEN 'volumen' THEN 1 WHEN 'integridad' THEN 2 WHEN 'dominio' THEN 3 WHEN 'consistencia' THEN 4 ELSE 5 END;
