-- Controles de calidad por dimensión: Completitud, Unicidad, Consistencia y Oportunidad.
-- Regla: si valor <= esperado, OK. Si no, REVISAR.
WITH c AS (
  SELECT
    '1 Completitud: filas del hecho sin fecha, tipo de incidente o importancia' AS control,
    COUNTIF(fecha_de_solicitud IS NULL OR tipo_de_incidente IS NULL OR importancia IS NULL) AS valor,
    0 AS esperado
  FROM mart.fct_incidentes
  UNION ALL
  SELECT
    '2 Unicidad: llaves repetidas en el hecho',
    COUNT(*) - COUNT(DISTINCT FORMAT('%t', (id_fila))),
    0
  FROM mart.fct_incidentes
  UNION ALL
  SELECT
    '3 Consistencia: filas del staging menos filas del hecho',
    (SELECT COUNT(*) FROM staging.stg_agi2_ekag) - (SELECT COUNT(*) FROM mart.fct_incidentes),
    0
  UNION ALL
  SELECT
    '4 Oportunidad: días desde el último incidente registrado hasta hoy',
    DATE_DIFF(CURRENT_DATE('America/Bogota'), MAX(fecha_de_solicitud), DAY),
    30
  FROM mart.fct_incidentes
)
SELECT
  control,
  valor,
  esperado,
  IF(valor <= esperado, 'OK', 'REVISAR') AS estado
FROM c
ORDER BY control;