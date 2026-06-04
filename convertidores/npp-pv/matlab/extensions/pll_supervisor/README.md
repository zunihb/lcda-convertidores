# Extension PLL y supervisor abc

Esta carpeta queda reservada para sincronizacion, ventana adaptativa y
supervisor `abc`. La regla conceptual es que el PLL no compensa la carga: entrega
\(\hat{\theta}\), \(\hat{\omega}\) y una base temporal para medir por ciclo. El
supervisor usa esa informacion para formar referencias y evaluar margen.

Contenido esperado:

- SRF-PLL como baseline;
- RPLL y variantes adaptativas;
- ventana fija vs ventana adaptativa;
- supervisor de margen operacional;
- senales hacia MPC.
