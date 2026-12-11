# 04 · Limpieza y calidad

`raw` se conserva intacto. La limpieza crea el esquema `clean` con tipos reales y las reglas de abajo (`sql/staging/03_limpieza.sql`). Se ejecuta sola junto con la carga; las pruebas están en `tests/pruebas_calidad.sql`.

## Reglas de limpieza

| Tabla | Regla | Efecto |
|---|---|---|
| Todas | Texto a tipos reales (`timestamp`, `int`, `numeric(12,2)`); vacíos a `NULL` | Se pueden filtrar y sumar |
| orders | Se conservan todos los estados; nueva columna `in_regular_window` (2017-01 a 2018-08) | 349 pedidos quedan marcados fuera de la ventana |
| order_payments | Se excluyen los pagos de monto 0 | 103,886 → 103,877 (6 `voucher` y 3 `not_defined`) |
| order_payments | Tarjeta de crédito con 0 cuotas pasa a 1 | 2 pagos |
| products | Columnas `*_lenght` renombradas a `*_length`; `category_en` con la traducción, o el nombre original si no hay traducción, o `unknown` sin categoría | 32,951 productos |
| geolocation | Se quitan los puntos fuera de Brasil y queda un registro por prefijo postal (promedio de coordenadas; ciudad y estado más frecuentes) | 1,000,163 → 19,010 filas |
| customers, sellers | Textos recortados; estado en mayúsculas; prefijo postal como texto | Sin cambio de filas |
| order_reviews | Sin cambios de filas; el grano es (`review_id`, `order_id`) | 99,224 |

## Casos que se conservan

| Caso | Cantidad | Por qué se conserva |
|---|---|---|
| Pedidos sin ítems (`unavailable`, `canceled` y otros) | 775 | Son el proxy de transacciones fallidas |
| Pedidos sin pago | 4 | 1 sin registro en el origen y 3 cuyos únicos pagos tenían monto 0 |
| Pedidos `delivered` sin fecha de entrega | 8 | Dato faltante en el origen; no se inventa |
| Pedidos `canceled` con fecha de entrega | 6 | Se respeta el origen |
| `review_id` repetido en pedidos distintos | 789 | Es una reseña asociada a varios pedidos |
| Prefijos postales de clientes sin coordenadas | 158 | No existen en `geolocation` |
| Pagos distintos de ítems + flete (diferencia > 1 BRL) | 1,022 | 772 corresponden a pedidos sin ítems; 232 pagan más que ítems + flete (casi todos en cuotas, posible interés); 17 pagan menos; 1 sin pago |

Al medir ventas hay que decidir qué base usar: ítems + flete o pagos.

## Pruebas

`tests/pruebas_calidad.sql` devuelve una fila por prueba con el valor esperado, el real y `OK` o `FALLA`. Hay 42 pruebas, todas en `OK`.

| Grupo | Qué revisa |
|---|---|
| volumen | Filas de cada tabla de `clean` |
| integridad | Llaves nulas o duplicadas y registros huérfanos entre tablas |
| dominio | Estados y medios de pago válidos, montos, cuotas, precios, fletes, scores 1-5, formato de prefijos y estados |
| consistencia | Fechas en orden lógico y coordenadas dentro de Brasil |
| conocido | Los casos de la tabla anterior, con su cantidad esperada |

Ejecutar:
```powershell
Get-Content tests\pruebas_calidad.sql -Raw | docker compose exec -T db psql -U olist -d olist
```
