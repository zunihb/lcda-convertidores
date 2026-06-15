# Guia de uso del codigo

## 1. Modelo promedio

El primer archivo que se debe correr es:

```matlab
plot_npp_pv_operating_points
```

Este script calcula los puntos nominales del modelo promedio y genera figuras
de senales para \(q_s=\pm 5\) kVAr y \(q_s=\pm 2\) kVAr. Las moduladoras se
muestran por defecto con `third_harmonic`. Para comparar con el modo min--max,
usar `zero_sequence_mode = "minmax"` en la configuracion del script.

## 2. Modelo conmutado

Despues de revisar el promedio:

```matlab
run_lcda_npp_pv_base_benchmark
```

Este script resuelve el punto de operacion, inicializa el NPP FV y simula el
modelo conmutado durante una ventana larga respecto del periodo electrico. Las
figuras se construyen sobre los ultimos ciclos para evitar confundir arranque
numerico con regimen.

## 3. Filtro LCL nominal

Despues de validar el NPP base, correr:

```matlab
cd('/ruta/al/repositorio/LCDA_Convertidores/convertidores/npp-pv/chapters/ch16_modelo_promedio_lcl/matlab')
run_npp_pv_lcl_operating_points
cd('/ruta/al/repositorio/LCDA_Convertidores/convertidores/npp-pv/chapters/ch18_conmutado_lcl/matlab')
run_npp_pv_lcl_switched_benchmark
```

El primer script muestra el LCL promedio. El segundo mantiene el NPP conmutado
con `72 f_n = 3.6 kHz` y separa corriente de red, corriente del convertidor,
corriente del capacitor y tension PCC. Se revisan puntos capacitivos e
inductivos antes de pensar en PLLs o desbalances.

## 4. Que mirar primero

Antes de usar cualquier extension, revisar:

- `operating_points_summary.csv`;
- `operating_point_cap_5kvar.png`;
- `operating_point_cap_2kvar.png`;
- `operating_point_ind_2kvar.png`;
- `operating_point_ind_5kvar.png`;
- `base_converter_stationarity_summary.csv`;
- `base_dc_pulse_detail_last20ms.png`;
- `base_compact_last20ms.png`;
- `base_ac_converter_voltages_last20ms.png`.
- `lcl_operating_points_summary.csv`;
- `lcl_switched_summary.csv`;
- `lcl_switched_cap_5kvar.png`;
- `lcl_switched_ind_5kvar.png`.

La lectura buscada no es que todas las senales sean perfectamente suaves. En un
conmutado PWM realista se espera textura pulsante en potencia, rama DC y
voltajes de polo. Lo importante es que la evolucion lenta del enlace DC y del
panel FV tenga sentido fisico.

## 5. Como defender el flujo

La defensa corta es:

1. Se calcula un punto de operacion del modelo promedio.
2. Se comparan las senales nominales en los puntos de operacion relevantes.
3. Ese punto inicializa el modelo conmutado.
4. El conmutado usa estados discretos del NPP, no una fuente ideal.
5. El panel FV se conserva mediante una curva no lineal \(v_{PV}(i_{PV})\).
6. La portadora del inversor usa \(72 f_n = 3.6\) kHz: 72 es par y multiplo
   de 3.
7. Las figuras se toman al final de la corrida para mostrar regimen, no
   arranque.
8. El LCL se agrega despues para separar senales de red y senales del
   convertidor sin cambiar la compuerta nominal del NPP.
9. La moduladora `abc` deja disponibles dos modos: `third_harmonic` como
   default y `minmax` como variante `seq0` min--max.

## 6. Control normal con desacoplador

El control normal con desacoplador esta separado del benchmark:

```matlab
cd('/ruta/al/repositorio/LCDA_Convertidores/convertidores/npp-pv/chapters/ch09_desacoplador/matlab')
run_npp_pv_decoupler_control
```

Este modulo no reemplaza el convertidor base. Sirve para estudiar el modelo
promedio en `dq`, el acoplamiento entre canales y la mejora que entrega el
desacoplador antes de pasar a extensiones mas exigentes.

## 7. Extensiones

Las extensiones deben respetar el orden:

1. Convertidor NPP FV base.
2. Control normal con desacoplador.
3. Control predictivo/MPC como extension futura.
4. Supervisor `abc`.
5. PLLs, filtros y ventana adaptativa.
6. Estudios de caso nominal, y luego corrientes desbalanceadas.

Cada extension debe mantener su propia carpeta de salida y no sobrescribir las
figuras del convertidor base.
