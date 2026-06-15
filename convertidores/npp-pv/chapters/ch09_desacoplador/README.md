# Control normal con desacoplador

Este modulo contiene el control integral MIMO con desacoplador estatico para el
NPP FV en modelo promedio `dq`.

## Ejecucion

```matlab
cd('/ruta/al/repositorio/LCDA_Convertidores/convertidores/npp-pv/chapters/ch09_desacoplador/matlab')
run_npp_pv_decoupler_control
```

El script calcula puntos de operacion, linealiza el modelo promedio, disena el
desacoplador estatico y compara la respuesta con y sin desacoplo.

Las figuras de corrida completa se guardan en una carpeta local ignorada:

```text
matlab/outputs/decoupler_control/figures/
```

Las figuras y CSV promovidos para documentacion viven en `figures/` y `csv/`
dentro de este capitulo.

## Rol dentro del paquete

El desacoplador es un modulo de control normal. No debe mezclarse con el
benchmark conmutado ni con la extension MPC. Su utilidad principal es dejar una
referencia intermedia limpia para estudiar el convertidor antes de conectar
control predictivo, PLLs, filtros o escenarios de perturbacion.
