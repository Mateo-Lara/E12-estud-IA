-- Control de la añadidura S7: el indicador desde el mart (hecho + dimensión).
-- Tiene que dar lo mismo grupo por grupo que en S6 (1,739 incidentes de mayor importancia), trayendo el atributo desde mart.dim_tipo_incidente.
SELECT
  EXTRACT(YEAR FROM f.fecha_de_solicitud) AS anio,
  f.orden_de_la_entidad,
  f.sector,
  d.tipo_de_incidente,
  COUNT(*) AS filas_que_entran,
  COUNT(*) AS indicador,
  SUM(COUNT(*)) OVER () AS total_general_indicador
FROM mart.fct_incidentes AS f
JOIN mart.dim_tipo_incidente AS d
  ON d.tipo_de_incidente = f.tipo_de_incidente
WHERE LOWER(TRIM(f.importancia)) IN ('grave', 'muy grave')
GROUP BY
  anio,
  f.orden_de_la_entidad,
  f.sector,
  d.tipo_de_incidente
ORDER BY
  anio DESC,
  indicador DESC;