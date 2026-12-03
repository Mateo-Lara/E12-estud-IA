-- Dimensión tipo_incidente: una fila por cada categoría única de ciberataque o incidente gestionado por el ColCERT.
-- Clave: tipo_de_incidente (no se repite).
-- Regla de la clave: se conserva el texto exacto estandarizado desde staging.stg_agi2_ekag (sin espacios extra) para garantizar cruce 1:1 con mart.fct_incidentes.
CREATE OR REPLACE TABLE mart.dim_tipo_incidente AS
SELECT DISTINCT
  TRIM(tipo_de_incidente) AS tipo_de_incidente
FROM staging.stg_agi2_ekag
WHERE tipo_de_incidente IS NOT NULL;