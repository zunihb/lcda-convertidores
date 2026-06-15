# Validacion NPP FV del catalogo PLL comun

Esta carpeta ya no contiene las topologias reutilizables de PLL. Esas funciones
viven fuera de `convertidores/`, en:

```text
../../../../../modulos/pll/matlab/catalog/
../../../../../modulos/pll/matlab/angle_source/
```

La responsabilidad de esta carpeta es verificar que el catalogo comun se acopla
correctamente al convertidor NPP FV mediante `pll_out` y `angle_source`.

## Ejecutar

```matlab
cd('/ruta/al/repositorio/LCDA_Convertidores/convertidores/npp-pv/chapters/ch13_pll_nominal/matlab')
analyze_npp_pv_pll_catalog_coupling
```

El script agrega al path el modulo comun `modulos/pll`, ejecuta `RPLL` y
`DSOGI-FLL` con `Ts_pll = 20 us`, y exporta
`pll_catalog_coupling_summary.csv` en `csv/` dentro de este capitulo.

## Regla de arquitectura

El convertidor no debe depender de detalles internos de cada PLL. Solo debe
recibir `theta_ctrl` para Park/modulacion y `omega_ctrl` para desacoplo cruzado.
Nuevas topologias deben agregarse primero en `modulos/pll` y despues validarse
contra este convertidor si corresponde.
