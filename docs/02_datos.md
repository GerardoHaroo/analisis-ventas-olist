# 02 · Datos

## Fuente

Dataset público *Brazilian E-Commerce Public Dataset by Olist* (Kaggle): https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce

Licencia: [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/) (atribución, uso no comercial).

Pedidos reales de un marketplace brasileño, anonimizados. Cobertura: 2016-09 a 2018-10. Los archivos se descargan a `data/raw/` (no se versiona). Perfilado reproducible con `python -I src/perfilado.py data/raw`.

## Tablas

| Archivo | Filas | Grano | Uso en el proyecto |
|---|---|---|---|
| `olist_orders_dataset` | 99,441 | un pedido | estado y fechas |
| `olist_order_payments_dataset` | 103,886 | un pago por pedido (`order_id` + `payment_sequential`) | **transacciones** |
| `olist_order_items_dataset` | 112,650 | un artículo por pedido | vendedor, precio, flete |
| `olist_sellers_dataset` | 3,095 | un vendedor | **comercios** |
| `olist_customers_dataset` | 99,441 | un cliente por pedido (`customer_id`); 96,096 personas (`customer_unique_id`) | geografía del comprador |
| `olist_products_dataset` | 32,951 | un producto | categoría |
| `product_category_name_translation` | 71 | una categoría | traducción al inglés |
| `olist_order_reviews_dataset` | 99,224 | una reseña | satisfacción (secundaria) |
| `olist_geolocation_dataset` | 1,000,163 | un punto por prefijo postal | coordenadas (secundaria) |

## Relaciones

- `orders.order_id` → `order_payments.order_id` (1 a N), `order_items.order_id` (1 a N), `order_reviews.order_id` (1 a N)
- `orders.customer_id` → `customers.customer_id` (1 a 1)
- `order_items.seller_id` → `sellers.seller_id`; `order_items.product_id` → `products.product_id`
- `products.product_category_name` → `product_category_name_translation`
- Prefijos postales (`*_zip_code_prefix`) enlazan clientes y vendedores con `geolocation`.

## Diccionario de las tablas principales

### orders
| Columna | Descripción |
|---|---|
| order_id | Identificador del pedido |
| customer_id | Cliente del pedido |
| order_status | Estado (8 valores, ver perfilado) |
| order_purchase_timestamp | Fecha y hora de compra |
| order_approved_at | Aprobación del pago |
| order_delivered_carrier_date | Entrega al transportista |
| order_delivered_customer_date | Entrega al cliente |
| order_estimated_delivery_date | Entrega estimada |

### order_payments
| Columna | Descripción |
|---|---|
| order_id | Pedido |
| payment_sequential | Orden del pago cuando un pedido se paga con varios medios |
| payment_type | `credit_card`, `boleto`, `voucher`, `debit_card`, `not_defined` |
| payment_installments | Número de cuotas |
| payment_value | Monto pagado (BRL) |

### order_items
| Columna | Descripción |
|---|---|
| order_id, order_item_id | Pedido y número de artículo |
| product_id, seller_id | Producto y vendedor |
| shipping_limit_date | Fecha límite de envío del vendedor |
| price | Precio del artículo (BRL) |
| freight_value | Flete (BRL) |

### sellers / customers
`seller_id` o `customer_id`, `customer_unique_id`, prefijo postal, ciudad y estado.

## Perfilado

| Tabla | Nulos relevantes |
|---|---|
| orders | `order_approved_at` 160; `order_delivered_carrier_date` 1,783; `order_delivered_customer_date` 2,965 |
| products | categoría y descripciones 610; medidas y peso 2 |
| order_reviews | título 87,656; comentario 58,247 |
| resto | sin nulos |

**order_status:** delivered 96,478 · shipped 1,107 · canceled 625 · unavailable 609 · invoiced 314 · processing 301 · created 5 · approved 2.

**payment_type:** credit_card 76,795 · boleto 19,784 · voucher 5,775 · debit_card 1,529 · not_defined 3.

**payment_installments:** 1 cuota 52,546 pagos; 2 a 10 cuotas concentran la mayoría del resto; máximo 24.

**Cobertura mensual:** de 2016-09 a 2016-12 hay muy pocos pedidos (4, 324 y 1 en septiembre, octubre y diciembre; sin pedidos en noviembre). El volumen regular va de 2017-01 a 2018-08 (6,512 pedidos en 2018-08); 2018-09 tiene 16 y 2018-10, 4.

## Hallazgos de calidad

| Hallazgo | Detalle |
|---|---|
| Pagos con monto 0 | 9 pagos: 6 `voucher` y 3 `not_defined` |
| `not_defined` | 3 pagos, todos de monto 0 |
| Cuotas = 0 | 2 pagos con tarjeta de crédito (58.69 y 129.94) |
| Pedido sin pago | 1 pedido (`delivered`) sin registro en `order_payments` |
| Pagos huérfanos | 0 |
| Fechas atípicas | 4 `shipping_limit_date` posteriores a 2018 (máximo 2020-04) |
| Cobertura irregular | 2016 y los últimos meses de 2018 tienen muy pocos pedidos |
| Geolocalización | 261,831 filas duplicadas exactas; 42 puntos fuera de Brasil |
| Códigos postales | Prefijos de 5 dígitos que pierden ceros a la izquierda si se leen como número: tratarlos como texto |
| Archivo de traducción | Trae marca BOM al inicio (afecta el nombre de la primera columna) |
| Ortografía | `product_name_lenght` y `product_description_lenght` vienen con error en el origen |

## Límites para el análisis

- No hay rechazos ni contracargos; el proxy de transacciones fallidas son los pedidos `canceled` y `unavailable`.
- No hay marca de dispositivo, canal ni comercio de cobro: el vendedor se toma como comercio.
- Un pedido con varios medios de pago tiene varias filas en `order_payments`; se evita doble conteo al medir pedidos.
