# Fase 1 · Entendimiento de negocio

## Contexto
Análisis con enfoque de **pagos/fintech** sobre el marketplace Olist (Brasil, ~100 mil pedidos 2016–2018). Se analizan los pedidos como **transacciones de pago**: cada pedido tiene uno o más pagos (`order_payments`), un comercio (`seller`), un comprador y una marca de tiempo. Áreas interesadas: Dirección de Pagos, Riesgo/Prevención de fraude, Gestión de Comercios.

> Limitación honesta: Olist no trae rechazos de tarjeta ni contracargos. Se usan solo proxies (pedidos cancelados/no disponibles).

## Preguntas de negocio

| # | Pregunta | Área | Decisión que habilita |
|---|---|---|---|
| P1 | ¿Cómo evolucionan el **volumen** (nº de transacciones) y el **TPV** (valor total procesado) y el monto promedio por mes? | Dirección de Pagos | Capacidad y metas de crecimiento |
| P2 | ¿Cuál es la **mezcla de medios de pago** (tarjeta, boleto, voucher, débito) y cómo cambia su monto y uso de cuotas (`installments`)? | Pagos / Finanzas | Costos de procesamiento y financiamiento a cuotas |
| P3 | ¿Cuáles son las **horas y días pico** de transacciones, y cómo varían por medio de pago? | Operaciones / Riesgo | Dimensionar infraestructura y reforzar monitoreo en picos |
| P4 | ¿Qué tan concentrado está el TPV en pocos **comercios** y estados? ¿Quiénes son los top por volumen y monto? | Gestión de Comercios | Riesgo de dependencia y programa de comercios clave |
| P5 | ¿Dónde hay **anomalías**: montos atípicos, comercios con tasa de cancelación alta, picos inusuales? | Riesgo / Fraude | Reglas de alerta y revisión manual |

## KPIs y definiciones
- **Transacción**: fila de `order_payments` (para volumen de pagos) y pedido (para conteo de pedidos); se documenta cuál se usa en cada gráfico.
- **TPV**: suma de `payment_value` de pedidos no fallidos (se excluyen `canceled` y `unavailable`).
- **Monto promedio (ticket)**: TPV / transacciones.
- **Tasa de cancelación** por comercio: pedidos `canceled`/`unavailable` ÷ pedidos totales (proxy de rechazo).
- **Hora pico**: hora local de `order_purchase_timestamp` con más transacciones (zona horaria de Brasil; se documenta el supuesto).
- **Anomalía de monto**: valor fuera de Q3 + 3·IQR por categoría/medio de pago (a definir).
- **Concentración**: % del TPV del top 10 % de comercios; curva de Pareto.

## Hipótesis iniciales
- H1: la tarjeta de crédito domina el TPV y las cuotas elevan el monto promedio.
- H2: las transacciones se concentran en horas de la tarde/noche y de lunes a miércoles.
- H3: pocos comercios concentran la mayoría del TPV.
- H4: algunos comercios tienen tasas de cancelación muy por encima de la media.

## Dashboard (Power BI) previsto
Resumen (TPV, transacciones, ticket, tendencia mensual) · Medios de pago y cuotas · Mapa de calor hora × día · Comercios y concentración · Alertas/anomalías.

## Fuera de alcance
Predicción de fraude (ML), contracargos y rechazos reales (no existen en los datos), texto de reseñas.
