# Extension PLL y supervisor abc

Esta carpeta fija primero el puerto de sincronizacion. La regla conceptual es
que el PLL no compensa la carga: entrega fase, frecuencia y una base temporal
para medir por ciclo. El supervisor usa esa informacion para formar referencias
y evaluar margen.

El contrato comun reusable vive en `../../../../../modulos/pll/matlab/angle_source/`.
Este convertidor conserva wrappers de compatibilidad en `matlab/common/`:

- `lcda_npp_pv_make_angle_source.m`: llama a `lcda_make_angle_source`.
- `lcda_npp_pv_eval_angle_source.m`: llama a `lcda_eval_angle_source`.

Para verificar el puerto sin implementar todavia otra topologia:

```matlab
analyze_npp_pv_pll_interface
```

La traza `pll_out` de ese script es sintetica. Sirve solo para validar que el
control puede recibir fase/frecuencia de una fuente externa.

Contenido esperado:

- SRF-PLL como baseline;
- RPLL, DSOGI/FLL, DDSRF/FLL, FFDSOGI y Perez-RWF como fuentes `pll_out`
  definidas en `modulos/pll`;
- ventana fija vs ventana adaptativa;
- supervisor de margen operacional;
- senales hacia MPC.
