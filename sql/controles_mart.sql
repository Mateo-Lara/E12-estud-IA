-- Controles del mart: verificación de integridad referencial y conservación de conteos tras unir mart.fct_incidentes con mart.dim_tipo_incidente.
WITH unido AS (
  SELECT
    f.importancia,
    d.tipo_de_incidente AS clave_dim
  FROM mart.fct_incidentes AS f
  LEFT JOIN mart.dim_tipo_incidente AS d
    ON d.tipo_de_incidente = f.tipo_de_incidente
)
SELECT '01 filas en el hecho' AS control, COUNT(*) AS valor
FROM mart.fct_incidentes
UNION ALL
SELECT '02 claves repetidas en la dimension', COUNT(*) - COUNT(DISTINCT tipo_de_incidente)
FROM mart.dim_tipo_incidente
UNION ALL
SELECT '03 filas del hecho sin dimension', COUNTIF(clave_dim IS NULL)
FROM unido
UNION ALL
SELECT '04 filas despues del JOIN', COUNT(*)
FROM unido
UNION ALL
SELECT '05 suma antes del JOIN (incidentes graves)', COUNTIF(LOWER(TRIM(importancia)) IN ('grave', 'muy grave'))
FROM mart.fct_incidentes
UNION ALL
SELECT '06 suma despues del JOIN (incidentes graves)', COUNTIF(LOWER(TRIM(importancia)) IN ('grave', 'muy grave'))
FROM unido
ORDER BY control;