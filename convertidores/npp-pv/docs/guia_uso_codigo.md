# Guia de uso del codigo

## 1. Convertidor base

El primer archivo que se debe correr es:

```matlab
run_lcda_npp_pv_base_benchmark
```

Este script resuelve un punto de operacion, inicializa el NPP FV y simula el
modelo conmutado durante una ventana larga respecto del periodo electrico. Las
figuras se construyen sobre los ultimos ciclos para evitar confundir arranque
numerico con regimen.

## 2. Que mirar primero

Antes de usar cualquier extension, revisar:

- `base_converter_stationarity_summary.csv`;
- `base_dc_pulse_detail_last20ms.png`;
- `base_compact_last20ms.png`;
- `base_ac_converter_voltages_last20ms.png`.

La lectura buscada no es que todas las senales sean perfectamente suaves. En un
conmutado PWM realista se espera textura pulsante en potencia, rama DC y
voltajes de polo. Lo importante es que la evolucion lenta del enlace DC y del
panel FV tenga sentido fisico.

## 3. Como defender el flujo

La defensa corta es:

1. Se calcula un punto de operacion del modelo promedio.
2. Ese punto inicializa el modelo conmutado.
3. El conmutado usa estados discretos del NPP, no una fuente ideal.
4. El panel FV se conserva mediante una curva no lineal \(v_{PV}(i_{PV})\).
5. Las figuras se toman al final de la corrida para mostrar regimen, no
   arranque.

## 4. Extensiones

Las extensiones deben respetar el orden:

1. Convertidor NPP FV base.
2. Control predictivo/MPC.
3. Supervisor `abc`.
4. PLLs y ventana adaptativa.
5. Estudios de corrientes desbalanceadas.

Cada extension debe mantener su propia carpeta de salida y no sobrescribir las
figuras del convertidor base.
