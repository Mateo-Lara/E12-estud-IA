-- Controles del Indicador 1: verificación de filas en staging, llaves únicas, aplicación de H1 y filas filtradas.
WITH una_por_llave AS (
  SELECT
    *,
    ROW_NUMBER() OVER (
      PARTITION BY id_fila
      ORDER BY id_fila
    ) AS n_copia
  FROM staging.stg_agi2_ekag
)
SELECT '01 filas en el staging' AS control, COUNT(*) AS valor FROM una_por_llave
UNION ALL SELECT '02 llaves distintas', COUNT(DISTINCT FORMAT('%t', (id_fila))) FROM una_por_llave
UNION ALL SELECT '03 filas con n_copia = 1', COUNTIF(n_copia = 1) FROM una_por_llave
UNION ALL SELECT '04 filas que entran al indicador', COUNTIF(n_copia = 1 AND LOWER(TRIM(importancia)) IN ('grave', 'muy grave')) FROM una_por_llave
ORDER BY control;