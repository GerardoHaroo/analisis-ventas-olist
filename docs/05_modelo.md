# 05 · Modelo dimensional

El esquema `dw` se construye desde `clean` con un esquema en estrella: tres tablas de hechos que comparten dimensiones (`sql/dw/01_modelo.sql`). Las pruebas están en `tests/pruebas_modelo.sql`.

## Diagrama

```mermaid
erDiagram
    dim_date ||--o{ fact_orders : date_key
    dim_hour ||--o{ fact_orders : hour
    dim_customer ||--o{ fact_orders : customer_key
    dim_order_status ||--o{ fact_orders : status_key
    fact_orders ||--o{ fact_payments : order_key
    fact_orders ||--o{ fact_order_items : order_key
    dim_payment_type ||--o{ fact_payments : payment_type_key
    dim_seller ||--o{ fact_order_items : seller_key
    dim_product ||--o{ fact_order_items : product_key

    fact_orders {
        int order_key PK
        text order_id
        int date_key FK
        int hour FK
        int customer_key FK
        int status_key FK
        int items_qty
        numeric items_value
        numeric freight_value
        numeric payment_total
        numeric review_score
        int delivery_days
        boolean is_late
    }
    fact_payments {
        int order_key PK
        int payment_seq PK
        int date_key FK
        int hour FK
        int customer_key FK
        int status_key FK
        int payment_type_key FK
        int installments
        numeric payment_value
    }
    fact_order_items {
        int order_key PK
        int item_seq PK
        int date_key FK
        int hour FK
        int customer_key FK
        int status_key FK
        int seller_key FK
        int product_key FK
        numeric price
        numeric freight_value
        numeric allocated_payment
    }
    dim_date {
        int date_key PK
        date date
        text year_month
        int iso_dow
        text day_name
        boolean is_weekend
        boolean in_regular_window
    }
    dim_hour {
        int hour PK
        text day_part
    }
    dim_customer {
        int customer_key PK
        text customer_id
        text customer_unique_id
        text city
        text state
        numeric lat
        numeric lng
    }
    dim_seller {
        int seller_key PK
        text seller_id
        text city
        text state
        numeric lat
        numeric lng
    }
    dim_product {
        int product_key PK
        text product_id
        text category_en
    }
    dim_payment_type {
        int payment_type_key PK
        text payment_type
        boolean is_card
    }
    dim_order_status {
        int status_key PK
        text status
        boolean is_failed
    }
```

## Tablas de hechos

| Tabla | Grano (una fila por) | Filas | Para qué sirve |
|---|---|---|---|
| `fact_orders` | pedido | 99,441 | Conteo de pedidos, cancelaciones, entregas y reseñas |
| `fact_payments` | pago | 103,877 | Transacciones y TPV; medios de pago y cuotas (P1, P2, P3) |
| `fact_order_items` | ítem vendido | 112,650 | TPV por comercio, estado y categoría (P4, P5) |

## Dimensiones

| Tabla | Filas | Notas |
|---|---|---|
| `dim_date` | 774 | Un día por fila, del primer al último día de compra; incluye `in_regular_window` |
| `dim_hour` | 24 | Hora del día y franja (madrugada, mañana, tarde, noche) |
| `dim_customer` | 99,441 | Un registro por `customer_id`; `customer_unique_id` identifica a la persona |
| `dim_seller` | 3,095 | Comercios, con estado y coordenadas |
| `dim_product` | 32,951 | Categoría en portugués e inglés y medidas |
| `dim_payment_type` | 4 | `is_card` agrupa crédito y débito |
| `dim_order_status` | 8 | `is_failed` marca `canceled` y `unavailable` (proxy de fallo) |

Las llaves de cliente, comercio y producto son enteros generados; el id original se conserva en cada dimensión.

## Decisiones

| Decisión | Motivo |
|---|---|
| Tres hechos en lugar de uno | Un pedido tiene varios pagos y varios ítems; mezclarlos en una tabla duplica los montos |
| Fecha y hora separadas (`dim_date`, `dim_hour`) | El mapa de calor hora × día no necesita una dimensión de tiempo de un millón de filas |
| `allocated_payment` en `fact_order_items` | Los pagos no traen comercio. El pago del pedido se reparte entre sus ítems según su peso en precio + flete, para ver el TPV por comercio |
| Los pedidos sin ítems quedan solo en `fact_orders` | No tienen comercio; sirven para tasas de cancelación globales, pero no se pueden atribuir a un comercio |
| Hora y fecha en la hora original del dato | No se aplica conversión de zona horaria; se asume hora local de Brasil |
| Cada hecho trae sus propias llaves de dimensión | Cada tabla se puede usar sola; `order_key` solo enlaza con el pedido. En una herramienta de BI los hechos se relacionan a través de las dimensiones, no entre sí, para evitar rutas ambiguas |
| `is_late` compara por día | La fecha estimada no trae hora; una entrega el mismo día estimado no cuenta como tarde |

## Cuál tabla usar

| Medida | Tabla |
|---|---|
| TPV y ticket promedio | `fact_payments`, solo pedidos con `is_failed = false` |
| Pedidos y tasa de cancelación | `fact_orders` (`is_failed`) |
| TPV por comercio, estado o categoría | `fact_order_items` (`allocated_payment`), solo pedidos con `is_failed = false` |
| Ventas sin flete | `fact_order_items` (`price`) |

## Pruebas

16 pruebas, todas en `OK`: conteos contra `clean`, sumas de TPV, precio y flete, pagos asignados a ítems (la diferencia es de 1.06 BRL por redondeo), llaves, fechas sin huecos, entregas tardías y nombres de mes y día.

## Construir y probar

```powershell
Get-Content sql\dw\01_modelo.sql -Raw | docker compose exec -T db psql -U olist -d olist -v ON_ERROR_STOP=1
Get-Content tests\pruebas_modelo.sql -Raw | docker compose exec -T db psql -U olist -d olist
```
