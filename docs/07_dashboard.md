# 07 · Dashboard (Power BI)

El dashboard está en `dashboard/` como proyecto de Power BI (`.pbip`): el modelo (TMDL) y cada visual (PBIR) se guardan en texto y se pueden revisar en git. Lee los CSV de `resultados/`, así que se abre sin levantar la base de datos.

Versión en PDF: [`dashboard/capturas/dashboard_olist_pagos.pdf`](../dashboard/capturas/dashboard_olist_pagos.pdf).

## Abrir

1. Abrir `dashboard/olist_pagos.pbip` en Power BI Desktop.
2. *Transformar datos → Editar parámetros*: en `RutaResultados`, poner la ruta absoluta de `resultados\` (terminada en `\`).
3. *Actualizar*.

## Páginas

### 1 · Resumen (P1)
TPV, transacciones, ticket, tasa de fallidos y crecimiento ene-ago 2018 frente a 2017; TPV y crecimiento mensual en la ventana regular.

![Resumen](../dashboard/capturas/01_resumen.png)

### 2 · Medios de pago y cuotas (P2)
Participación de cada medio, mezcla mensual, ticket por número de cuotas y reparto del TPV de tarjeta de crédito por cuotas.

![Medios de pago y cuotas](../dashboard/capturas/02_medios_pago_cuotas.png)

### 3 · Horas y días (P3)
Mapa de calor día × hora, franjas del día y días de la semana. Se puede filtrar por medio de pago.

![Horas y días](../dashboard/capturas/03_horas_dias.png)

### 4 · Comercios (P4)
Curva de Pareto, los 10 comercios con más TPV y el TPV por estado del comercio frente al del comprador.

![Comercios](../dashboard/capturas/04_comercios.png)

### 5 · Anomalías (P5)
Umbrales de montos atípicos por medio de pago, comercios en alerta de cancelación y transacciones diarias frente al promedio de los 28 días previos.

![Anomalías](../dashboard/capturas/05_anomalias.png)

## Modelo

| Tabla | Origen | Uso |
|---|---|---|
| `p1_…` a `p5_…` | un CSV de `resultados/` cada una | hechos ya agregados por las vistas `analysis` |
| `dim_mes` | meses de `p1_tpv_mensual` | eje de tiempo, ventana regular, índice para el mes anterior |
| `dim_medio_pago` | fija | nombre en español y orden de los 4 medios |
| `dim_dia` | fija | días de la semana en español, ordenados de lunes a domingo |
| `p4_estados` | CSV | también filtra comercios y cancelaciones por estado |
| `_Medidas` | — | 55 medidas DAX, en una carpeta por página |

Al cargar, la función `CargarCsv` lee cada archivo con formato `en-US`, convierte `t`/`f` en lógicos y pasa las columnas `*_pct` a fracción (formato %).

Reglas de las medidas:
- Las proporciones se recalculan con `DIVIDE` sobre sumas; nunca se promedian porcentajes.
- `Crecimiento mensual TPV` compara solo meses de la ventana regular, igual que `tpv_mom_pct`.
- Las cifras de la tabla de una sola fila (`p4_resumen_concentracion`) se leen con `MAX`.

Las cifras del dashboard se comprobaron con una consulta DAX contra los resultados de SQL (TPV, transacciones, ticket, crecimiento, concentración y anomalías).

## Color

- Tema claro propio (`StaticResources/RegisteredResources/tema_coolors_claro.json`) con la paleta `#011627` · `#F71735` · `#FDFFFC` · `#FF9F1C` y el azul `#257de0`: fondo `#FDFFFC`, texto y títulos `#011627`.
- Cada medio de pago tiene siempre el mismo color: tarjeta de crédito azul, boleto rojo, voucher verde azulado (`#2a9d8f`) y tarjeta de débito naranja. Los pares vecinos pasan la prueba de separación para daltonismo; como el naranja tiene poco contraste sobre fondo claro, las barras llevan etiquetas de datos en gris por encima de cada barra.
- Cuando un gráfico compara dos series, se usan azul y rojo.
- El rojo de las tarjetas se reserva para «Comercios en alerta».
- El mapa de calor usa una sola escala: de casi blanco (menos transacciones) a azul (más transacciones).
