-- Indicador 1 consultado directamente desde mart.fct_incidentes (sin CTE, porque ya tiene una fila por llave).
SELECT
  EXTRACT(YEAR FROM fecha_de_solicitud) AS anio,
  orden_de_la_entidad,
  sector,
  tipo_de_incidente,
  COUNT(*) AS filas_que_entran,
  COUNT(*) AS indicador
FROM mart.fct_incidentes
WHERE LOWER(TRIM(importancia)) IN ('grave', 'muy grave')
GROUP BY
  anio,
  orden_de_la_entidad,
  sector,
  tipo_de_incidente
ORDER BY
  anio DESC,
  indicador DESC;