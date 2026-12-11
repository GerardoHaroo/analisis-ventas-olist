-- Modelo dimensional (esquema dw) construido desde clean. Documentado en docs/05_modelo.md.
-- Tres tablas de hechos: pedidos, pagos e ítems. Se puede ejecutar las veces que se quiera.
DROP SCHEMA IF EXISTS dw CASCADE;
CREATE SCHEMA dw;

-- ---------- Dimensiones ----------

-- Fechas: un registro por día desde el primer hasta el último día de compra.
CREATE TABLE dw.dim_date AS
SELECT to_char(d, 'YYYYMMDD')::int AS date_key,
       d::date                     AS date,
       extract(year FROM d)::int   AS year,
       extract(quarter FROM d)::int AS quarter,
       extract(month FROM d)::int  AS month,
       to_char(d, 'YYYY-MM')       AS year_month,
       to_char(d, 'FMMonth')       AS month_name,       -- nombres fijos en inglés, sin depender del idioma del servidor
       extract(day FROM d)::int    AS day,
       extract(isodow FROM d)::int AS iso_dow,          -- 1 = lunes
       to_char(d, 'FMDay')         AS day_name,
       extract(isodow FROM d) >= 6 AS is_weekend,
       d >= '2017-01-01' AND d < '2018-09-01' AS in_regular_window
FROM generate_series((SELECT min(purchased_at)::date FROM clean.orders),
                     (SELECT max(purchased_at)::date FROM clean.orders),
                     interval '1 day') AS g(d);
ALTER TABLE dw.dim_date ADD PRIMARY KEY (date_key);

-- Horas del día (para el mapa de calor hora × día).
CREATE TABLE dw.dim_hour AS
SELECT h AS hour,
       CASE WHEN h < 6  THEN 'Madrugada'
            WHEN h < 12 THEN 'Mañana'
            WHEN h < 19 THEN 'Tarde'
            ELSE 'Noche' END AS day_part
FROM generate_series(0, 23) AS g(h);
ALTER TABLE dw.dim_hour ADD PRIMARY KEY (hour);

-- Medios de pago.
CREATE TABLE dw.dim_payment_type (
    payment_type_key serial PRIMARY KEY,
    payment_type     text NOT NULL UNIQUE,
    is_card          boolean NOT NULL
);
INSERT INTO dw.dim_payment_type (payment_type, is_card)
SELECT DISTINCT payment_type, payment_type IN ('credit_card', 'debit_card')
FROM clean.order_payments
ORDER BY 1;

-- Estados del pedido. is_failed agrupa los dos que sirven de proxy de transacción fallida.
CREATE TABLE dw.dim_order_status (
    status_key serial PRIMARY KEY,
    status     text NOT NULL UNIQUE,
    is_failed  boolean NOT NULL
);
INSERT INTO dw.dim_order_status (status, is_failed)
SELECT DISTINCT status, status IN ('canceled', 'unavailable')
FROM clean.orders
ORDER BY 1;

-- Clientes: un registro por customer_id (el id de cada pedido); customer_unique_id identifica a la persona.
CREATE TABLE dw.dim_customer AS
SELECT row_number() OVER (ORDER BY c.customer_id)::int AS customer_key,
       c.customer_id,
       c.customer_unique_id,
       c.zip_prefix, c.city, c.state,
       g.lat, g.lng
FROM clean.customers c
LEFT JOIN clean.geolocation g USING (zip_prefix);
ALTER TABLE dw.dim_customer ADD PRIMARY KEY (customer_key);
CREATE UNIQUE INDEX ON dw.dim_customer (customer_id);

-- Comercios (sellers).
CREATE TABLE dw.dim_seller AS
SELECT row_number() OVER (ORDER BY s.seller_id)::int AS seller_key,
       s.seller_id,
       s.zip_prefix, s.city, s.state,
       g.lat, g.lng
FROM clean.sellers s
LEFT JOIN clean.geolocation g USING (zip_prefix);
ALTER TABLE dw.dim_seller ADD PRIMARY KEY (seller_key);
CREATE UNIQUE INDEX ON dw.dim_seller (seller_id);

-- Productos.
CREATE TABLE dw.dim_product AS
SELECT row_number() OVER (ORDER BY product_id)::int AS product_key,
       product_id, category_pt, category_en,
       weight_g, length_cm, height_cm, width_cm, photos_qty
FROM clean.products;
ALTER TABLE dw.dim_product ADD PRIMARY KEY (product_key);
CREATE UNIQUE INDEX ON dw.dim_product (product_id);

-- ---------- Hechos ----------

-- Pedidos: una fila por pedido (99,441). Incluye los que no tienen ítems ni pago.
CREATE TABLE dw.fact_orders AS
WITH it AS (
    SELECT order_id, count(*) AS items_qty,
           sum(price) AS items_value, sum(freight_value) AS freight_value
    FROM clean.order_items GROUP BY order_id
), pay AS (
    SELECT order_id, count(*) AS payments_qty, sum(payment_value) AS payment_total,
           max(installments) AS max_installments
    FROM clean.order_payments GROUP BY order_id
), rev AS (
    SELECT order_id, avg(score)::numeric(3,2) AS review_score
    FROM clean.order_reviews GROUP BY order_id
)
SELECT row_number() OVER (ORDER BY o.order_id)::int AS order_key,
       o.order_id,
       to_char(o.purchased_at, 'YYYYMMDD')::int AS date_key,
       extract(hour FROM o.purchased_at)::int   AS hour,
       c.customer_key,
       s.status_key,
       o.purchased_at, o.approved_at, o.carrier_at, o.delivered_at, o.estimated_delivery_at,
       COALESCE(it.items_qty, 0)     AS items_qty,
       COALESCE(it.items_value, 0)   AS items_value,
       COALESCE(it.freight_value, 0) AS freight_value,
       COALESCE(pay.payments_qty, 0) AS payments_qty,
       COALESCE(pay.payment_total, 0) AS payment_total,
       pay.max_installments,
       rev.review_score,
       (o.delivered_at::date - o.purchased_at::date) AS delivery_days,
       -- La fecha estimada no trae hora: se compara por día para no marcar tarde una entrega del mismo día.
       (o.delivered_at::date > o.estimated_delivery_at::date) AS is_late
FROM clean.orders o
JOIN dw.dim_customer c     ON c.customer_id = o.customer_id
JOIN dw.dim_order_status s ON s.status = o.status
LEFT JOIN it  ON it.order_id  = o.order_id
LEFT JOIN pay ON pay.order_id = o.order_id
LEFT JOIN rev ON rev.order_id = o.order_id;
ALTER TABLE dw.fact_orders ADD PRIMARY KEY (order_key);
CREATE UNIQUE INDEX ON dw.fact_orders (order_id);

-- Pagos: una fila por pago (103,877). Es la tabla de transacciones y del TPV.
CREATE TABLE dw.fact_payments AS
SELECT o.order_key,
       o.date_key,
       o.hour,
       o.customer_key,
       o.status_key,
       t.payment_type_key,
       p.payment_seq,
       p.installments,
       p.payment_value
FROM clean.order_payments p
JOIN dw.fact_orders o ON o.order_id = p.order_id
JOIN dw.dim_payment_type t ON t.payment_type = p.payment_type;
ALTER TABLE dw.fact_payments ADD PRIMARY KEY (order_key, payment_seq);

-- Ítems: una fila por ítem vendido (112,650). Une pedido, comercio y producto.
-- allocated_payment reparte el pago del pedido entre sus ítems según su peso
-- en (precio + flete); así el TPV se puede ver por comercio y suma el total pagado.
CREATE TABLE dw.fact_order_items AS
WITH w AS (
    SELECT i.*, i.price + i.freight_value AS item_total,
           sum(i.price + i.freight_value) OVER (PARTITION BY i.order_id) AS order_total
    FROM clean.order_items i
)
SELECT o.order_key,
       w.item_seq,
       o.date_key,
       o.hour,
       o.customer_key,
       o.status_key,
       s.seller_key,
       p.product_key,
       w.price,
       w.freight_value,
       w.item_total,
       CASE WHEN w.order_total > 0
            THEN round(o.payment_total * w.item_total / w.order_total, 2)
            ELSE 0 END AS allocated_payment
FROM w
JOIN dw.fact_orders o ON o.order_id = w.order_id
JOIN dw.dim_seller  s ON s.seller_id = w.seller_id
JOIN dw.dim_product p ON p.product_id = w.product_id;
ALTER TABLE dw.fact_order_items ADD PRIMARY KEY (order_key, item_seq);

-- ---------- Llaves foráneas e índices ----------
ALTER TABLE dw.fact_orders
    ADD FOREIGN KEY (date_key)     REFERENCES dw.dim_date,
    ADD FOREIGN KEY (hour)         REFERENCES dw.dim_hour,
    ADD FOREIGN KEY (customer_key) REFERENCES dw.dim_customer,
    ADD FOREIGN KEY (status_key)   REFERENCES dw.dim_order_status;
ALTER TABLE dw.fact_payments
    ADD FOREIGN KEY (order_key)        REFERENCES dw.fact_orders,
    ADD FOREIGN KEY (date_key)         REFERENCES dw.dim_date,
    ADD FOREIGN KEY (hour)             REFERENCES dw.dim_hour,
    ADD FOREIGN KEY (customer_key)     REFERENCES dw.dim_customer,
    ADD FOREIGN KEY (status_key)       REFERENCES dw.dim_order_status,
    ADD FOREIGN KEY (payment_type_key) REFERENCES dw.dim_payment_type;
ALTER TABLE dw.fact_order_items
    ADD FOREIGN KEY (order_key)    REFERENCES dw.fact_orders,
    ADD FOREIGN KEY (date_key)     REFERENCES dw.dim_date,
    ADD FOREIGN KEY (hour)         REFERENCES dw.dim_hour,
    ADD FOREIGN KEY (customer_key) REFERENCES dw.dim_customer,
    ADD FOREIGN KEY (status_key)   REFERENCES dw.dim_order_status,
    ADD FOREIGN KEY (seller_key)   REFERENCES dw.dim_seller,
    ADD FOREIGN KEY (product_key)  REFERENCES dw.dim_product;

CREATE INDEX ON dw.fact_orders (date_key);
CREATE INDEX ON dw.fact_payments (date_key);
CREATE INDEX ON dw.fact_payments (payment_type_key);
CREATE INDEX ON dw.fact_order_items (seller_key);
CREATE INDEX ON dw.fact_order_items (product_key);
CREATE INDEX ON dw.fact_order_items (date_key);

ANALYZE;
