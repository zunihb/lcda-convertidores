# Guia de uso del codigo

## 1. Modelo promedio

El primer archivo que se debe correr es:

```matlab
plot_npp_pv_operating_points
```

Este script calcula los puntos nominales del modelo promedio y genera figuras
de senales para \(q_s=5\) kVAr y \(q_s=2\) kVAr. Las moduladoras se muestran
con inyeccion de tercer armonico.

## 2. Modelo conmutado

Despues de revisar el promedio:

```matlab
run_lcda_npp_pv_base_benchmark
```

Este script resuelve el punto de operacion, inicializa el NPP FV y simula el
modelo conmutado durante una ventana larga respecto del periodo electrico. Las
figuras se construyen sobre los ultimos ciclos para evitar confundir arranque
numerico con regimen.

## 3. Que mirar primero

Antes de usar cualquier extension, revisar:

- `operating_points_summary.csv`;
- `operating_point_qs_5kvar.png`;
- `operating_point_qs_2kvar.png`;
- `base_converter_stationarity_summary.csv`;
- `base_dc_pulse_detail_last20ms.png`;
- `base_compact_last20ms.png`;
- `base_ac_converter_voltages_last20ms.png`.

La lectura buscada no es que todas las senales sean perfectamente suaves. En un
conmutado PWM realista se espera textura pulsante en potencia, rama DC y
voltajes de polo. Lo importante es que la evolucion lenta del enlace DC y del
panel FV tenga sentido fisico.

## 4. Como defender el flujo

La defensa corta es:

1. Se calcula un punto de operacion del modelo promedio.
2. Se comparan las senales nominales en los puntos de operacion relevantes.
3. Ese punto inicializa el modelo conmutado.
4. El conmutado usa estados discretos del NPP, no una fuente ideal.
5. El panel FV se conserva mediante una curva no lineal \(v_{PV}(i_{PV})\).
6. Las figuras se toman al final de la corrida para mostrar regimen, no
   arranque.

## 5. Control normal con desacoplador

El control normal con desacoplador esta separado del benchmark:

```matlab
cd('/ruta/al/repositorio/LCDA_Convertidores/convertidores/npp-pv/matlab/control/decoupler')
run_npp_pv_decoupler_control
```

Este modulo no reemplaza el convertidor base. Sirve para estudiar el modelo
promedio en `dq`, el acoplamiento entre canales y la mejora que entrega el
desacoplador antes de pasar a extensiones mas exigentes.

## 6. Extensiones

Las extensiones deben respetar el orden:

1. Convertidor NPP FV base.
2. Control normal con desacoplador.
3. Control predictivo/MPC como extension futura.
4. Supervisor `abc`.
5. PLLs, filtros y ventana adaptativa.
6. Estudios de caso nominal, y luego corrientes desbalanceadas.

Cada extension debe mantener su propia carpeta de salida y no sobrescribir las
figuras del convertidor base.
