/* Carga base de fact_reclutamiento desde dimensiones (Mes x Área x Puesto) */
WITH params AS (
  SELECT DATE '2025-01-01' AS desde, DATE '2025-12-31' AS hasta
),
meses AS (
  SELECT DISTINCT dt.sk_tiempo
  FROM dim_tiempo dt
  JOIN params p ON dt.fecha BETWEEN p.desde AND p.hasta
)
INSERT INTO fact_reclutamiento (
  sk_tiempo, sk_area, sk_puesto,
  m_cumpl_premo_pct,
  m_desv_dotacion_pct,
  m_tasa_rotacion_pct,
  m_tasa_aceptacion_cartas,
  kpi_cartas_emitidas_72d,
  kpi_egresos_72d,
  kpi_tiempo_prom_cobertura,
  m_cargos_cubiertos_72d,
  m_tiempo_promedio_cobertura_dias
)
SELECT
  m.sk_tiempo,
  da.sk_area,
  dp.sk_puesto,
  NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL
FROM meses m
CROSS JOIN (
  SELECT a.sk_area, a.area_nk
  FROM dim_area a
  WHERE a.is_current = TRUE
) da
JOIN dim_puesto dp
  ON dp.area_nk = da.area_nk
 AND dp.is_current = TRUE
ON CONFLICT (sk_tiempo, sk_area, sk_puesto) DO NOTHING;
