# 06 · Análisis SQL

Cada pregunta de negocio (`docs/01_negocio.md`) se responde con una o más vistas del esquema `analysis`, construidas sobre el modelo `dw`. Cada vista está comentada en su archivo de `sql/analysis/` y se exporta a `resultados/<vista>.csv`.

## Ejecutar

Con el contenedor arriba y el esquema `dw` construido:

```powershell
python -I src/exportar_analisis.py
Get-Content tests\pruebas_analisis.sql -Raw | docker compose exec -T db psql -U olist -d olist
```

El script crea las vistas y escribe los CSV. Las 18 pruebas comprueban que cada vista cuadra con `dw` (TPV, transacciones, pedidos, días y comercios).

## Vistas

| Pregunta | Vista / CSV | Grano |
|---|---|---|
| P1 | `p1_tpv_mensual` | mes |
| P2 | `p2_medios_pago` | medio de pago |
| P2 | `p2_cuotas` | grupo de cuotas (tarjeta de crédito) |
| P2 | `p2_medios_pago_mensual` | mes × medio de pago |
| P3 | `p3_hora_dia` | día de la semana × hora × medio de pago |
| P4 | `p4_comercios` | comercio, con ranking y Pareto |
| P4 | `p4_estados` | estado (del comercio y del comprador) |
| P4 | `p4_resumen_concentracion` | una fila |
| P5 | `p5_umbrales_monto` | medio de pago |
| P5 | `p5_montos_atipicos` | pago atípico |
| P5 | `p5_cancelacion_comercios` | comercio |
| P5 | `p5_picos_diarios` | día |

## Reglas comunes

- **TPV**: pagos de pedidos no fallidos (se excluyen `canceled` y `unavailable`). Total: **15,739,137.01 BRL** en 102,567 transacciones.
- **Transacción**: un pago (`fact_payments`). Un pedido con dos vouchers cuenta como dos transacciones.
- **TPV por comercio**: `allocated_payment` de `fact_order_items`. Suma 15,738,223.01 BRL; la diferencia con el total son 8 pedidos válidos sin ítems (915.06 BRL), menos 1.06 BRL de redondeo.
- **Tendencias**: solo meses de `in_regular_window` (ene-2017 a ago-2018). Los meses de los extremos se muestran, pero sin crecimiento.
- Montos en reales brasileños (BRL), hora tal como viene en el dato.

## Resultados

### P1 · Volumen y TPV
- Ticket promedio: **153.45 BRL** por transacción y 160.26 BRL por pedido. Tasa de pedidos fallidos: 1.24 %.
- Enero-agosto de 2018 frente al mismo periodo de 2017: TPV **+140 %** (8.59 M vs 3.58 M BRL) y transacciones +132 %. El crecimiento viene sobre todo del volumen; el ticket solo pasa de 149.37 a 154.81 BRL.
- El mes más alto es noviembre de 2017 (1.17 M BRL, +53 % sobre octubre). Desde marzo de 2018 el TPV se estabiliza entre 0.98 y 1.16 M BRL al mes.

### P2 · Medios de pago y cuotas
| Medio | Transacciones | TPV | Ticket | Cuotas promedio |
|---|---|---|---|---|
| credit_card | 74.0 % | 78.5 % | 162.70 | 3.51 |
| boleto | 19.1 % | 18.0 % | 144.67 | 1 |
| voucher | 5.5 % | 2.2 % | 62.40 | 1 |
| debit_card | 1.5 % | 1.4 % | 140.12 | 1 |

- La mezcla casi no cambia en el tiempo: la tarjeta de crédito tiene 79.2 % del TPV en enero de 2017 y 79.3 % en agosto de 2018.
- El 66.9 % de los pagos con tarjeta de crédito usa más de una cuota, y esos pagos suman el 80.5 % de su TPV.
- El ticket sube con el plazo: 95.78 BRL a 1 cuota, 180.86 BRL a 4-6 y 411.25 BRL a 10 cuotas.

### P3 · Horas y días pico
- Lunes, martes y miércoles concentran el 47.9 % de las transacciones; sábado (11.0 %) y domingo (12.0 %) son los días más bajos.
- Por franja: tarde 44.3 %, noche 28.6 %, mañana 22.3 % y madrugada 4.8 %. Las horas con más transacciones son 16, 11 y 14 h.
- Por medio de pago, boleto tiene su pico a las 11 h; las tarjetas, a las 16 h; el voucher, a las 22 h.

### P4 · Concentración de comercios
- 3,053 comercios con ventas válidas. El 10 % superior concentra el **66.6 %** del TPV y el 20 % superior, el **81.9 %** (regla 80/20).
- Aun así, ningún comercio domina: el mayor tiene 1.6 % del TPV, los 10 primeros suman 12.9 % y el índice HHI es 35 (muy por debajo de 1,500, el límite de un mercado concentrado). Hacen falta 134 comercios para llegar al 50 % del TPV.
- Por estado del comercio, São Paulo tiene el 64.6 % del TPV; con Paraná y Minas Gerais suman el 81.5 %. Por estado del comprador, São Paulo baja a 37.4 %.

### P5 · Anomalías
- **Montos atípicos** (pago > Q3 + 3·IQR de su medio de pago): 4,010 pagos (3.9 %) que suman cerca de una cuarta parte del monto de cada medio. El umbral de la tarjeta de crédito es 538.21 BRL; el mayor pago es de 13,664.08 BRL.
- En los vouchers atípicos, el 14.1 % de los pedidos falla, frente al 2.5 % del resto de vouchers. En los demás medios la diferencia es menor (tarjeta de crédito: 2.2 % frente a 1.1 %).
- **Cancelación por comercio**: la tasa base es 0.47 % (los pedidos `unavailable` no tienen ítems y no se atribuyen a un comercio). 11 comercios quedan en alerta (al menos 20 pedidos, 3 fallidos y z > 3); los dos primeros cancelan el 20.0 % y el 17.4 % de sus pedidos.
- **Picos diarios**: el viernes negro (24-nov-2017) tiene 1,204 transacciones, 7 veces el promedio de los 28 días anteriores (z = 23.7). Otros 4 días superan z = 3 y uno (21-jun-2017) queda por debajo de z = −3.

## Hipótesis

| Hipótesis | Resultado |
|---|---|
| H1 · La tarjeta de crédito domina el TPV y las cuotas elevan el ticket | Se confirma: 78.5 % del TPV; el ticket a 10 cuotas es 4.3 veces el de 1 cuota |
| H2 · Transacciones en tarde/noche y de lunes a miércoles | Se confirma: 72.9 % en tarde y noche; lunes a miércoles son los tres días más altos |
| H3 · Pocos comercios concentran la mayoría del TPV | Se confirma en parte: el 20 % de los comercios tiene el 81.9 % del TPV, pero ninguno pesa más del 1.6 % |
| H4 · Algunos comercios cancelan muy por encima de la media | Se confirma: 11 comercios en alerta, con tasas de 2.0 % a 20.0 % frente a 0.47 % |
