# Análisis de pagos de un marketplace (Olist, Brasil)

**Presentación de hallazgos (EN + ES):** [ver PDF](presentacion/olist_analisis_pagos.pdf) · [versión HTML](presentacion/index.html)

[![Portada de la presentación](presentacion/portada.png)](presentacion/olist_analisis_pagos.pdf)

Análisis de punta a punta de alrededor de 100 mil pedidos del marketplace Olist (2016-2018) con enfoque de **pagos/fintech**: cada pago es una transacción y cada vendedor, un comercio. El objetivo es responder preguntas de las áreas de Pagos, Riesgo y Gestión de Comercios y convertir las respuestas en recomendaciones.

**Stack:** Docker · PostgreSQL 16 · SQL (CTE, funciones de ventana, modelo dimensional) · Python · Power BI (PBIP)

![Resumen del dashboard](dashboard/capturas/01_resumen.png)

## Resultados clave

| Indicador | Valor |
|---|---|
| TPV (sin pedidos fallidos) | 15.74 M BRL en 102,567 transacciones |
| Crecimiento ene-ago 2018 vs. 2017 | TPV +140 %, transacciones +132 %, ticket +3.6 % |
| Tarjeta de crédito | 78.5 % del TPV; 66.9 % de sus pagos a cuotas |
| Concentración | 20 % de los comercios = 81.9 % del TPV (HHI 35) |
| Comercios en alerta de cancelación | 11 comercios = 8.8 % de los pedidos fallidos atribuibles |

1. **El crecimiento viene del volumen, no del ticket**, y el TPV se estanca en ~1.1 M BRL al mes desde marzo de 2018.
2. **Las cuotas sostienen el ticket:** pasa de 95.78 BRL a 1 cuota a 411.25 BRL a 10 cuotas; los plazos de 7+ cuotas son el 32.4 % del TPV de tarjeta.
3. **La demanda tiene picos predecibles:** de 11:00 a 17:59 ocurre el 45.1 % de las transacciones y el viernes negro multiplica por 7 el volumen diario.
4. **El TPV es amplio pero desigual:** 134 comercios hacen la mitad del TPV, aunque ninguno pesa más del 1.6 %.
5. **El riesgo está acotado:** los vouchers de monto atípico fallan en el 14.1 % de los casos frente al 2.5 % del resto.

Detalle, fuentes de cada cifra y recomendaciones por prioridad: [`docs/08_insights.md`](docs/08_insights.md).

## Preguntas de negocio

| # | Pregunta | Área |
|---|---|---|
| P1 | ¿Cómo evolucionan el volumen, el TPV y el ticket por mes? | Dirección de Pagos |
| P2 | ¿Cuál es la mezcla de medios de pago y cómo influyen las cuotas? | Pagos / Finanzas |
| P3 | ¿Cuáles son las horas y días pico? | Operaciones / Riesgo |
| P4 | ¿Qué tan concentrado está el TPV en comercios y estados? | Gestión de Comercios |
| P5 | ¿Dónde hay anomalías: montos atípicos, cancelaciones altas, picos? | Riesgo / Fraude |

KPIs, definiciones e hipótesis: [`docs/01_negocio.md`](docs/01_negocio.md).

## Recomendaciones principales

| Prioridad | Recomendación | Área |
|---|---|---|
| 1 | Revisión manual de los 11 comercios en alerta y regla recalculada cada mes | Riesgo |
| 2 | Regla de revisión para vouchers de más de 265.82 BRL | Riesgo |
| 3 | Capacidad para 7× el volumen diario en la semana del viernes negro | Operaciones |
| 4 | Programa de comercios clave para los 134 que hacen la mitad del TPV | Gestión de Comercios |
| 5 | Política de cuotas según su costo de financiamiento | Pagos / Finanzas |

## Proceso

```mermaid
flowchart LR
    A[9 CSV de Kaggle] --> B[raw<br>texto tal cual]
    B --> C[clean<br>tipos y limpieza]
    C --> D[dw<br>modelo estrella]
    D --> E[analysis<br>12 vistas P1-P5]
    E --> F[resultados/*.csv]
    F --> G[Power BI<br>5 páginas]
```

| Fase | Qué se hizo | Documento |
|---|---|---|
| Negocio | 5 preguntas, KPIs e hipótesis | [`01_negocio.md`](docs/01_negocio.md) |
| Datos | Fuente, diccionario, relaciones y perfilado | [`02_datos.md`](docs/02_datos.md) |
| Preparación | Carga reproducible en PostgreSQL con Docker (`COPY`) | [`03_preparacion_datos.md`](docs/03_preparacion_datos.md) |
| Limpieza y calidad | Esquema `clean` y 42 pruebas de calidad | [`04_calidad.md`](docs/04_calidad.md) |
| Modelo | Esquema estrella: 3 hechos y 7 dimensiones, 16 pruebas | [`05_modelo.md`](docs/05_modelo.md) |
| Análisis | 12 vistas SQL comentadas, 18 pruebas de cuadre | [`06_analisis.md`](docs/06_analisis.md) |
| Dashboard | Power BI de 5 páginas, cifras cuadradas con SQL | [`07_dashboard.md`](docs/07_dashboard.md) |
| Insights | Hallazgos, recomendaciones y limitaciones | [`08_insights.md`](docs/08_insights.md) |

## Dashboard

Cinco páginas: resumen, medios de pago y cuotas, horas y días, comercios y anomalías. Versión en PDF: [`dashboard/capturas/dashboard_olist_pagos.pdf`](dashboard/capturas/dashboard_olist_pagos.pdf).

| | |
|---|---|
| ![Medios de pago y cuotas](dashboard/capturas/02_medios_pago_cuotas.png) | ![Horas y días](dashboard/capturas/03_horas_dias.png) |
| ![Comercios](dashboard/capturas/04_comercios.png) | ![Anomalías](dashboard/capturas/05_anomalias.png) |

## Reproducir

Requisitos: Docker Desktop, Python 3 y los CSV del dataset extraídos en `data/raw/` ([Kaggle](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)).

```powershell
Copy-Item .env.example .env
docker compose up -d --wait
Get-Content sql\dw\01_modelo.sql -Raw | docker compose exec -T db psql -U olist -d olist -v ON_ERROR_STOP=1
python -I src/exportar_analisis.py
```

El primer comando de Docker carga `raw` y construye `clean`; después se crea el modelo `dw` y el script genera las vistas y los CSV de `resultados/`. Las pruebas están en `tests/` y se ejecutan igual que el modelo. Para el dashboard, ver [`docs/07_dashboard.md`](docs/07_dashboard.md).

## Estructura

```
docs/         documentación por fase
sql/staging/  esquema raw, carga y limpieza
sql/dw/       modelo dimensional
sql/analysis/ vistas de análisis (P1-P5)
src/          perfilado y exportación a CSV
tests/        pruebas de conteo, calidad, modelo y análisis
resultados/   CSV exportados
dashboard/    proyecto de Power BI y capturas
presentacion/ hallazgos y recomendaciones en PDF y HTML (EN + ES)
```

## Limitaciones

- Olist no trae rechazos de tarjeta ni contracargos: las cancelaciones se usan como proxy de riesgo.
- No hay costos de procesamiento ni de financiamiento.
- Las tendencias usan solo ene-2017 a ago-2018, los meses con datos completos.

## Datos y licencia

*Brazilian E-Commerce Public Dataset by Olist* (Kaggle), licencia [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/). Los CSV de origen no se incluyen en el repositorio; `resultados/` tiene agregados y, en `p5_montos_atipicos.csv`, el detalle de los pagos atípicos con sus identificadores ya anonimizados en el dataset.
