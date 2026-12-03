# Nombre del proyecto

Equipo E__12 · Análisis de Datos Intermedio · Estud-IA (Capa 2)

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
| Tres indicadores | 1. Porcentaje de incidentes de importancia crítica/alta sobre el total de incidentes por sector (% Incidentes Críticos por Sector). · 2. Tasa de variación quincenal de incidentes por tipo de ataque (Variación % Quincenal por Tipo de Incidente). · 3. Índice de concentración territorial (% de incidentes por Región / Departamento frente al total nacional). |
| Terminó bien si… | Al consumir el API, el tablero cruza sin errores de nulos o categorías duplicadas las 4243 filas vigentes y responde en una sola vista qué sector lidera los incidentes de mayor importancia y cuál es su vector de ataque principal (Sí / No verificable por cualquier revisor). | 
| No vamos a construir | Trazabilidad por entidad específica (los registros están anonimizados a nivel de sector y orden de entidad). | 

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
| | | |

## Reglas del repositorio

- Es público: nada de datos personales, contraseñas, tokens ni llaves.
- Las credenciales van en un archivo `.env`, que Git ignora (ver `.gitignore`). `.env.example` muestra qué variables hacen falta, sin valores.
- Cada commit explica en su mensaje qué se decidió y por qué.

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
   - **Respuesta:** Esto se debe a que los controles 01, 02 y 04 son de búsqueda los controles `01 y 02` cuentan todas las filas de la base de datos, mientras el control `04` cuenta los id distintos, esto es correcto debido a que los id deben ser diferentes cada uno y por eso ellos 3 tienen los mismos resultados, mientras el control `03` está buscando los id nulos, como en la base de datos todas las filas tienen un id único, entonces marca que tiene 0 (cero) nulos.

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