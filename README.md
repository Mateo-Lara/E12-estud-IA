# Incidentes de ciberseguridad de alta importancia en Colombia: qué entidades los concentran y cómo cambian

Equipo E__12 · Mateo Lara Aristizábal · Análisis de Datos Intermedio · Estud-IA (Capa 2) · Diciembre de 2026

> **En cinco líneas**
>
> - **Para quién:** Director de Seguridad Digital que prioriza quincenalmente campañas de prevención y capacidad de respuesta.
> - **Pregunta:** ¿Qué tipos de entidad concentran los ciberincidentes de mayor importancia en Colombia y cuál es el tipo de ataque predominante en cada uno?
> - **Datos:** Gestión de Incidentes del ColCERT en datos.gov.co (`agi2-ekag`): 4.243 filas (1.739 clasificadas como `Grave` o `Muy Grave`).
> - **Hallazgo:** Entre años completos (2024 y 2025), los incidentes graves por `Sistema Vulnerable` en entidades de orden `Territorial` pasaron de 1 a 25 (+24, más que lo normal), mientras que `Phishing` en orden `Privada` (sector `Privado`) pasó de 2 a 1 (-1, dentro de lo normal).
> - **Límite:** Solo incluye incidentes reportados al ColCERT (no mide subregistro nacional ni el tamaño de cada sector) y excluye 2026 de las comparaciones anuales por tener corte parcial de 11 meses.

## 1. El problema

| Campo | Respuesta |
|---|---|
| Usuario y decisión | Director de Seguridad Digital decide quincenalmente qué órdenes de entidad (Nacional, Territorial o Privada) priorizar para campañas de prevención, alertas tempranas y asignación de capacidad de respuesta |
| Pregunta | ¿Qué tipos de entidad concentran los ciberincidentes de mayor importancia (`Grave` y `Muy Grave`) en Colombia (2019–2026) y cuál es el tipo de ataque predominante en cada uno? |
| No vamos a construir | Trazabilidad por entidad específica (los registros son anonimizados a nivel de orden y sector) ni tasas proporcionales por tamaño de sector |

## 2. La fuente

| Campo | Respuesta |
|---|---|
| Fuente | ColCERT Gestión de Incidentes · ficha: `datos.gov.co/d/agi2-ekag` · API: `https://www.datos.gov.co/resource/agi2-ekag.json` |
| Una fila es | Un incidente de ciberseguridad individual reportado, validado y gestionado por el ColCERT en Colombia |
| Llave | `id_fila` (proveniente de `socrata_id` / `:id` interno de Socrata) |
| Actualización | Quincenal, según la ficha (último periodo en el corte: 11 de noviembre de 2026) |
| Cifra de control | Esperadas 4.243 = traídas 4.243 (`conteos.csv`, corrida del 26 nov) |

## 3. Cómo repetirlo

En Cloud Shell, dentro del repositorio (cuenta de Google con BigQuery en zona de pruebas; no hay nada que instalar):

```
bash
cp .env.example .env
# En .env: API_URL=[https://www.datos.gov.co/resource/agi2-ekag.json](https://www.datos.gov.co/resource/agi2-ekag.json)
python3 extraer.py
python3 preparar_carga.py
# La primera vez: bq mk --dataset --location=US bruto (y staging, mart)
bq load --replace --source_format=NEWLINE_DELIMITED_JSON \
  bruto.agi2_ekag data/bq/agi2-ekag.ndjson data/bq/agi2-ekag_esquema.json
bq query --use_legacy_sql=false < sql/stg_agi2_ekag.sql
bq query --use_legacy_sql=false < sql/controles_stg.sql
bq query --use_legacy_sql=false < sql/indicador_1.sql
bq query --use_legacy_sql=false < sql/dim_tipo_incidente.sql
bq query --use_legacy_sql=false < sql/controles.sql
bq query --use_legacy_sql=false < sql/controles_mart.sql
bq query --use_legacy_sql=false < sql/indicador_1_mart.sql
bq query --use_legacy_sql=false < sql/hallazgo_1.sql
bq query --use_legacy_sql=false < sql/hallazgo_2.sql
bq query --use_legacy_sql=false < sql/confianza_hallazgos.sql
```

**Qué debería salir:** `conteos.csv` con esperadas = traídas = 4.243; bruto 4.243; hecho 4.243; dimensión 27; los 4 controles en OK; indicador: 1.739 incidentes graves; hallazgo 1: 2 → 1 (-50,0 %, dentro de lo normal); hallazgo 2: 1 → 25 (+2400,0 %, más que lo normal). Si la API ya publicó cortes nuevos, las filas pueden ser más: la cifra de control es que esperadas = traídas.

## 4. La cadena

`API` → `data/raw` (Cloud Shell) → `bruto.agi2_ekag` → `staging.stg_agi2_ekag` (vista) → `mart.fct_incidentes` (tabla) + `mart.dim_tipo_incidente` (tabla) → indicador

| Capa | Tabla | Filas | Archivo |
|---|---|---:|---|
| Bruto | `bruto.agi2_ekag` | 4.243 | `preparar_carga.py` |
| Staging | `staging.stg_agi2_ekag` | 4.243 | `sql/stg_agi2_ekag.sql` |
| Hecho | `mart.fct_incidentes` | 4.243 | `sql/indicador_1.sql` |
| Dimensión | `mart.dim_tipo_incidente` | 27 | `sql/dim_tipo_incidente.sql` |

**Reglas:** `T1`, renombra `socrata_id` a `id_fila` (`0` nulos; `4.243` distintos) · `T2`, recorta los primeros 10 caracteres de `fecha_de_solicitud` y convierte a `DATE` con `SAFE_CAST` (`0` nulos) · `T3`, convierte `divipola_departamento` a `INT64` con `SAFE_CAST` (`0` nulos) · `T4` y `T5`, estandarizan `regi_n` a `region` (`8` valores) y `clasificaci_n_taxonom_a` a `clasificacion` (`12` valores) · `H1`, deja una fila por `id_fila` con `ROW_NUMBER()` (`4.243` → `4.243`; `0` filas repetidas).

**Diccionario del hecho** (`mart.fct_incidentes`, las columnas que usa el indicador):

| Columna | Tipo | Qué es |
|---|---|---|
| `id_fila`, `archivo_origen` | `STRING` | Linaje: la llave única de la fila en Socrata (`socrata_id`) y el archivo bruto de donde salió |
| `fecha_de_solicitud` | `DATE` | Fecha en que se reportó el incidente ante el ColCERT |
| `orden_de_la_entidad` | `STRING` | Nivel institucional de la entidad (`Nacional`, `Territorial`, `Privada`) |
| `sector` | `STRING` | Sector económico o administrativo de la entidad afectada |
| `tipo_de_incidente` | `STRING` | Categoría del ataque (llave foránea hacia `mart.dim_tipo_incidente`, 27 categorías) |
| `importancia` | `STRING` | Severidad del incidente (`Muy Grave`, `Grave`, `Menor`; el indicador filtra las dos primeras: `1.739` filas) |

## 5. Calidad

| Control | Esperado | De dónde sale | Salió | Estado |
|---|---:|---|---:|---|
| Completitud: filas del hecho sin `fecha_de_solicitud`, `tipo_de_incidente` o `importancia` | 0 | Todo incidente reportado requiere fecha, tipo de ataque e importancia | 0 | OK |
| Unicidad: llaves repetidas (`id_fila`) en el hecho | 0 | Una fila por incidente único (`H1`, validado con 4.243 = 4.243) | 0 | OK |
| Consistencia: filas del staging - hecho | 0 | Ni el staging ni `H1` quitan filas únicas (4.243 - 4.243 = 0) | 0 | OK |
| Oportunidad: días desde el último incidente registrado hasta hoy | ≤ 30 | La ficha: quincenal (umbral operativo mensual de publicación) | 22 | OK |

**Lo vi fallar:** cambié el umbral de oportunidad a 15 días (según la frecuencia teórica de la ficha) y el control 04 de oportunidad dio 22 > 15, **REVISAR**.

**Límites de calidad conocidos:** los años 2019 (10 meses), 2021 (11 meses) y 2026 (11 meses hasta el 11 de noviembre) tienen meses incompletos; el modelo en estrella (`sql/controles_mart.sql`) tiene 0 claves repetidas en `mart.dim_tipo_incidente` (27 categorías) y 0 filas del hecho sin dimensión.

## 6. Conclusión

**Hallazgo 1 (`sql/hallazgo_1.sql`):** en entidades de orden `Privada` (sector `Privado`), los incidentes de mayor importancia (`Grave` y `Muy Grave`) por `Phishing` pasaron de 2 en 2024 a 1 en 2025: -50,0 % (-1 incidente).

**Hallazgo 2 (`sql/hallazgo_2.sql`):** en entidades de orden `Territorial`, los incidentes de mayor importancia por `Sistema Vulnerable` pasaron de 1 en 2024 a 25 en 2025: +2400,0 % (+24 incidentes).

**¿Cuánto confiar?** Es un conteo de casos, por lo que se aplicó el Método A (`2 × √(n + n_antes)`, en `sql/confianza_hallazgos.sql`) comparando solo años completos (2020, 2022, 2023, 2024 y 2025). El cambio del Hallazgo 1 (-1 frente a una variación normal de 3,5) está **dentro de lo normal**, mientras que el repunte del Hallazgo 2 (+24 frente a una variación normal de 10,2) es **más que lo normal**.

**Lo que no dice:** no mide los ciberataques ocurridos en Colombia que no son reportados al ColCERT (subregistro); no normaliza por la cantidad de entidades activas de cada sector; no permite comparar el corte parcial de 2026 (11 meses) contra años completos; no dice por qué aumentaron los reportes en 2025.

**Recomendación:** Para el Director de Seguridad Digital y los equipos CSIRT territoriales, priorizar jornadas preventivas de gestión de vulnerabilidades y parches en infraestructura pública regional, porque los incidentes graves por `Sistema Vulnerable` en el orden `Territorial` pasaron de 1 a 25 en 2025 (+24, más que lo normal). Antes de decidir la asignación presupuestal definitiva, verificar cuántos de los 136 incidentes graves de `Phishing` en el sector `Privado` durante el corte parcial de 2026 corresponden a una misma campaña masiva y cruzar los conteos con el censo de entidades por sector. 

## 7. Qué sigue

**Mejora siguiente:** traer el censo o directorio oficial de entidades activas por sector y orden en Colombia para expresar los incidentes como tasas por cada 1.000 entidades (y no solo conteos absolutos).

**Lo que no alcanzamos:** la ingesta incremental automática programada cada 15 días (orquestación vía GitHub Actions / Cloud Scheduler con `MERGE` por `id_fila`) quedó definida en el contrato de datos, pero la ejecución actual corre manualmente desde Cloud Shell.

## Anexo: el camino del curso

## Contrato de datos

- Una fila es: Un incidente de ciberseguridad individual reportado, validado y gestionado por el ColCERT en Colombia (un evento único en una fecha de solicitud, sector y ubicación determinados).
- La identifica: El identificador interno de fila generado por la plataforma Socrata "socrata_id"
- Si llega una fila repetida: Se aplica una operación de actualización (upsert o MERGE) tomando como referencia su socrata_id. Si el identificador ya existe en la base de destino, se actualiza el registro vigente con los valores más recientes sin duplicar la fila; si todas las 9 columnas de negocio son idénticas pero tienen distinto socrata_id, se conserva el registro como evento independiente (ya que dos incidentes distintos pueden ocurrir el mismo día, en el mismo sector, departamento y con la misma tipología).
- Si falta un campo: Se aplica una regla de imputación controlada según la criticidad de la columna: 
    - Si falta fecha_de_solicitud o tipo_de_incidente, se envía a revisión y se excluye de los indicadores principales
    - Si falta un campo descriptivo o de clasificación (sector, orden_de_la_entidad, regi_n, departamento, clasificaci_n_taxonom_a o importancia), no se descarta la fila para no perder el conteo real de incidentes; se rellena con el valor estándar "NO REPORTADO" (y 0 o -1 en divipola_departamento) para que sea visible y filtrable en el tablero.

## Bitácora de decisiones

| Fecha | Decisión | Por qué |
|---|---|---|
| 2026-11-26 | Usar `socrata_id` (renombrado a `id_fila`) como llave primaria del modelo y aplicar deduplicación `H1` con `ROW_NUMBER()`. | El esquema público de 9 columnas no incluye llave primaria; `id_fila` garantiza conservar las `4,243` filas sin perder incidentes distintos ocurridos el mismo día y sector. |
| 2026-12-03 | Acotar el Indicador 1 al conteo absoluto de incidentes clasificados como `'Grave'` y `'Muy Grave'` (`1,739` registros). | Permite responder directamente qué órdenes y sectores concentran los incidentes críticos (`S6`) y aplicar validación estadística para conteos discretos (`Método A` en `S8`). |
| 2026-12-08 | Modelar el esquema en estrella con una única tabla de dimensión (`mart.dim_tipo_incidente`, `27` filas) cruzada contra `mart.fct_incidentes`. | Evita llaves compuestas o duplicidades en el `JOIN` y mantiene exacta la granularidad de `4,243` filas totales y `1,739` incidentes graves (`S7`). |
| 2026-12-09 | Excluir los años `2019` (10 meses), `2021` (11 meses) y `2026` (11 meses al `2026-11-11`) de las comparaciones interanuales y comparar únicamente años completos de 12 meses (`2024` vs. `2025`). | Comparar un año parcial contra un año completo sesga la variación porcentual y genera falsos descensos o aumentos (`S8`). |

## Datos, permisos y reglas del repositorio

**Datos y permisos:** fuente pública abierta de `datos.gov.co` (`agi2-ekag`); incidentes agregados y anonimizados por sector y orden de entidad: no tiene datos personales ni información sensible (Ley 1581 de 2012).

**Es público:** nada de datos personales, contraseñas, tokens ni llaves. El `.env` y `data/` no se suben (ver `.gitignore`); `.env.example` dice qué variables hacen falta, sin valores.

---

## Brief v1

| Campo | Respuesta |
|---|---|
| Usuario y decisión | Director de Seguridad Digital decide qué órdenes de entidad (nacional, territorial o privado) priorizar para campañas de prevención, alertas tempranas y asignación de capacidad de respuesta, revisando el tablero quincenalmente (en línea con la actualización del dataset). | 
| Pregunta | ¿Qué tipos de entidad concentran los ciberincidentes de mayor importancia en Colombia y cuál es el tipo de ataque predominante en cada uno? | 
| Fuente con API | https://www.datos.gov.co/resource/agi2-ekag.json | 
| Qué representa una fila | Un incidente de ciberseguridad individual reportado, validado y gestionado por el ColCERT. | 
| Campo que la identifica | No existe un campo de llave primaria en el esquema público (9 columnas). Se debe usar el identificador interno de fila de Socrata (:id vía API, consultando $select=:id). | 
| Cada cuánto se actualiza | Quincenalmente. | 
| Dato a confirmar | Confirmar los valores exactos de dominio (catálogo de categorías) de las columnas importancia (ej. Alta, Media, Baja según Resolución 500 de 2021), orden_de_la_entidad y clasificaci_n_taxonom_a mediante una consulta GROUP BY al endpoint para validar que no existan nulos, duplicados ortográficos o variaciones de mayúsculas/minúsculas. | 
| Tres indicadores | 1. Conteo de incidentes de mayor importancia (`Grave` y `Muy Grave`) por orden de entidad, sector y tipo de ataque (`sql/indicador_1.sql`). · 2. Tasa de variación quincenal de incidentes por tipo de ataque (Variación % Quincenal por Tipo de Incidente). · 3. Índice de concentración territorial (% de incidentes por Región / Departamento frente al total nacional). |
| Terminó bien si… | Al consumir el API, el tablero cruza sin errores de nulos o categorías duplicadas las 4243 filas vigentes y responde en una sola vista qué sector lidera los incidentes de mayor importancia y cuál es su vector de ataque principal (Sí / No verificable por cualquier revisor). | 
| No vamos a construir | Trazabilidad por entidad específica (los registros están anonimizados a nivel de sector y orden de entidad). | 

## Contrato de datos

- Una fila es: Un incidente de ciberseguridad individual reportado, validado y gestionado por el ColCERT en Colombia (un evento único en una fecha de solicitud, sector y ubicación determinados).
- La identifica: El identificador interno de fila generado por la plataforma Socrata `socrata_id`
- Si llega una fila repetida: Se aplica una operación de actualización (`upsert` o `MERGE`) tomando como referencia su `socrata_id`. Si el identificador ya existe en la base de destino, se actualiza el registro vigente con los valores más recientes sin duplicar la fila; si todas las 9 columnas de negocio son idénticas pero tienen distinto `socrata_id`, se conserva el registro como evento independiente (ya que dos incidentes distintos pueden ocurrir el mismo día, en el mismo sector, departamento y con la misma tipología).
- Si falta un campo: Se aplica una regla de imputación controlada según la criticidad de la columna: 
    - Si falta `fecha_de_solicitud` o `tipo_de_incidente`, se envía a revisión y se excluye de los indicadores principales
    - Si falta un campo descriptivo o de clasificación (`sector`, `orden_de_la_entidad`, `regi_n`, `departamento`, `clasificaci_n_taxonom_a` o `importancia`), no se descarta la fila para no perder el conteo real de incidentes; se rellena con el valor estándar **"NO REPORTADO"** (y 0 o -1 en divipola_departamento) para que sea visible y filtrable en el tablero.

## Bitácora de decisiones

| Fecha | Decisión | Por qué |
|---|---|---|
| 2026-11-26 | Usar `socrata_id` (renombrado a `id_fila`) como llave primaria del modelo y aplicar deduplicación `H1` con `ROW_NUMBER()`. | El esquema público de 9 columnas no incluye llave primaria; `id_fila` garantiza conservar las `4,243` filas sin perder incidentes distintos ocurridos el mismo día y sector. |
| 2026-12-03 | Acotar el Indicador 1 al conteo absoluto de incidentes clasificados como `'Grave'` y `'Muy Grave'` (`1,739` registros). | Permite responder directamente qué órdenes y sectores concentran los incidentes críticos (`S6`) y aplicar validación estadística para conteos discretos (`Método A` en `S8`). |
| 2026-12-08 | Modelar el esquema en estrella con una única tabla de dimensión (`mart.dim_tipo_incidente`, `27` filas) cruzada contra `mart.fct_incidentes`. | Evita llaves compuestas o duplicidades en el `JOIN` y mantiene exacta la granularidad de `4,243` filas totales y `1,739` incidentes graves (`S7`). |
| 2026-12-09 | Excluir los años `2019` (10 meses), `2021` (11 meses) y `2026` (11 meses al `2026-11-11`) de las comparaciones interanuales y comparar únicamente años completos de 12 meses (`2024` vs. `2025`). | Comparar un año parcial contra un año completo sesga la variación porcentual y genera falsos descensos o aumentos (`S8`). |

## Carga y staging

### Carga a BigQuery

| | |
|---|---|
| Bruto cargado | `data/raw/agi2-ekag_2026-11-26_075222.json` |
| Tabla en BigQuery | `bruto.agi2_ekag` (todas las columnas como texto) |
| Traídas según `conteos.csv` | 4243 |
| `COUNT(*)` en BigQuery | 4243 |

### Staging: de dónde viene cada columna

Archivo: `sql/stg_agi2_ekag.sql` (vista `staging.stg_agi2_ekag`).

| Columna en el staging | Viene de (bruto) | Regla |
|---|---|---|
| `id_fila` | `socrata_id` | **T1:** Se renombra a `id_fila` para identificar de forma única cada registro. |
| `fecha_de_solicitud` | `fecha_de_solicitud` | **T2:** Se recortan los primeros 10 caracteres (quitando la hora) y se convierte a fecha (`DATE`) con `SAFE_CAST`. |
| `orden_de_la_entidad` | `orden_de_la_entidad` | Pasa sin cambios (texto). |
| `sector` | `sector` | Pasa sin cambios (texto). |
| `region` | `regi_n` | **T4:** Se renombra la columna a `region` para corregir el nombre; los valores pasan sin cambios. |
| `divipola_departamento` | `divipola_departamento` | **T3:** Se limpia de espacios y se convierte a número entero (`INT64`) con `SAFE_CAST`. |
| `departamento` | `departamento` | Pasa sin cambios (texto). |
| `clasificacion` | `clasificaci_n_taxonom_a` | **T5:** Se renombra la columna a `clasificacion` para simplificar el nombre; los valores pasan sin cambios. |
| `tipo_de_incidente` | `tipo_de_incidente` | Pasa sin cambios (texto). |
| `importancia` | `importancia` | Pasa sin cambios (texto). |
| `archivo_origen` | `archivo_origen` | Pasa sin cambios para conservar la trazabilidad del archivo cargado. |

> **Nota:** Las columnas técnicas `socrata_creado`, `socrata_actualizado` y `socrata_version` se excluyen del staging porque son metadatos internos de la plataforma de datos abiertos y no aportan al análisis.

### Conteo antes y después (`sql/controles_stg.sql`)

| Control | Bruto | Staging | ¿Es lo esperado? |
|---|---|---|---|
| **Filas totales** | 4243 | 4243 | Sí, se conservan todas las filas sin duplicar ni perder registros. |
| **`id_fila` nulos** | 0 | 0 | Sí, todos los registros tienen identificador único válido. |
| **`id_fila` distintos** | 4243 | 4243 | Sí, cada fila representa un único ciberincidente sin repeticiones. |
| **Nulos en `fecha_de_solicitud` (T2)** | 0 | 0 | Sí, todas las fechas tenían el formato esperado y se convirtieron sin errores. |
| **Nulos en `divipola_departamento` (T3)** | 0 | 0 | Sí, todos los códigos eran numéricos válidos y no se generaron nulos nuevos. |
| **Valores distintos en `region` (T4)** | 8 | 8 | Sí, se mantienen exactamente las mismas 8 regiones tras renombrar la columna. |
| **Valores distintos en `clasificacion` (T5)** | 12 | 12 | Sí, se mantienen exactamente las mismas 12 categorías tras renombrar la columna. |

### Resultado detallado de la ejecución en BigQuery

| Control | Valor |
| --- | --- |
| `01 filas en el bruto` | 4243 |
| `02 filas en el staging` | 4243 |
| `03 T1: id_fila nulos` | 0 |
| `04 T1: id_fila distintos` | 4243 |
| `05 T2: fecha_de_solicitud nulos antes` | 0 |
| `06 T2: fecha_de_solicitud nulos después` | 0 |
| `07 T3: divipola_departamento nulos antes` | 0 |
| `08 T3: divipola_departamento nulos después` | 0 |
| `09 T4: region distintos antes` | 8 |
| `10 T4: region distintos después` | 8 |
| `11 T5: clasificacion distintos antes` | 12 |
| `12 T5: clasificacion distintos después` | 12 |

## Mi consulta en 3 respuestas (S4)

**Consulta:** `sql/stg_agi2_ekag.sql`

1. **Los controles 01, 02 y 04 dan exactamente 4243 y el control 03 da 0. ¿Qué demuestra esta combinación de cifras sobre la calidad y la granularidad de los datos que cargaste al staging?**
  - **Respuesta:** Los controles `01` y `02` verifican el conteo total de filas en la base de datos (`bruto` y `staging`), mientras el control `04` cuenta los `id_fila` distintos; esto demuestra que cada registro tiene un identificador único sin duplicados y por eso los tres arrojan `4243`. Por su parte, el control `03` busca los `id_fila` nulos y arroja `0`, confirmando integridad completa en la llave primaria.

2. **En la regla T2 recortaste los primeros 10 caracteres de `fecha_de_solicitud` antes de usar `SAFE_CAST(... AS DATE)`, y en T3 convertiste `divipola_departamento` a número con `SAFE_CAST` en lugar de dejarlo como texto. ¿Por qué son necesarias estas dos transformaciones para responder la pregunta de negocio de tu proyecto?**
   - **Respuesta:** Estas son transformaciones necesarias para el análisis de datos y la creación del tablero, estando el texto no se reconocerían bien y no dejaría realizar los filtros correctamente como incidentes por año o por departamento.

3. **Si quitaras el recorte de caracteres (`SUBSTR`) de la regla T2, o si mañana la API del ColCERT enviara en `divipola_departamento` un texto como `"Sin información"` o `"No reporta"`, ¿qué pasaría con esos registros en tu vista de staging y cómo lo detectarías con tus cifras de control?**
   - **Respuesta:** Los registros quedarían como nulo en la base de datos, en las cifras de control aparecerían como datos nulos en los controles `05, 06, 07 y 08` donde los controles `05 y 07` entregan 0 (cero) nulos y los controles `06 y 08` entregan los nulos debido al error que se genera.

## Mi indicador (S6)
**Pregunta:** ¿Qué tipos de entidad concentran los ciberincidentes de mayor importancia en Colombia y cuál es el tipo de ataque predominante en cada uno?

**Una fila del staging =** Un incidente de ciberseguridad individual reportado, validado y gestionado por el ColCERT · **Llave:** `id_fila` (`socrata_id`)

**H1:** Si una llave se repite, se queda el primer registro ordenado por `id_fila` (`ROW_NUMBER() OVER (PARTITION BY id_fila ORDER BY id_fila) = 1`). Como cada fila ya tiene un `id_fila` único, se conservan las 4,243 filas sin descartar ninguna.

| Control | Esperaba | Salió | ¿Cuadra? |
| :--- | :---: | :---: | :---: |
| **Llaves distintas = filas con `n_copia = 1`** | Iguales (`4243 = 4243`) | `4243 = 4243` | Sí |
| **Filas que entran al indicador** | `1739` (incidentes `'Grave'` y `'Muy Grave'`) | `1739` | Sí |

**Resultado:**
| control | valor |
| :--- | :---: |
| 01 filas en el staging | 4243 |
| 02 llaves distintas | 4243 |
| 03 filas con n_copia = 1 | 4243 |
| 04 filas que entran al indicador | 1739 |

## Mi hecho (S6)

* **Una fila de `mart.fct_incidentes` =** Un incidente de ciberseguridad individual reportado, validado y gestionado por el ColCERT (`id_fila`).
* **Filas del staging → filas del hecho:** `4243 → 4243` (sin descartes porque `id_fila` es único desde origen).
* **Comprobación de granularidad en el hecho (`llaves = filas`):** `4243 = 4243`
* **El indicador desde el hecho = el de la consulta:** Sí (`1739` incidentes de mayor importancia, con exactamente los mismos conteos por grupo).

## Mi consulta en 3 respuestas (S6)

**Consulta:** `sql/indicador_1.sql`

1. **En tus controles del Indicador 1, los controles `01`, `02` y `03` dan exactamente `4243`, mientras que el control `04` (`filas que entran al indicador`) da `1739`. ¿Por qué hay una diferencia de `2504` registros entre el control `03` y el control `04`, y qué te garantiza que la suma de la columna `indicador` en tu consulta final dé exactamente `1739`?**
  - **Respuesta:** Los controles `01`, `02` y `03` evalúan la totalidad del dataset limpio en staging (`4243` incidentes únicos), mientras que el control `04` aplica el filtro `LOWER(TRIM(importancia)) IN ('grave', 'muy grave')`, dejando únicamente los `1739` incidentes de mayor importancia y excluyendo los `2504` incidentes de importancia `'Menor'`. La suma de la columna `indicador` garantiza dar exactamente `1739` porque el `GROUP BY` particiona esas mismas `1739` filas sin descartar ninguna (el conteo `COUNT(*)` incluye todos los registros del grupo sin omitir nulos), lo cual además se valida directamente en la consulta mediante la columna de ventana `SUM(COUNT(*)) OVER ()`.

2. **En tu regla `H1` definiste `PARTITION BY id_fila ORDER BY id_fila` para quedarte con `n_copia = 1`. Si mañana el portal de datos abiertos del ColCERT actualizara un incidente existente y en tu tabla de staging quedaran dos filas con el mismo `id_fila` (una con `importancia = 'Grave'` y otra corregida a `'Muy Grave'`), ¿qué riesgo tendría tu ordenamiento actual (`ORDER BY id_fila`) y por qué columna de tu tabla deberías ordenar para garantizar que te quedas con la versión más reciente o confiable?**
  - **Respuesta:** Si existen dos filas con el mismo `id_fila`, ordenar por `id_fila` genera un empate y BigQuery seleccionará una de las dos filas de forma no determinista (arbitraria), corriendo el riesgo de conservar el registro desactualizado (`'Grave'`) y descartar la corrección (`'Muy Grave'`). Para garantizar que siempre se conserve la versión más reciente en el staging, se debe ordenar de forma descendente por la columna `archivo_origen` (`ORDER BY archivo_origen DESC`), ya que su nombre incorpora la fecha y hora exacta de extracción (`agi2-ekag_YYYY-MM-DD_HHMMSS.json`), o incorporar desde la capa `bruto` el metadato técnico `socrata_updated_at DESC`.

3. **Tu Indicador 1 muestra que en 2026 el sector Privado concentra 136 incidentes de Phishing de alta importancia, mientras que en el orden Territorial el sector Planeación concentra 29 de Compromiso de Cuenta sin Privilegios. ¿Qué limitaciones tiene este indicador respecto al tamaño o exposición de cada sector y qué información adicional (que no está en tu consulta) necesitarías para saber si un sector realmente tiene peor seguridad que otro?**
  - **Respuesta:** Este indicador mide frecuencias absolutas, pero no muestra cuántas empresas o entidades activas integran cada sector ni el tamaño de su superficie digital expuesta, por lo que no permite calcular una tasa de incidencia proporcional. Además, refleja únicamente los casos reportados y gestionados por el ColCERT, lo cual puede estar influido por diferencias en la madurez de detección y cultura de reporte de cada sector (un sector con más reportes puede simplemente monitorear mejor que otro con subregistro). Para evaluar qué sector tiene realmente mayor riesgo o peor postura de seguridad, se necesitaría cruzar estos datos con el censo total de entidades por sector en Colombia (información ausente en el dataset por su carácter anonimizado y agregado).

## S7 Preguntas para los datos
| Dimensión | La pregunta | En tu proyecto | Esperado | De dónde sale |
| :--- | :--- | :--- | :---: | :--- |
| **Completitud** | ¿Falta algo que no puede faltar? | Filas del hecho sin `fecha_de_solicitud`, `tipo_de_incidente` o `importancia` | `0` | Todo incidente reportado al ColCERT requiere fecha, tipo de ataque e importancia para el análisis |
| **Unicidad** | ¿Algo está dos veces? | Llaves repetidas (`id_fila`) en `mart.fct_incidentes` | `0` | El hecho tiene una fila por llave (`H1`, validado en S6 con `4243 = 4243`) |
| **Consistencia** | ¿Cuadran dos cifras que deberían ser iguales? | Filas del staging (`staging.stg_agi2_ekag`) menos filas del hecho (`mart.fct_incidentes`) | `0` | Ni el staging ni la regla `H1` eliminan registros únicos (`4243 - 4243 = 0`) |
| **Oportunidad** | ¿Está al día? | Días transcurridos desde la última `fecha_de_solicitud` registrada hasta hoy | `30` o menos | La ficha técnica del dataset en datos.gov.co indica frecuencia de actualización quincenal entonces se dejará una actualización mensual|

## Mis controles (S7)

| Control | Esperado | De dónde sale | Salió | Estado |
| :--- | :---: | :--- | :---: | :---: |
| **Completitud:** filas del hecho sin `fecha_de_solicitud`, `tipo_de_incidente` o `importancia` | `0` | Todo incidente reportado al ColCERT requiere fecha, tipo de ataque e importancia para el análisis | `0` | **OK** |
| **Unicidad:** llaves repetidas en el hecho | `0` | El hecho tiene una fila por llave (`H1`, validado en S6 con `4243 = 4243`) | `0` | **OK** |
| **Consistencia:** filas del staging menos filas del hecho | `0` | Ni el staging ni la regla `H1` eliminan registros únicos (`4243 - 4243 = 0`) | `0` | **OK** |
| **Oportunidad:** días desde el último incidente registrado hasta hoy | `≤ 30` | La ficha técnica y el ciclo de publicación del ColCERT reflejan cortes mensuales/quincenales (≤ 30 días de rezago) | `22` | **OK** |

**Lo vi fallar:** cambié los días en Oportunidad por 15  días que dice la fecha de actualización y el control 4. Oportunidad dió >15 (**REVISAR**).

### Mi dimensión (S7)

| Dimensión | Una fila es | Clave | Filas |
| :--- | :--- | :--- | :---: |
| `mart.dim_tipo_incidente` | Una categoría única de ciberataque o incidente gestionado por el ColCERT | `tipo_de_incidente` | `27` |

## Modelo (S7)

* **Una fila de `mart.dim_tipo_incidente` =** Una categoría única de ciberataque o incidente gestionado por el ColCERT (`27` categorías en total).
* **Clave y regla:** `tipo_de_incidente` (clave única sin repeticiones; texto estandarizado con `TRIM` desde `staging.stg_agi2_ekag` para asegurar integridad referencial $N:1$ con `mart.fct_incidentes`).

| Control | Valor | ¿Es lo esperado? |
| :--- | :---: | :---: |
| `01 filas en el hecho` | `4243` | Sí |
| `02 claves repetidas en la dimension` | `0` | Sí |
| `03 filas del hecho sin dimension` | `0` | Sí |
| `04 filas despues del JOIN` | `4243` | Sí |
| `05 suma antes del JOIN (incidentes graves)` | `1739` | Sí |
| `06 suma despues del JOIN (incidentes graves)` | `1739` | Sí |

* **¿El indicador desde el mart = el de la S6?:** Sí (los mismos grupos y conteos exactos, sumando `1739` incidentes de mayor importancia).

## Mis hallazgos y validación estadística (S8)

### 1. Cobertura temporal del dataset (`mart.fct_incidentes`)

Para evitar sesgos al comparar años incompletos contra años completos, se verificaron los meses con datos por cada año (`2019` a `2026`):

| Año | Meses con datos | Primera fecha | Última fecha | Filas totales | Filas indicador (`Grave`/`Muy Grave`) | Estado del periodo |
| :---: | :---: | :---: | :---: | :---: | :---: | :--- |
| `2019` | `10` | `2019-03-22` | `2019-12-23` | `59` | `15` | Incompleto |
| `2020` | `12` | `2020-01-05` | `2020-12-01` | `259` | `181` | **Completo** |
| `2021` | `11` | `2021-02-01` | `2021-12-23` | `325` | `105` | Incompleto |
| `2022` | `12` | `2022-01-12` | `2022-12-29` | `306` | `165` | **Completo** |
| `2023` | `12` | `2023-01-03` | `2023-12-31` | `579` | `290` | **Completo** |
| `2024` | `12` | `2024-01-17` | `2024-12-31` | `1425` | `193` | **Completo** |
| `2025` | `12` | `2025-01-10` | `2025-12-31` | `701` | `227` | **Completo** |
| `2026` | `11` | `2026-01-30` | `2026-11-11` | `589` | `563` | Incompleto (corte parcial) |

---

### 2. Resultados de los hallazgos (`2024` vs. `2025` — años completos)

| Hallazgo | Script SQL | Segmento evaluado (Incidentes Graves y Muy Graves) | 2024 (`antes`) | 2025 (`despues`) | Cambio | Cambio (%) |
| :--- | :--- | :--- | :---: | :---: | :---: | :---: |
| **Hallazgo 1** | `sql/hallazgo_1.sql` | Orden `Privada` · Sector `Privado` · `Phishing` | `2` | `1` | `-1` | `-50.0%` |
| **Hallazgo 2** | `sql/hallazgo_2.sql` | Orden `Territorial` · Todos los sectores · `Sistema Vulnerable` | `1` | `25` | `+24` | `+2400.0%` |

---

### 3. Prueba de confianza: Método A — Conteo de casos (`sql/confianza_hallazgos.sql`)

Al evaluar conteos discretos de incidentes, se compara el cambio absoluto ($|n - n_{\text{antes}}|$) contra la variación normal esperada ($2 \times \sqrt{n + n_{\text{antes}}}$) a lo largo de los años completos (`2020`, `2022`, `2023`, `2024` y `2025`):

| Hallazgo | Año | `n_antes` | `n` | Cambio | Variación normal | Lectura |
| :--- | :---: | :---: | :---: | :---: | :---: | :--- |
| **Hallazgo 1:** Privada · Privado · `Phishing` | `2022` | `0` | `0` | `0` | `0.0` | dentro de lo normal |
| **Hallazgo 1:** Privada · Privado · `Phishing` | `2023` | `0` | `3` | `+3` | `3.5` | dentro de lo normal |
| **Hallazgo 1:** Privada · Privado · `Phishing` | `2024` | `3` | `2` | `-1` | `4.5` | dentro de lo normal |
| **Hallazgo 1:** Privada · Privado · `Phishing` | `2025` | `2` | `1` | `-1` | `3.5` | **dentro de lo normal** |
| **Hallazgo 2:** Territorial · `Sistema Vulnerable` | `2022` | `0` | `7` | `+7` | `5.3` | más que lo normal |
| **Hallazgo 2:** Territorial · `Sistema Vulnerable` | `2023` | `7` | `18` | `+11` | `10.0` | más que lo normal |
| **Hallazgo 2:** Territorial · `Sistema Vulnerable` | `2024` | `18` | `1` | `-17` | `8.7` | más que lo normal |
| **Hallazgo 2:** Territorial · `Sistema Vulnerable` | `2025` | `1` | `25` | `+24` | `10.2` | **más que lo normal** |

## Mi conclusión (S8)

**Población y periodo:** Incidentes de ciberseguridad clasificados como **Grave** o **Muy Grave** reportados y gestionados por el ColCERT en Colombia (`1,739` registros de un total de `4,243` en `mart.fct_incidentes`), cubriendo de `2019` a `2026` (periodos completos de 12 meses: `2020`, `2022`, `2023`, `2024` y `2025`; años incompletos excluidos de las comparaciones anuales: `2019` con 10 meses, `2021` con 11 meses y `2026` con 11 meses hasta el `2026-11-11`).

**Hallazgo 1 (`sql/hallazgo_1.sql`):** En entidades de orden `Privada` (sector `Privado`), los incidentes de mayor importancia por `Phishing` pasaron de `2` en `2024` a `1` en `2025` (un cambio de `-1` incidente, equivalente a `-50.0%`).

**Hallazgo 2 (`sql/hallazgo_2.sql`):** En entidades de orden `Territorial`, los incidentes de mayor importancia por `Sistema Vulnerable` pasaron de `1` en `2024` a `25` en `2025` (un cambio de `+24` incidentes, equivalente a `+2400.0%`).

**¿Cuánto confiar?** Mi indicador es **un conteo de casos** (incidentes reportados). Usé el **Método A** ($2 \times \sqrt{n + n_{\text{antes}}}$) porque los conteos de eventos fluctúan entre periodos aunque se analice la base completa reportada al ColCERT. Resultado: en el **Hallazgo 1** el cambio de `-1` es **dentro de lo normal** (variación normal = `3.5`), mientras que en el **Hallazgo 2** el aumento de `+24` es **más que lo normal** (variación normal = `10.2`), confirmando un incremento estadísticamente significativo en las alertas territoriales de 2025.

**Lo que no dice:** No mide los ciberataques que ocurren en Colombia y no son reportados al ColCERT (subregistro), no normaliza los conteos por el tamaño o cantidad de entidades de cada sector, no permite comparar directamente el corte parcial de `2026` contra años completos y no explica si el salto de `2025` se debe a más ataques reales o a mayor capacidad de detección y notificación.

**Recomendación:** Para los equipos de respuesta a incidentes (CSIRT) y responsables de seguridad digital en entidades públicas territoriales, priorizar jornadas preventivas de gestión de vulnerabilidades y parches en infraestructura expuesta porque los incidentes graves por `Sistema Vulnerable` en el orden `Territorial` pasaron de `1` a `25` en `2025` (`+24`, más que lo normal). Antes de decidir la asignación presupuestal definitiva, verificar cuántos de los `136` incidentes graves de `Phishing` registrados en el corte parcial de `2026` en el sector `Privado` corresponden a campañas masivas únicas y cruzar los conteos con el número total de entidades activas por sector.

## Reglas del repositorio

- Es público: nada de datos personales, contraseñas, tokens ni llaves.
- Las credenciales van en un archivo `.env`, que Git ignora (ver `.gitignore`). `.env.example` muestra qué variables hacen falta, sin valores.
- Cada commit explica en su mensaje qué se decidió y por qué.

