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

Las figuras principales se referencian desde `../../results_selected/figures/`.
Los logos y la imagen del circuito se guardan localmente en `assets/` para que
la portada compile sin depender de carpetas externas.
