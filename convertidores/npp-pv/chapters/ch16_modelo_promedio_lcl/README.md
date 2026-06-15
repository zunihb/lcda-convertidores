# Filtro LCL nominal

Modulo para estudiar el NPP FV con un filtro LCL en puntos de operacion
nominales. El objetivo inicial es separar senales de red y senales de
convertidor antes de avanzar a PLLs, conmutacion LCL detallada o casos de
desbalance.

## Ejecucion

```matlab
cd('/ruta/al/repositorio/LCDA_Convertidores/convertidores/npp-pv/chapters/ch16_modelo_promedio_lcl/matlab')
run_npp_pv_lcl_operating_points
```

El script calcula y grafica, para cuatro puntos de compensacion:
`q_s = +5 kVAr`, `q_s = +2 kVAr`, `q_s = -2 kVAr` y `q_s = -5 kVAr`.
La convencion usada es `q_s > 0` capacitivo y `q_s < 0` inductivo.

- voltajes de red;
- corrientes de red;
- corrientes del convertidor;
- corriente del capacitor del LCL;
- tension PCC/promedio;
- tension fundamental requerida por el convertidor;
- moduladoras con `third_harmonic` por defecto y opcion `minmax`.

El benchmark conmutado del LCL usa la misma portadora del NPP base:
`f_sw,r = 72 f_n = 3.6 kHz` para el inversor y `f_sw,b = 80 f_n = 4.0 kHz`
para la rama boost. El factor 72 se mantiene porque es par y multiplo de 3.

## Alcance

Este modulo no reemplaza el benchmark conmutado base. Agrega una capa LCL para
confirmar puntos de operacion y senales separadas: primero promedio, luego
conmutado.
