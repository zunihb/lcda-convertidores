---
name: escritura-por-secciones
description: Flujo para escribir o reescribir documentos largos (capítulos de memoria/tesis, informes) SECCIÓN POR SECCIÓN con el usuario, en vez de volcar todo de una. Úsala cuando el usuario pida escribir un capítulo "desde cero", reescribir/reestructurar un capítulo largo, o cuando exista un plan/blueprint (PLAN_*.md) que define la estructura objetivo. Aplica especialmente a la memoria de este repo (complementa la skill memoria-tecnica-udec).
---

# Escritura por secciones

Regla central: **se escribe una sección a la vez.** No volcar el capítulo completo de una sola
pasada salvo que el usuario lo pida explícitamente. El objetivo es que el autor mantenga control
y revise cada bloque antes de avanzar.

## El bucle (obligatorio)

1. **Localizar el blueprint.** Si existe un `PLAN_*.md` (o bitácora de reinicio) para el capítulo,
   esa es la fuente de estructura, preguntas que debe responder, figuras/tablas y claims
   permitidos/prohibidos. Seguirlo; no inventar estructura.
2. **Preservar lo anterior.** Si se reescribe un archivo existente, copiarlo a un `.bak` (o
   archivo de espera) antes de sobrescribir, sobre todo si parte del contenido se reubica en otro
   capítulo. Nada se pierde.
3. **Escribir UNA sección.** La sección que toque, completa y autocontenida.
4. **Mostrarla y parar.** Presentar lo escrito (o un resumen + ubicación) y **esperar feedback**.
   No empezar la siguiente sección en la misma pasada.
5. **Incorporar correcciones** del autor sobre esa sección.
6. **Recién entonces** avanzar a la siguiente. Repetir.

## Reglas por sección

- **Una sección = una pregunta técnica concreta.** Si la sección no responde una pregunta clara
  del plan, no va.
- **Verificar evidencia antes de escribir.** Cada figura/tabla referida debe existir (archivo
  fuente identificado). Si la figura del plan no está generada, **avisarlo** y ofrecer: (a) dejar
  un placeholder marcado, (b) reescribir la sección sin esa figura, o (c) que el autor la genere.
  No referenciar figuras inexistentes como si estuvieran.
- **Respetar claims permitidos/prohibidos** del plan (p. ej. no presentar selección como ranking
  universal).
- **Marcar lo nuevo en verde** según la convención de revisión (`\nz{}` / `\nzbox{}` del preámbulo;
  ver skill `memoria-tecnica-udec`). Todo lo que el agente agrega va en verde hasta que el autor lo
  apruebe; la versión final se conmuta a negro con `\mostrarcambiosfalse`.
- **Estilo y formato** según el estándar del documento. Para la memoria de este repo, aplicar
  `memoria-tecnica-udec` (registro de informe, notación, captions, etc.).
- **Compilar/verificar** tras escribir la sección (que no rompa refs/citas) antes de mostrarla.

## Render de revisión por capítulo (preview con estilo de la memoria)

Cada capítulo en reescritura tiene un wrapper de preview en su carpeta (`rev_cap7.tex`,
`preview_cap6.tex`, etc.) que compila SOLO ese capítulo. **El preview debe verse igual que el
documento final**, no en estilo `article` plano. Para eso todos los wrappers comparten el
preámbulo `preview_preamble.tex` (raíz del repo), que replica el formato oficial (Times/newtx,
capítulo Arial 18 con regla, secciones 12 pt, leyendas `Fig. X.Y` / `Tabla X.Y` en negrita
centrada sin dos puntos, ecuaciones por capítulo, interlineado 1.5) y las macros `\nz`/`\vect`/`\ac`.

Patrón del wrapper:
```latex
\documentclass[12pt]{report}
\input{<ruta-relativa>/preview_preamble.tex}
\graphicspath{{<ruta a raíz>}{...figuras...}}
\setcounter{chapter}{N-1}   % para que salga "Capítulo N" y figuras N.x
\begin{document}
\input{<archivo del capítulo>}
\end{document}
```
Notas: el nombre `Fig.`/`Tabla` se inyecta con `\addto\captionsspanish{...}` (si no, babel
spanish lo revierte a "Figura"). El preview hereda el estilo de `memoria-tecnica-udec`.

## Qué NO hacer

- No escribir 7.1, 7.2, 7.3… todo seguido en una respuesta.
- No “adelantar trabajo” redactando secciones futuras porque sobra contexto.
- No referenciar datos/figuras sin confirmar que existen.
- No reescribir secciones ya aprobadas sin que el autor lo pida.

## Cierre del capítulo

Cuando todas las secciones están aprobadas: revisar coherencia entre secciones, numeración de
figuras/tablas, y correr el checklist de la skill de estilo del documento. Recién ahí se da por
cerrado el capítulo.
