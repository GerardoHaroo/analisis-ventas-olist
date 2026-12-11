-- P4 · Indicadores de concentración del TPV en comercios (una fila).
-- HHI en escala 0-10,000 (suma de participaciones al cuadrado, en %). Menos de 1,500 = mercado no concentrado.
CREATE VIEW analysis.p4_resumen_concentracion AS
SELECT count(*)                                                       AS sellers,
       sum(tpv)                                                       AS tpv,
       max(cum_tpv_pct) FILTER (WHERE tpv_rank <= 10)                 AS top10_sellers_tpv_pct,
       max(cum_tpv_pct) FILTER (WHERE seller_percentile <= 1)         AS top1pct_sellers_tpv_pct,
       max(cum_tpv_pct) FILTER (WHERE seller_percentile <= 10)        AS top10pct_sellers_tpv_pct,
       max(cum_tpv_pct) FILTER (WHERE seller_percentile <= 20)        AS top20pct_sellers_tpv_pct,
       min(tpv_rank) FILTER (WHERE cum_tpv_pct >= 50)                 AS sellers_for_50pct_tpv,
       min(tpv_rank) FILTER (WHERE cum_tpv_pct >= 80)                 AS sellers_for_80pct_tpv,
       round(sum(tpv_pct ^ 2))                                        AS hhi
FROM analysis.p4_comercios;
