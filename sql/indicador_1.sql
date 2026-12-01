-- Indicador 1: Conteo de ciberincidentes de mayor importancia ('Grave' y 'Muy Grave') en Colombia, agrupado por año de solicitud, orden de la entidad, sector y tipo de incidente.
-- Una fila = Un incidente de ciberseguridad individual reportado al ColCERT · Llave: id_fila.
-- H1 Una fila por llave: si la llave se repite, se queda el primer registro ordenado por id_fila.
WITH una_por_llave AS (
  SELECT
    *,
    ROW_NUMBER() OVER (
      PARTITION BY id_fila
      ORDER BY id_fila
    ) AS n_copia
  FROM staging.stg_agi2_ekag
)
SELECT
  EXTRACT(YEAR FROM fecha_de_solicitud) AS anio,
  orden_de_la_entidad,
  sector,
  tipo_de_incidente,
  COUNT(*) AS filas_que_entran,
  COUNT(*) AS indicador,
  SUM(COUNT(*)) OVER () AS total_general_indicador
FROM una_por_llave
WHERE n_copia = 1
  AND LOWER(TRIM(importancia)) IN ('grave', 'muy grave')
GROUP BY
  anio,
  orden_de_la_entidad,
  sector,
  tipo_de_incidente
ORDER BY
  anio DESC,
  indicador DESC;