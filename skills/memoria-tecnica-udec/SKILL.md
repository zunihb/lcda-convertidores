---
name: memoria-tecnica-udec
description: Estándar UdeC del Prof. José R. Espinoza para reportes técnicos, memorias de título (MdeT) y tesis de Ingeniería Eléctrica. Úsala al escribir, formatear, revisar o evaluar la memoria (memoria_desde_cero.tex y sus capítulos en tex0/): estructura de la introducción (hipótesis/objetivos/metodología/alcances/limitaciones), revisión bibliográfica por temáticas con comentario, notación de matrices/vectores/escalares, formato de ecuaciones/figuras/tablas, reglas de citación y bibliografía, conclusiones (sumario/conclusiones/trabajo futuro) y el checklist final antes de entregar. El AR (académico responsable) es el profesor guía y su criterio prevalece.
license: Uso interno de la memoria
metadata:
  version: "1.1"
  source: "4186113_EAI_2026_1_Reporte_Técnico.pdf — J. R. Espinoza, Depto. Ing. Eléctrica UdeC, mayo 2026; valores de formato extraídos de MDT_Formato_Informe_Final_2023_ELE_v230120.docx (estilos Word/OOXML)"
---

# Memoria técnica UdeC — estándar de reporte (Prof. Espinoza)

Codifica la guía de buenas prácticas del **AR (académico responsable = profesor guía)**
para reportes de Ingeniería Eléctrica UdeC. Para la memoria de este repo el AR es
**Dr. José R. Espinoza C.** Su criterio prevalece sobre cualquier regla de aquí.

Fuentes en el repo (`Informe_MT/`):
- `GUIA_REPORTE_TECNICO_ESPINOZA_2026.pdf` — esta guía (contenido + checklist).
- `MDT_Formato_Informe_Final_2023_ELE_v230120.pdf` — plantilla de **formato** Word/LaTeX.

> Regla de oro: ante duda, **consultar al AR**. El AR debe **autorizar** la memoria antes de entregar.

## Elementos mínimos (en orden)

Título · Resumen · Lista de Acrónimos y Nomenclatura · Agradecimientos · Introducción ·
Revisión Bibliográfica · Desarrollo · Conclusiones · Bibliografía · Anexos.

## Reglas por elemento

**Título** — 1 a 2 líneas (3 máx.). Refleja fielmente el trabajo, audaz pero fidedigno.
Evitar "único", "nuevo", "óptimo" salvo certeza. Debe ser visado por el AR.

**Resumen** — un párrafo (rara vez dos). Contiene: contexto, lo que hizo (contribución),
resultados principales (con números es buena práctica), alcances (cuándo funciona) y
limitaciones (cuándo no). Sin referencias.

**Lista de Acrónimos y Nomenclatura** — solo los que se usan >1 vez; si se usa una vez, definir
en el lugar. Hay predefinidos (rms, thd…) que no se listan. Completar a medida que se avanza.

**Agradecimientos** — financiamiento de proyectos y becas (con la forma exigida), institución y
personas. Preguntar al AR a quién agradecer.

**Introducción** — debe contener, en este espíritu:
- Contexto (lo medular), problemática actual, cómo se resuelve hoy (no cubierto / mal hecho),
  aporte/contribución (sin presentar resultados).
- Usar citas para sustentar afirmaciones; la primera cita es **[1]**, numeración creciente.
  Citas contiguas `[4], [6]`; secuenciales con guion `[4]-[8]`. Ser crítico pero prudente
  (los evaluadores pueden estar entre los citados).
- **Hipótesis**: 1 párrafo de 4–5 líneas; es la pregunta/apuesta que se resuelve y reporta.
- **Objetivo**: lo que se hará para responder la hipótesis (general + específicos).
- **Metodología**: cómo se responderá la hipótesis.
- **Alcances**: escenario donde se garantizan los resultados.
- **Limitaciones**: escenario donde NO se garantizan.

**Revisión Bibliográfica** — clasificar papers **por temática** (acordar temáticas con el AR).
Seleccionar los más representativos, anotar referencia y **comentarla** (qué problema resuelve,
qué límite deja, cómo se conecta con el trabajo). El último punto debe ser una **discusión** que
resalte los mejores comentarios. Buscar en IEEE Xplore: por palabra(s), ordenar por fecha, leer
abstract de las recientes, reconocer autores/centros.

**Desarrollo** — teoría (modelo, ecuaciones, definiciones, teoremas), simulación (justificada si
experimentar es caro/inseguro/lento o el set-up no está disponible) y experimentos (condiciones,
componentes, foto del set-up, scope con fecha). No repetir desarrollos ampliamente conocidos.
Texto **justificado**. Notación consistente en texto, ecuaciones, figuras y tablas, e idéntica
entre tareas/informes/tesis.

## Registro del cuerpo — informe, no bitácora interna

El cuerpo de la memoria se escribe en **registro de informe técnico**, no en lenguaje de
control interno / trazabilidad de pipeline. **No deben aparecer en el cuerpo** (sí pueden vivir
en anexos de reproducibilidad) términos administrativos como:

- Nombres de proyecto/carpeta internos: **"Avance SIMU"**, "carpeta de simulaciones", "carpeta canónica".
- Artefactos de software: **"script"**, **"CSV"**, ".mat", "log", "archivo/campaña de origen".
- Meta-frases de trazabilidad: "los resultados provienen de evidencia reproducible", "se reutilizan
  sólo cuando tienen respaldo en…", "nuevos experimentos trazables", "los archivos reproducibles",
  "la trazabilidad queda en…".

Reescribir esas frases en clave de informe (qué se hizo, qué se observó, qué implica). Ejemplo de
apertura de capítulo de resultados correcta: *"Este capítulo reúne los resultados principales en una
sola lectura. La presentación se organiza por sincronización, sensibilidad digital, medición y
validación operacional, manteniendo separados los criterios de aceptación y las métricas usadas en
cada etapa."* La reproducibilidad (rutas, nombres de archivo, scripts) se concentra en los **anexos**,
donde sí es apropiada.

## Notación (la del AR de este repo)

| Tipo | Estilo | Real | Complejo |
|---|---|---|---|
| Matrices | MAYÚSCULA, negrita, **no itálica** | `\mat{A}` (A) | `\tilde{A}` |
| Vectores | minúscula, negrita, **no itálica** | `\vect{a}` (a) | `\tilde{a}` |
| Escalares | minúscula, **itálica**, no negrita | `a` | `\vec{a}` |

(En LaTeX del repo: `\mat{}`/`\vect{}` → `\mathbf{}` upright bold; escalares en math italic por defecto.)

## Ecuaciones

- Centradas, **numeradas por capítulo y secuencial a la derecha** (`\numberwithin{equation}{chapter}`).
- Si la ecuación termina un párrafo, lleva **punto** al final.
- Usar "**donde,**" tras una ecuación si esta no termina con punto.
- Citar como **(3.1)**, no "ecuación (3.1)". La primera del cap. 3 es (3.1).
- Tamaño de letra menor al del texto, pero legible.

## Figuras

- Leyenda **abajo**. Dejar espacio entre figura y texto.
- Numeración **por capítulo** y secuencial, al inicio de la leyenda. Enumerar y describir subpartes (a),(b).
- **No salir de los márgenes**; usar landscape si es ancha. Usar zoom para resaltar dinámicas.
- Ejes con **variable y unidad**. Notación consistente.
- **Toda figura debe citarse en el texto**; primero se cita, luego aparece. Figura copiada → cita de origen.

## Tablas

- Leyenda **arriba**. Numeración por capítulo y secuencial. Espacio con el texto.
- Tabla clásica = parámetros y valores (ideal en p.u.). Cuidar decimales (hasta tres luce razonable).
- **Toda tabla debe citarse**; primero se cita, luego aparece. Debe calzar en márgenes (landscape si ancha).

## Conclusiones

Dividir en **Sumario · Conclusiones · Trabajo futuro**.
- Sumario: un párrafo con lo hecho, **sin** mencionar resultados.
- Conclusiones: muestran resultados, **con valores numéricos**; 3 a 4 conclusiones es razonable.
  Error típico: concluir algo ya reportado en la literatura.
- Trabajo futuro: lista de hebras a profundizar.

## Bibliografía

- **15 a 50 referencias** (menos de 15 raro, más de 50 raro, salvo state-of-the-art).
- **~50% de los últimos 2 a 5 años**; 1–2 clásicos ok; citar la versión más actualizada.
- Estandarizada por revista/conferencia (número, autor…), formato **IEEE**, ingreso secuencial.
- No olvidar citar los trabajos del AR.

## Anexos

Desarrollos no cubiertos en la literatura pero importantes; menos usual: código, fotos, planos,
datasheets. Lo usual es que **no cuenten en el máximo de páginas**.

## Cierre y entrega

Terminado: dejar pasar ≥1 día y releer; revisar en pasadas separadas figuras → ecuaciones → tablas;
que otro/a lo lea; verificar plagio; tener listo ~1 semana antes del dead-line.
**El AR debe autorizar antes de entregar.** Verificar software con licencia. Nº de página en cada
hoja salvo la portada.

## Checklist final (antes de dar por terminado)

- [ ] Tamaño de hoja apropiado (usualmente carta).
- [ ] Sigo el contenido oficial del reporte.
- [ ] El contenido (tabla de contenido) fue visado por el AR.
- [ ] Sigo el formato oficial (portada, márgenes, tamaño letra, tablas, figuras…).
- [ ] Sigo la notación oficial (matrices, vectores, escalares, colores…).
- [ ] Cumplo el reglamento (práctica / MdeT / tesis).
- [ ] Nº de hojas cumple con el máximo.
- [ ] Uso del/los idiomas correcto.
- [ ] Todo el contenido es publicable (confidencialidad).
- [ ] El título fue visado por el AR.
- [ ] El listado de abreviaciones/acrónimos es el que se usa.
- [ ] Agradezco a proyectos, becas, instituciones y personas; consulté al AR.
- [ ] La primera cita usada es la [1].
- [ ] Hipótesis, objetivos, metodología, alcances y limitaciones están revisados.
- [ ] Todo el texto está justificado.
- [ ] El cuerpo no tiene lenguaje administrativo/de pipeline ("Avance SIMU", script, CSV, "archivo de origen", "carpeta de simulaciones", "archivos reproducibles", "trazabilidad queda en…"); eso vive solo en anexos.
- [ ] Notación consistente en texto, ecuaciones, figuras y tablas.
- [ ] Toda transformada/operador usado en el cuerpo (Clarke, Park, Fortescue, Hilbert/señal analítica, discretización, etc.) está **definido antes de su primer uso**, idealmente en el marco teórico; los capítulos posteriores lo referencian, no lo redefinen.
- [ ] Toda ecuación tiene número (capítulo y secuencial) a la derecha.
- [ ] Toda figura y tabla tiene número (capítulo y secuencial) al inicio de la leyenda.
- [ ] Tamaño de letra en figuras/tablas menor al texto y legible.
- [ ] Espacio entre leyendas y el texto normal.
- [ ] Toda figura y tabla es citada en el documento.
- [ ] Leyenda de figuras **abajo**; leyenda de tablas **arriba**.
- [ ] Tablas y figuras dentro de los márgenes.
- [ ] Softwares mencionados están licenciados.
- [ ] Bibliografía usa notación estándar y es reciente (mitad de los últimos 5 años).
- [ ] Hice una revisión bibliográfica reciente.

## Formato MDT exacto (valores reales del .docx — autoritativo sobre el PDF)

> La **Tabla 4.1 del PDF-guía afirma sub-títulos en 16/14/12 pt, pero es incorrecta**: los
> estilos reales del `.docx` (Word/OOXML) usan **12 pt** en todos los sub-niveles. El `.docx`
> manda. Verificado descomprimiendo `word/styles.xml` (`unzip`).

**Página/cuerpo**: Times New Roman **12 pt**, interlineado **1.5**, márgenes 2.5 cm sup/izq y
2 cm inf/der, sangría 1ª línea **1.25 cm**, romanos hasta antes del Cap. 1, Nº página arriba-der.

**Portada** (2 hojas): "Profesor Patrocinante:" + **"Dr. "** antes del nombre; "para optar al
título de:" (dos puntos); el **título va en peso normal** (sin negrita en portada_1, sin
versalitas/`\textsc` en portada_2).

**Encabezados de cuerpo** (estilos `Ttulo1..4`):

| Nivel | Estilo Word | Fuente | Tam | Peso/forma | Nº | Extra |
|---|---|---|---|---|---|---|
| Capítulo | Ttulo1 | Arial | 18 pt | negrita | `1.` con punto | regla inferior **1.5 pt** (`w:sz=12` octavos) |
| Sección | Ttulo2 | Times | **12 pt** | negrita | `1.1.` con punto | — |
| Subsección | Ttulo3 | Times | **12 pt** | **itálica, SIN negrita** | `1.1.1` **sin punto** | — |
| Sub-subsección | Ttulo4 | Times | **12 pt** | itálica, sin negrita | sin punto | — |

**TOC** (estilos `TDC1..3`, **todo 10 pt** — más chico que el cuerpo):

| Nivel | Tam | Forma | Nº |
|---|---|---|---|
| Capítulo (TDC1) | 10 pt | **MAYÚSCULAS completas** (`caps`) + negrita | con punto |
| Sección (TDC2) | 10 pt | **versalitas** (`smallCaps`), regular | con punto |
| Subsección (TDC3) | 10 pt | **itálica**, regular | sin punto |

**Lista de Tablas / Figuras** (estilo `Tabladeilustraciones`): **12 pt** (NO 10), con prefijo
`Tabla `/`Fig. ` en cada entrada.

**Interlineado de los índices**: el cuerpo va en **1.5** (`\setstretch{1.5}`, formato directo del
Word), pero los **índices auto-generados** (TOC, Lista de Tablas, Lista de Figuras) usan estilos
`TDC*`/`Tabladeilustraciones` que heredan `Normal` = **interlineado SENCILLO**. En LaTeX, envolver
`\tableofcontents`/`\listoftables`/`\listoffigures` en `\singlespacing` (si no, el `\setstretch{1.5}`
global estira el índice de más). Capítulos TDC1 con **6 pt antes/después** (`\cftbeforechapskip`);
secciones/subsecciones sin espacio extra.

**Leyendas (captions)**: el **nombre** de la figura/tabla en **negrita, ~11 pt** (`small`),
**centrado**, **sin dos puntos** (`labelsep=space`). Etiqueta `Fig. X.Y` / `Tabla X.Y` por
capítulo. **Las descripciones de sub-figuras `(a)`,`(b)`… van en 10 pt REGULAR (no negrita)**
—MDT §4.4.2: "el nombre en Times 11 negrita y la descripción de cada sub-figura en Times 10"—.
Implementación: tras la frase-nombre (en negrita por el `captionsetup`), envolver las subfiguras
en `{\normalfont\footnotesize (a)~…; (b)~…}` (negro/regular ~10 pt). Figuras → leyenda **abajo**;
tablas → **arriba**.

**Nomenclatura / Abreviaciones**: formato `símbolo  :  descripción` con **columna de símbolos
alineada (~2.5 cm)**, **dos puntos alineados** y descripción con **sangría francesa** (líneas que
envuelven se alinean tras el `:`). Matrices/vectores en negrita math (`\mat`/`\vect`), escalares
en itálica; abreviaciones en versalitas regulares. Subgrupos en negrita (Matrices/Vectores/Escalares).

**Implementación LaTeX en `memoria_desde_cero.tex`** (ya aplicada):
- `titlesec`: capítulo `[{\titlerule[1.5pt]}]`, sección 12 pt, subsec/subsubsec `\itshape` 12 pt sin negrita, sub-números sin punto.
- `tocloft`: `\cftchapfont`/`\cftsecfont`/`\cftsubsecfont` con `\fontsize{10}{12}`; capítulo en MAYÚSCULAS vía `\AtBeginDocument` que envuelve `\contentsline{chapter}` en `\MakeUppercase` (seguro: ningún título de capítulo lleva matemática); sección `\scshape`, subsección `\itshape`. Prefijos `\cftfigpresnum{Fig.\ }` / `\cfttabpresnum{Tabla\ }`.
- `captionsetup{font={small,bf},labelsep=space,justification=centering}`.
- Entorno propio `nomlist` (lista con `\makebox[\nomlabelwidth][l]{##1}:`) para nomenclatura/abreviaciones.

**Naming del convertidor**: en el manuscrito el banco funcional se nombra **"NPP FV"** o
"del convertidor". **No usar "LCDA"** (nombre interno del laboratorio/manual externo) en prosa,
títulos ni leyendas; sólo puede sobrevivir en nombres literales de archivo `\texttt{}` de
reproducibilidad y en labels/refs internos invisibles.

## Cómo aplicarla en este repo

- **El código de colores rojo/verde es SOLO de la guía PDF** (su leyenda interna: rojo =
  obligatorio, verde = sugerencia). **NO es una instrucción para la memoria.**
- **La MdT no lleva texto en colores.** El cuerpo va en negro. El color se reserva únicamente
  para curvas/señales dentro de figuras, según la paleta local (azul control/modulación, verde
  voltajes, rojo corrientes, naranjo potencias, negro/gris referencias).
- **Marcas de revisión en verde (convención de borrador, NO final).** Mientras se trabaja la
  memoria, **todo cambio nuevo que el agente introduce en el cuerpo se marca en verde** para que
  el autor lo distinga de un vistazo. NO contradice la regla anterior porque es un mecanismo
  **conmutable** que se apaga para la versión final (todo vuelve a negro). Implementado en el
  preámbulo de `memoria_desde_cero.tex`:
  - `\nz{...}` → contenido nuevo en **texto verde** (color `cambioverdetexto`). Robusto con
    matemática, `\cite`, `\ref` y saltos de línea. **Marca por defecto** para prosa nueva.
    (No usar `soul`/`\hl`: revienta con matemática y citas → "Extra \else"/reconstrucción fallida.)
  - `\nzbox{...}` → **fondo verde claro** (color `cambioverde`, estilo resaltador) para ecuaciones
    o frases cortas que no parten línea; la matemática va en modo math, p. ej. `\nzbox{$a=b$}`.
  - Interruptor global: `\mostrarcambiostrue` (borrador, marcas visibles) / `\mostrarcambiosfalse`
    (final, las marcas desaparecen sin tocar el contenido).
  - **Regla operativa**: de aquí en adelante, al editar el cuerpo envolver lo agregado en `\nz{}`
    (o `\nzbox{}` si es ecuación/snippet). Antes de la entrega al AR, poner `\mostrarcambiosfalse`.
- Esta skill es complementaria al **formato**: la especificación exacta está en la sección
  "Formato MDT exacto" de arriba (valores reales del `.docx`, ya implementados en el preámbulo de
  `memoria_desde_cero.tex`). Resumen: Times 12, capítulo Arial 18 + regla 1.5 pt, sub-títulos
  **12 pt** (sección negrita; subsec itálica), TOC **10 pt** (cap. MAYÚSCULAS, sec. versalita,
  subsec. itálica), captions negrita centrada sin dos puntos, Nomenclatura con `:` alineado.
- Nota de consistencia: esta guía lista el elemento como **"Bibliografía"** (no "Referencias") →
  mantener "Bibliografía" en el manuscrito.
- Decisiones y pendientes de cumplimiento se registran en `Informe_MT/DECISIONES_MEMORIA.md`.
