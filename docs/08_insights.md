# 08 · Insights y recomendaciones

Conclusiones del análisis (`docs/06_analisis.md`) para las áreas de Pagos, Riesgo y Gestión de Comercios. Cada cifra indica de qué vista sale (`sql/analysis/`, exportada a `resultados/<vista>.csv`). Montos en BRL; TPV sin pedidos fallidos.

## Resumen

1. **El crecimiento viene del volumen, no del ticket.** El TPV de ene-ago 2018 crece 140 % frente a 2017, pero el ticket solo sube de 149.37 a 154.81 BRL. Desde marzo de 2018 el TPV se estanca en torno a 1.1 M BRL al mes.
2. **La tarjeta de crédito a cuotas sostiene el negocio.** Tiene el 78.5 % del TPV, y dos de cada tres pagos con tarjeta usan más de una cuota.
3. **La demanda tiene picos predecibles.** Las cuatro horas más activas (11, 13, 14 y 16 h) suman el 26.5 % de las transacciones, y el viernes negro multiplica por 7 el volumen diario.
4. **El TPV es amplio pero desigual.** El 20 % de los comercios hace el 81.9 % del TPV, aunque ninguno pesa más del 1.6 %.
5. **El riesgo está acotado y es fácil de vigilar.** 11 comercios explican el 8.8 % de los pedidos fallidos atribuibles, y los vouchers de monto atípico fallan 5.6 veces más que el resto.

## Hallazgos y recomendaciones

### 1 · Crecimiento por volumen y meseta en 2018 (P1)

**Hallazgo.** Ene-ago 2018 frente al mismo periodo de 2017: TPV +140 % y transacciones +132 %; el ticket por transacción pasa de 149.37 a 154.81 BRL. De marzo a agosto de 2018 el TPV mensual se mueve entre 0.997 y 1.156 M BRL, sin tendencia al alza.
*Fuente:* `p1_tpv_mensual` (`tpv`, `transactions`, `avg_ticket_transaction`, `tpv_mom_pct`).

**Por qué importa.** Si la captación de compradores y comercios se frena, el TPV se frena con ella: el ticket casi no aporta.

**Recomendación (Dirección de Pagos).** Fijar las metas de 2018-2019 sobre volumen (comercios y compradores activos) y vigilar el crecimiento mensual del TPV como alerta temprana de la meseta. Para crecer por ticket, usar la palanca de las cuotas (hallazgo 2).

### 2 · Cuotas: motor del ticket (P2)

**Hallazgo.** La tarjeta de crédito tiene el 74.0 % de las transacciones y el 78.5 % del TPV, con una mezcla estable (79.2 % del TPV en ene-2017 y 79.3 % en ago-2018). El 66.9 % de sus pagos usa más de una cuota y suma el 80.5 % de su TPV. El ticket sube con el plazo: 95.78 BRL a 1 cuota, 180.86 a 4-6 y 411.25 a 10 cuotas. Los pagos a 7 o más cuotas son el 15.9 % de las transacciones con tarjeta y el 32.4 % de su TPV.
*Fuente:* `p2_medios_pago` (`tpv_pct`, `installments_gt1_pct`), `p2_cuotas` (`avg_ticket`, `transactions_pct`, `tpv_pct`), `p2_medios_pago_mensual` (`tpv_share_pct`).

**Por qué importa.** Las cuotas elevan el ticket, pero el costo de financiarlas lo absorbe alguien (comercio o plataforma). Un tercio del TPV de tarjeta depende de plazos largos.

**Recomendación (Pagos / Finanzas).** Calcular el costo de financiamiento por plazo y compararlo con el ticket adicional que genera; con eso, definir hasta qué plazo ofrecer cuotas sin intereses y a partir de cuál trasladar el costo. Probar las cuotas sin intereses en categorías de ticket alto, donde más suben el monto.

### 3 · Picos de hora, día y temporada (P3, P5)

**Hallazgo.** Lunes a miércoles concentran el 48.0 % de las transacciones; la tarde, el 44.3 %. De 11:00 a 17:59 ocurre el 45.1 %. La hora pico (16 h, 6.7 % del total) tiene 36 veces más transacciones que la más baja (5 h). El viernes negro (24-nov-2017) registra 1,204 transacciones y 178,450 BRL en un día (15.2 % del TPV de noviembre), 7 veces el promedio de los 28 días previos (z = 23.7); el 16 y el 23 de noviembre también salen como picos.
*Fuente:* `p3_hora_dia` (`transactions` por `iso_dow`, `hour`, `day_part`), `p5_picos_diarios` (`transactions`, `tpv`, `z_score`, `spike`), `p1_tpv_mensual` (`tpv`).

**Por qué importa.** La capacidad de procesamiento y el monitoreo de fraude deben aguantar el pico, no el promedio. Un día como el viernes negro puede superar en 7 veces la carga normal.

**Recomendación (Operaciones / Riesgo).** Dimensionar la infraestructura para al menos 7 veces el volumen diario promedio en la semana del viernes negro y reforzar el monitoreo de 11 a 18 h de lunes a miércoles. Programar mantenimientos y despliegues de madrugada (menos del 5 % de las transacciones). Medir los días contra el promedio de 28 días con `z_score` para detectar picos y caídas (como el 21-jun-2017, z = −3.1).

### 4 · Concentración de comercios y regiones (P4)

**Hallazgo.** 3,053 comercios con ventas: el 10 % superior hace el 66.6 % del TPV y el 20 % superior, el 81.9 %; 134 comercios alcanzan la mitad del TPV y 558, el 80 %. Ninguno pesa más del 1.6 % y el HHI es 35 (no concentrado). Por estado del comercio, São Paulo tiene el 64.6 % del TPV, y con Paraná y Minas Gerais, el 81.5 %; por estado del comprador, São Paulo baja a 37.4 %.
*Fuente:* `p4_resumen_concentracion` (`top10pct_sellers_tpv_pct`, `top20pct_sellers_tpv_pct`, `sellers_for_50pct_tpv`, `sellers_for_80pct_tpv`, `hhi`), `p4_comercios` (`tpv_pct`, `cum_tpv_pct`), `p4_estados` (`seller_tpv_pct`, `customer_tpv_pct`).

**Por qué importa.** Perder un comercio grande no pone en riesgo el TPV, pero perder varios del grupo de 134 sí. La oferta depende de São Paulo, mientras la demanda está más repartida por el país.

**Recomendación (Gestión de Comercios).** Crear un programa de comercios clave para los 134 que hacen la mitad del TPV (seguimiento de su TPV mensual y atención prioritaria). Captar comercios fuera de São Paulo, sobre todo en los estados donde la participación de compradores supera a la de comercios, para acercar la oferta a la demanda.

### 5 · Riesgo: cancelaciones y montos atípicos (P5)

**Hallazgo.** La tasa base de cancelación por comercio es 0.47 %. Con la regla de al menos 20 pedidos, 3 fallidos y z > 3, quedan 11 comercios en alerta: tienen 1,080 pedidos pero 41 de los 468 pedidos fallidos atribuibles (8.8 %), con tasas de 2.0 % a 20.0 %. Su TPV es 1.34 % del total y el mayor de ellos ocupa el puesto 38. En montos, 4,010 pagos (3.9 %) superan Q3 + 3·IQR de su medio. En vouchers, los atípicos fallan en el 14.1 % de los casos frente al 2.5 % del resto; en tarjeta de crédito, 2.2 % frente a 1.1 %.
*Fuente:* `p5_cancelacion_comercios` (`failed_orders`, `failed_rate_pct`, `z_score`, `is_alert`), `p4_comercios` (`tpv`, `tpv_rank`), `p5_umbrales_monto` (`threshold`, `outliers_pct`, `outliers_failed_pct`, `others_failed_pct`), `p5_montos_atipicos`.

**Por qué importa.** Un grupo pequeño de comercios genera una parte desproporcionada de las cancelaciones, y revisarlos cuesta poco frente al TPV que mueven. El voucher de monto alto es la señal de riesgo más fuerte del conjunto.

**Recomendación (Riesgo / Fraude).** Poner en revisión manual a los 11 comercios en alerta y recalcular la regla cada mes. Añadir una regla de revisión a vouchers por encima de 265.82 BRL (su umbral) y, para tarjeta de crédito, por encima de 538.21 BRL. Medir la regla con su tasa de aciertos (fallidos detectados ÷ alertas) antes de bloquear pagos.

## Recomendaciones por prioridad

| Prioridad | Recomendación | Área | Impacto | Esfuerzo |
|---|---|---|---|---|
| 1 | Revisión manual de los 11 comercios en alerta y regla mensual | Riesgo | 8.8 % de los fallidos atribuibles | Bajo |
| 2 | Regla de revisión para vouchers > 265.82 BRL | Riesgo | Pagos con 14.1 % de fallo | Bajo |
| 3 | Capacidad para 7× el volumen diario en el viernes negro | Operaciones | Día con 15.2 % del TPV del mes | Medio |
| 4 | Programa de comercios clave (134 comercios) | Gestión de Comercios | 50 % del TPV | Medio |
| 5 | Política de cuotas según costo de financiamiento | Pagos / Finanzas | 32.4 % del TPV de tarjeta en 7+ cuotas | Medio |
| 6 | Captación de comercios fuera de São Paulo | Gestión de Comercios | Reduce dependencia de un estado con 64.6 % del TPV | Alto |

## Limitaciones

- Olist no trae rechazos de tarjeta ni contracargos: las cancelaciones son solo un proxy de riesgo.
- No hay costos de procesamiento ni de financiamiento: las recomendaciones de cuotas piden calcularlos primero.
- Los pedidos `unavailable` no tienen ítems y no se atribuyen a ningún comercio.
- Los datos cubren de sep-2016 a oct-2018; las tendencias usan solo ene-2017 a ago-2018.
