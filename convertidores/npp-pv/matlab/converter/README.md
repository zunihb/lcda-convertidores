# Nucleo MATLAB: convertidor NPP FV

Esta carpeta contiene el nucleo minimo del paquete: un convertidor NPP
trifasico con enlace DC partido y panel fotovoltaico no ideal. El objetivo es
tener una base confiable antes de agregar control predictivo, PLLs o escenarios
de desbalance.

## Archivo principal

```matlab
report = run_lcda_npp_pv_base_benchmark();
```

El script realiza cuatro pasos:

1. Define parametros electricos y de conmutacion.
2. Calcula un punto de operacion promedio mediante ecuaciones algebraicas.
3. Usa ese punto para inicializar el modelo conmutado.
4. Exporta resumen y figuras de la ventana final.

## Modelo incluido

- Corrientes AC: \(i_a\), \(i_b\), \(i_c\).
- Enlace DC partido: \(v_{dc,1}\), \(v_{dc,2}\).
- Panel FV no ideal: \(v_{PV}(i_{PV})\), \(i_{PV}\), \(p_{PV}\).
- Estados de conmutacion NPP por fase.
- Rama boost simplificada para alimentar el enlace DC.

## Regla de uso

Este script es una compuerta de sanidad. Si no se observan pulsos de rama DC,
potencia instantanea pulsante y voltajes AC coherentes, no corresponde avanzar
a MPC/PLL con esos parametros.
