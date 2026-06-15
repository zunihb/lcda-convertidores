# Manual NPP FV LCDA

Manual LaTeX del convertidor NPP FV base, su version conmutada y la extension
nominal con filtro LCL.

## Compilar

Desde esta carpeta:

```bash
latexmk -pdf -interaction=nonstopmode -halt-on-error manual_npp_fv_lcda.tex
```

El PDF generado es:

```text
manual_npp_fv_lcda.pdf
```

Las figuras se buscan por capítulo desde `../../chapters/chXX_nombre/figures/`
(ver `\graphicspath` en el preámbulo del `.tex`).
Los logos y la imagen del circuito se guardan localmente en `assets/` para que
la portada compile sin depender de carpetas externas.

El manual está dividido en archivos por capítulo bajo `../../chapters/`:
cada carpeta contiene el `.tex`, los scripts MATLAB en `matlab/`, las
figuras en `figures/` y los CSV de resultados en `csv/`.
