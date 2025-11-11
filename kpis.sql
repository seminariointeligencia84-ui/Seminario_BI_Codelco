-- ============================
-- KPI RECLUTAMIENTO: CARGA A FACT
-- Grano: MES x AREA x PUESTO
-- ============================

-- >>> Parámetros de período (ajusta fechas):
WITH params AS (
  SELECT
    DATE '2025-01-01' AS desde,
    DATE '2025-12-31' AS hasta
),

-- >>> Calendario mensual del período
meses AS (
  SELECT DISTINCT
         dt.mes_inicio::date AS mes_inicio
  FROM   dim_tiempo dt, params p
  WHERE  dt.fecha BETWEEN p.desde AND p.hasta
),

-- >>> Dotación plan vs real por mes/área/puesto
dotacion AS (
  SELECT
    DATE_TRUNC('month', COALESCE(r.fecha_ref, p.fecha_ref))::date AS mes_inicio,
    COALESCE(r.area_nk, p.area_nk)   AS area_nk,
    COALESCE(r.puesto_nk, p.puesto_nk) AS puesto_nk,
    SUM(p.dotacion_plan) AS dot_plan,
    SUM(r.dotacion_real) AS dot_real
  FROM dim_dotacion_presupuestada p
  FULL JOIN dim_dotacion_real r
    ON r.area_nk = p.area_nk
   AND r.puesto_nk = p.puesto_nk
   AND DATE_TRUNC('month', r.fecha_ref) = DATE_TRUNC('month', p.fecha_ref)
  GROUP BY 1,2,3
),

kpi_dotacion AS (
  SELECT
    d.mes_inicio,
    d.area_nk,
    d.puesto_nk,
    d.dot_plan,
    d.dot_real,
    CASE WHEN NULLIF(d.dot_plan,0) IS NULL THEN NULL
         ELSE ROUND((d.dot_real::numeric / NULLIF(d.dot_plan,0)) * 100, 2)
    END AS m_cumpl_premo_pct,
    CASE WHEN NULLIF(d.dot_plan,0) IS NULL THEN NULL
         ELSE ROUND(((d.dot_real - d.dot_plan)::numeric / NULLIF(d.dot_plan,0)) * 100, 2)
    END AS m_desv_dotacion_pct
  FROM dotacion d
),

-- >>> Egresos por mes (para tasa de rotación y KPI 72d)
egresos_mes AS (
  SELECT
    DATE_TRUNC('month', e.fecha_egreso)::date AS mes_inicio,
    e.area_nk,
    e.puesto_nk,
    COUNT(*) AS egresos
  FROM dim_egreso e
  GROUP BY 1,2,3
),

-- >>> Tasa de rotación: egresos / dotación real promedio del mes * 100
kpi_rotacion AS (
  SELECT
    m.mes_inicio,
    COALESCE(e.area_nk, d.area_nk)   AS area_nk,
    COALESCE(e.puesto_nk, d.puesto_nk) AS puesto_nk,
    COALESCE(e.egresos,0) AS egresos,
    NULLIF(d.dot_real,0) AS dot_real_mes,
    CASE WHEN NULLIF(d.dot_real,0) IS NULL OR d.dot_real = 0 THEN NULL
         ELSE ROUND((e.egresos::numeric / d.dot_real) * 100, 2)
    END AS m_tasa_rotacion_pct
  FROM meses m
  LEFT JOIN egresos_mes e
    ON e.mes_inicio = m.mes_inicio
  LEFT JOIN kpi_dotacion d
    ON d.mes_inicio = m.mes_inicio
   AND d.area_nk   = e.area_nk
   AND d.puesto_nk = e.puesto_nk
),

-- >>> Cartas de oferta: emitidas/aceptadas, SLA 72 días y tiempos de cobertura
cartas_mes AS (
  SELECT
    DATE_TRUNC('month', COALESCE(c.fecha_emision, c.fecha_solicitud))::date AS mes_inicio,
    c.area_nk,
    c.puesto_nk,
    COUNT(*) FILTER (WHERE c.fecha_emision IS NOT NULL)                      AS emitidas,
    COUNT(*) FILTER (WHERE c.estado = 'ACEPTADA')                            AS aceptadas,
    COUNT(*) FILTER (WHERE c.fecha_emision IS NOT NULL
                     AND c.fecha_solicitud IS NOT NULL
                     AND c.fecha_emision <= c.fecha_solicitud + INTERVAL '72 days') AS kpi_cartas_emitidas_72d,
    -- cobertura = fecha_cobertura (o fecha_ingreso). Cambia el nombre si corresponde:
    AVG(EXTRACT(DAY FROM (c.fecha_cobertura - c.fecha_solicitud)))           AS tiempo_prom_cobertura_dias,
    COUNT(*) FILTER (WHERE c.fecha_cobertura IS NOT NULL)                    AS cubiertos,
    COUNT(*) FILTER (WHERE c.fecha_cobertura IS NOT NULL
                     AND c.fecha_solicitud IS NOT NULL
                     AND c.fecha_cobertura <= c.fecha_solicitud + INTERVAL '72 days') AS cubiertos_72d
  FROM dim_carta_oferta c
  GROUP BY 1,2,3
),

kpi_cartas AS (
  SELECT
    cm.mes_inicio,
    cm.area_nk,
    cm.puesto_nk,
    cm.emitidas,
    cm.aceptadas,
    CASE WHEN NULLIF(cm.emitidas,0) IS NULL THEN NULL
         ELSE ROUND((cm.aceptadas::numeric / NULLIF(cm.emitidas,0)) * 100, 2)
    END AS m_tasa_aceptacion_cartas,
    cm.kpi_cartas_emitidas_72d,
    ROUND(cm.tiempo_prom_cobertura_dias::numeric, 2) AS m_tiempo_promedio_cobertura_dias,
    CASE WHEN NULLIF(cm.cubiertos,0) IS NULL THEN NULL
         ELSE ROUND((cm.cubiertos_72d::numeric / NULLIF(cm.cubiertos,0)) * 100, 2)
    END AS m_cargos_cubiertos_72d,
    -- También exponemos el valor promedio para usarlo como KPI "tiempo prom cobertura"
    ROUND(cm.tiempo_prom_cobertura_dias::numeric, 2) AS kpi_tiempo_prom_cobertura
  FROM cartas_mes cm
),

-- >>> KPI egresos 72d:
-- Nº de egresos cuya cobertura (en cartas) fue <= 72 días desde la solicitud.
egresos_72d AS (
  SELECT
    DATE_TRUNC('month', e.fecha_egreso)::date AS mes_inicio,
    e.area_nk,
    e.puesto_nk,
    COUNT(*) AS kpi_egresos_72d
  FROM dim_egreso e
  JOIN dim_carta_oferta c
    ON c.area_nk = e.area_nk
   AND c.puesto_nk = e.puesto_nk
   -- vinculamos por ventana temporal razonable: egreso → solicitud y posterior cobertura
   AND c.fecha_solicitud >= e.fecha_egreso
   AND c.fecha_solicitud <= e.fecha_egreso + INTERVAL '120 days'
   AND c.fecha_cobertura IS NOT NULL
   AND c.fecha_cobertura <= c.fecha_solicitud + INTERVAL '72 days'
  GROUP BY 1,2,3
),

-- >>> Unimos todo a nivel mes/área/puesto
kpi_union AS (
  SELECT
    COALESCE(d.mes_inicio, r.mes_inicio, k.mes_inicio, e.mes_inicio) AS mes_inicio,
    COALESCE(d.area_nk,   r.area_nk,   k.area_nk,   e.area_nk)       AS area_nk,
    COALESCE(d.puesto_nk, r.puesto_nk, k.puesto_nk, e.puesto_nk)     AS puesto_nk,

    -- Dotación
    d.m_cumpl_premo_pct,
    d.m_desv_dotacion_pct,

    -- Rotación
    r.m_tasa_rotacion_pct,

    -- Cartas
    k.m_tasa_aceptacion_cartas,
    COALESCE(k.kpi_cartas_emitidas_72d,0) AS kpi_cartas_emitidas_72d,
    COALESCE(k.kpi_tiempo_prom_cobertura, NULL) AS kpi_tiempo_prom_cobertura,
    k.m_cargos_cubiertos_72d,
    k.m_tiempo_promedio_cobertura_dias,

    -- Egresos 72d
    COALESCE(e.kpi_egresos_72d,0) AS kpi_egresos_72d
  FROM kpi_dotacion d
  FULL JOIN kpi_rotacion r
    ON r.mes_inicio = d.mes_inicio AND r.area_nk = d.area_nk AND r.puesto_nk = d.puesto_nk
  FULL JOIN kpi_cartas k
    ON k.mes_inicio = COALESCE(d.mes_inicio, r.mes_inicio)
   AND k.area_nk   = COALESCE(d.area_nk, r.area_nk)
   AND k.puesto_nk = COALESCE(d.puesto_nk, r.puesto_nk)
  FULL JOIN egresos_72d e
    ON e.mes_inicio = COALESCE(d.mes_inicio, r.mes_inicio, k.mes_inicio)
   AND e.area_nk   = COALESCE(d.area_nk, r.area_nk, k.area_nk)
   AND e.puesto_nk = COALESCE(d.puesto_nk, r.puesto_nk, k.puesto_nk)
),

-- >>> Resolvemos SKs de dimensiones
kpi_con_sks AS (
  SELECT
    dt.sk_tiempo,
    da.sk_area,
    dp.sk_puesto,
    ku.*
  FROM kpi_union ku
  JOIN dim_tiempo dt
    ON dt.mes_inicio = ku.mes_inicio
  JOIN dim_area da
    ON da.area_nk = ku.area_nk
  JOIN dim_puesto dp
    ON dp.puesto_nk = ku.puesto_nk
)

-- >>> UPSERT a la tabla de hechos
INSERT INTO fact_reclutamiento AS f (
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
  k.sk_tiempo, k.sk_area, k.sk_puesto,
  k.m_cumpl_premo_pct,
  k.m_desv_dotacion_pct,
  k.m_tasa_rotacion_pct,
  k.m_tasa_aceptacion_cartas,
  k.kpi_cartas_emitidas_72d,
  k.kpi_egresos_72d,
  k.kpi_tiempo_prom_cobertura,
  k.m_cargos_cubiertos_72d,
  k.m_tiempo_promedio_cobertura_dias
FROM kpi_con_sks k
-- evita nulos de SK
WHERE k.sk_tiempo IS NOT NULL
  AND k.sk_area   IS NOT NULL
  AND k.sk_puesto IS NOT NULL
ON CONFLICT (sk_tiempo, sk_area, sk_puesto)
DO UPDATE SET
  m_cumpl_premo_pct               = EXCLUDED.m_cumpl_premo_pct,
  m_desv_dotacion_pct             = EXCLUDED.m_desv_dotacion_pct,
  m_tasa_rotacion_pct             = EXCLUDED.m_tasa_rotacion_pct,
  m_tasa_aceptacion_cartas        = EXCLUDED.m_tasa_aceptacion_cartas,
  kpi_cartas_emitidas_72d         = EXCLUDED.kpi_cartas_emitidas_72d,
  kpi_egresos_72d                 = EXCLUDED.kpi_egresos_72d,
  kpi_tiempo_prom_cobertura       = EXCLUDED.kpi_tiempo_prom_cobertura,
  m_cargos_cubiertos_72d          = EXCLUDED.m_cargos_cubiertos_72d,
  m_tiempo_promedio_cobertura_dias= EXCLUDED.m_tiempo_promedio_cobertura_dias;
