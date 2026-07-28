# Controladores LCDA

Esta carpeta contiene controladores reutilizables, separados de los modelos de
convertidor y de los scripts de estudio.

## Componentes disponibles

- `desacoplador-estatico`: calcula la ganancia DC
  `H0 = -C*(A\B) + D` y el desacoplador `Kd = H0\I`.
- `cascada-dc`: calcula las ganancias PI del enlace DC y de la corriente
  fotovoltaica usadas por el banco NPP-LCL.

Las funciones no escriben archivos, no crean figuras y no dependen de rutas
locales. Los estudios completos y sus resultados permanecen bajo
`convertidores/npp-pv/chapters/`.

## Uso

```matlab
addpath(genpath("controladores"));

design = lcda_static_decoupler(A,B,C,D);
gains = lcda_design_dc_cascade(cfg,ipv);
```

Las afirmaciones sobre aceptación operacional deben verificarse en el
convertidor correspondiente; estas funciones solo implementan el diseño.
