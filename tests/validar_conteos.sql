-- Compara el número de filas de cada tabla raw con el esperado.
SELECT t AS tabla, esperado, real,
       CASE WHEN esperado = real THEN 'OK' ELSE 'FALLA' END AS resultado
FROM (
    SELECT 'orders' AS t, 99441 AS esperado, (SELECT count(*) FROM raw.orders) AS real
    UNION ALL SELECT 'order_payments', 103886, (SELECT count(*) FROM raw.order_payments)
    UNION ALL SELECT 'order_items', 112650, (SELECT count(*) FROM raw.order_items)
    UNION ALL SELECT 'customers', 99441, (SELECT count(*) FROM raw.customers)
    UNION ALL SELECT 'sellers', 3095, (SELECT count(*) FROM raw.sellers)
    UNION ALL SELECT 'products', 32951, (SELECT count(*) FROM raw.products)
    UNION ALL SELECT 'category_translation', 71, (SELECT count(*) FROM raw.category_translation)
    UNION ALL SELECT 'order_reviews', 99224, (SELECT count(*) FROM raw.order_reviews)
    UNION ALL SELECT 'geolocation', 1000163, (SELECT count(*) FROM raw.geolocation)
) c;
