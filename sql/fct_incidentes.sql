-- Hecho incidentes. Granularidad: una fila = un incidente de ciberseguridad individual reportado, validado y gestionado por el ColCERT.
-- Llave: id_fila.
-- H1 Una fila por llave: si la llave se repite, se queda el primer registro ordenado por id_fila (ROW_NUMBER() = 1).
CREATE OR REPLACE TABLE mart.fct_incidentes AS
WITH una_por_llave AS (
  SELECT
    *,
    ROW_NUMBER() OVER (
      PARTITION BY id_fila
      ORDER BY id_fila
    ) AS n_copia,
    COUNT(*) OVER (PARTITION BY id_fila) AS filas_llave
  FROM staging.stg_agi2_ekag
)
SELECT
  id_fila,
  fecha_de_solicitud,
  orden_de_la_entidad,
  sector,
  region,
  divipola_departamento,
  departamento,
  clasificacion,
  tipo_de_incidente,
  importancia,
  archivo_origen,
  filas_llave AS filas_en_staging
FROM una_por_llave
WHERE n_copia = 1;