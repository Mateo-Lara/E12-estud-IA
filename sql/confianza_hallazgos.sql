-- Método A: Un conteo: ¿subió de verdad? (usando LAG sobre años completos de 12 meses).
-- Evalúa tanto el Hallazgo 1 (Privada · Privado · Phishing) como el Hallazgo 2 (Territorial · Sistema Vulnerable).

WITH periodos_completos AS (
  SELECT
    EXTRACT(YEAR FROM fecha_de_solicitud) AS anio
  FROM mart.fct_incidentes
  GROUP BY anio
  HAVING COUNT(DISTINCT EXTRACT(MONTH FROM fecha_de_solicitud)) = 12
),
conteo AS (
  SELECT
    'Hallazgo 1: Privada · Privado · Phishing' AS hallazgo,
    p.anio,
    COUNT(f.id_fila) AS n
  FROM periodos_completos AS p
  LEFT JOIN mart.fct_incidentes AS f
    ON EXTRACT(YEAR FROM f.fecha_de_solicitud) = p.anio
    AND LOWER(TRIM(f.importancia)) IN ('grave', 'muy grave')
    AND f.orden_de_la_entidad = 'Privada'
    AND f.sector = 'Privado'
    AND f.tipo_de_incidente = 'Phishing'
  GROUP BY hallazgo, p.anio

  UNION ALL

  SELECT
    'Hallazgo 2: Territorial · Sistema Vulnerable' AS hallazgo,
    p.anio,
    COUNT(f.id_fila) AS n
  FROM periodos_completos AS p
  LEFT JOIN mart.fct_incidentes AS f
    ON EXTRACT(YEAR FROM f.fecha_de_solicitud) = p.anio
    AND LOWER(TRIM(f.importancia)) IN ('grave', 'muy grave')
    AND f.orden_de_la_entidad = 'Territorial'
    AND f.tipo_de_incidente = 'Sistema Vulnerable'
  GROUP BY hallazgo, p.anio
),
cambios AS (
  SELECT
    hallazgo,
    anio,
    n,
    LAG(n) OVER (PARTITION BY hallazgo ORDER BY anio) AS n_antes
  FROM conteo
)
SELECT
  hallazgo,
  anio,
  n_antes,
  n,
  (n - n_antes) AS cambio,
  ROUND(2 * SQRT(n + n_antes), 1) AS variacion_normal,
  IF(ABS(n - n_antes) > 2 * SQRT(n + n_antes), 'más que lo normal', 'dentro de lo normal') AS lectura
FROM cambios
WHERE n_antes IS NOT NULL
ORDER BY hallazgo, anio;