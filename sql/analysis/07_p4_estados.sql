-- P4 · TPV por estado, visto desde el comercio (dónde se vende) y desde el comprador (dónde se compra).
-- Solo pedidos no fallidos.
CREATE VIEW analysis.p4_estados AS
WITH sel AS (
    SELECT ds.state,
           count(DISTINCT ds.seller_key) AS sellers,
           sum(i.allocated_payment)      AS seller_tpv
    FROM dw.fact_order_items i
    JOIN dw.dim_seller ds USING (seller_key)
    JOIN dw.dim_order_status st USING (status_key)
    WHERE NOT st.is_failed
    GROUP BY ds.state
),
cus AS (
    SELECT dc.state,
           count(DISTINCT dc.customer_unique_id) AS customers,
           sum(p.payment_value)                  AS customer_tpv
    FROM dw.fact_payments p
    JOIN dw.dim_customer dc USING (customer_key)
    JOIN dw.dim_order_status st USING (status_key)
    WHERE NOT st.is_failed
    GROUP BY dc.state
)
SELECT state,
       coalesce(sel.sellers, 0)                                             AS sellers,
       coalesce(sel.seller_tpv, 0)::numeric(14,2)                           AS seller_tpv,
       round(100 * coalesce(sel.seller_tpv, 0) / sum(sel.seller_tpv) OVER (), 2) AS seller_tpv_pct,
       coalesce(cus.customers, 0)                                           AS customers,
       coalesce(cus.customer_tpv, 0)::numeric(14,2)                         AS customer_tpv,
       round(100 * coalesce(cus.customer_tpv, 0) / sum(cus.customer_tpv) OVER (), 2) AS customer_tpv_pct
FROM sel
FULL JOIN cus USING (state)
ORDER BY seller_tpv DESC, customer_tpv DESC;
