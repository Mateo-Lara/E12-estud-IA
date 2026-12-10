-- Hallazgo 1: incidentes de mayor importancia por Phishing en el sector Privado (2024 vs. 2025).
-- Solo años completos del dataset (12 meses).
WITH periodos_dataset AS (
  SELECT
    EXTRACT(YEAR FROM fecha_de_solicitud) AS anio,
    COUNT(DISTINCT EXTRACT(MONTH FROM fecha_de_solicitud)) AS meses_dataset
  FROM mart.fct_incidentes
  GROUP BY anio
),
anual AS (
  SELECT
    EXTRACT(YEAR FROM f.fecha_de_solicitud) AS anio,
    COUNT(*) AS incidentes_anuales
  FROM mart.fct_incidentes AS f
  JOIN mart.dim_tipo_incidente AS d
    ON d.tipo_de_incidente = f.tipo_de_incidente
  WHERE LOWER(TRIM(f.importancia)) IN ('grave', 'muy grave')
    AND f.orden_de_la_entidad = 'Privada'
    AND f.sector = 'Privado'
    AND d.tipo_de_incidente = 'Phishing'
  GROUP BY anio
),
par AS (
  SELECT
    MAX(IF(p.anio = 2024, COALESCE(a.incidentes_anuales, 0), NULL)) AS antes,
    MAX(IF(p.anio = 2025, COALESCE(a.incidentes_anuales, 0), NULL)) AS despues
  FROM periodos_dataset AS p
  LEFT JOIN anual AS a
    ON a.anio = p.anio
  WHERE p.meses_dataset = 12
)
SELECT
  antes,
  despues,
  (despues - antes) AS cambio,
  ROUND(100 * (despues / NULLIF(antes, 0) - 1), 1) AS cambio_pct
FROM par;