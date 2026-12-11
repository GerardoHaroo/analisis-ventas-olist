-- Limpieza: crea el esquema clean a partir de raw (tipos reales y reglas de calidad).
-- raw no se modifica. Reglas documentadas en docs/04_calidad.md.
DROP SCHEMA IF EXISTS clean CASCADE;
CREATE SCHEMA clean;

-- Clientes: textos recortados; el prefijo postal sigue como texto.
CREATE TABLE clean.customers AS
SELECT customer_id,
       customer_unique_id,
       customer_zip_code_prefix AS zip_prefix,
       trim(customer_city)      AS city,
       upper(trim(customer_state)) AS state
FROM raw.customers;

CREATE TABLE clean.sellers AS
SELECT seller_id,
       seller_zip_code_prefix AS zip_prefix,
       trim(seller_city)      AS city,
       upper(trim(seller_state)) AS state
FROM raw.sellers;

-- Productos: columnas con ortografía corregida, medidas numéricas y categoría
-- en inglés (si no hay traducción se conserva el nombre original; sin categoría = 'unknown').
CREATE TABLE clean.products AS
SELECT p.product_id,
       NULLIF(p.product_category_name, '') AS category_pt,
       COALESCE(t.product_category_name_english,
                NULLIF(p.product_category_name, ''), 'unknown') AS category_en,
       NULLIF(p.product_name_lenght, '')::int        AS name_length,
       NULLIF(p.product_description_lenght, '')::int AS description_length,
       NULLIF(p.product_photos_qty, '')::int         AS photos_qty,
       NULLIF(p.product_weight_g, '')::int           AS weight_g,
       NULLIF(p.product_length_cm, '')::int          AS length_cm,
       NULLIF(p.product_height_cm, '')::int          AS height_cm,
       NULLIF(p.product_width_cm, '')::int           AS width_cm
FROM raw.products p
LEFT JOIN raw.category_translation t USING (product_category_name);

-- Pedidos: fechas como timestamp. Se conservan todos los estados.
-- in_regular_window marca los meses con volumen regular (2017-01 a 2018-08).
CREATE TABLE clean.orders AS
SELECT order_id,
       customer_id,
       order_status AS status,
       order_purchase_timestamp::timestamp                    AS purchased_at,
       NULLIF(order_approved_at, '')::timestamp               AS approved_at,
       NULLIF(order_delivered_carrier_date, '')::timestamp    AS carrier_at,
       NULLIF(order_delivered_customer_date, '')::timestamp   AS delivered_at,
       order_estimated_delivery_date::timestamp               AS estimated_delivery_at,
       order_purchase_timestamp::timestamp >= '2017-01-01'
         AND order_purchase_timestamp::timestamp < '2018-09-01' AS in_regular_window
FROM raw.orders;

CREATE TABLE clean.order_items AS
SELECT order_id,
       order_item_id::int            AS item_seq,
       product_id,
       seller_id,
       shipping_limit_date::timestamp AS shipping_limit_at,
       price::numeric(12,2)          AS price,
       freight_value::numeric(12,2)  AS freight_value
FROM raw.order_items;

-- Pagos: se excluyen los 9 pagos de monto 0 (6 voucher y 3 not_defined).
-- Dos pagos con tarjeta de crédito traen 0 cuotas: se corrigen a 1.
CREATE TABLE clean.order_payments AS
SELECT order_id,
       payment_sequential::int AS payment_seq,
       payment_type,
       CASE WHEN payment_type = 'credit_card' AND payment_installments::int = 0
            THEN 1 ELSE payment_installments::int END AS installments,
       payment_value::numeric(12,2) AS payment_value
FROM raw.order_payments
WHERE payment_value::numeric > 0;

-- Reseñas: un review_id puede repetirse en pedidos distintos; el grano es (review_id, order_id).
CREATE TABLE clean.order_reviews AS
SELECT review_id,
       order_id,
       review_score::int AS score,
       NULLIF(review_comment_title, '')   AS comment_title,
       NULLIF(review_comment_message, '') AS comment_message,
       review_creation_date::timestamp    AS created_at,
       review_answer_timestamp::timestamp AS answered_at
FROM raw.order_reviews;

-- Geolocalización: sin puntos fuera de Brasil y un registro por prefijo postal
-- (promedio de coordenadas; ciudad y estado más frecuentes). Elimina los duplicados.
CREATE TABLE clean.geolocation AS
SELECT geolocation_zip_code_prefix AS zip_prefix,
       avg(geolocation_lat::numeric)::numeric(9,6) AS lat,
       avg(geolocation_lng::numeric)::numeric(9,6) AS lng,
       mode() WITHIN GROUP (ORDER BY geolocation_city)  AS city,
       mode() WITHIN GROUP (ORDER BY geolocation_state) AS state
FROM raw.geolocation
WHERE geolocation_lat::numeric BETWEEN -34 AND 6
  AND geolocation_lng::numeric BETWEEN -74 AND -34
GROUP BY geolocation_zip_code_prefix;
