# Figuras estandar del NPP FV

Este archivo fija el contrato visual del convertidor. Cada nuevo punto de
operacion o extension debe mantener estas lecturas antes de agregar figuras
extra. La idea es que el laboratorio pueda comparar casos sin reaprender el
orden de las senales.

## Orden minimo de revision

1. Modelo promedio del punto de operacion.
2. Modelo conmutado tipo benchmark.
3. Voltajes AC del convertidor.
4. Si hay LCL, separacion red/convertidor/PCC y detalle tipo benchmark.

## Figura tipo benchmark

La figura tipo benchmark usa siempre los ultimos 20 ms en regimen y cuatro paneles:

1. Corrientes de rama DC del inversor: \(i_{dcp}\), \(i_{dcn}\).
2. Corriente de diodo de la rama boost: \(i_D\).
3. Potencia activa instantanea: \(p_s\).
4. Magnitud de potencia reactiva instantanea: \(|q_s|\).

Nombres actuales:

- `base_dc_pulse_detail_last20ms.png`: NPP FV conmutado base.
- `lcl_switched_*_task_detail.png`: NPP FV conmutado con LCL para cada punto.
- `lcl_decoupler_switched_task_detail.png`: NPP FV conmutado con LCL y
  control normal cerrado, comparando los puntos nominales capacitivo e
  inductivo en régimen.

## Figura de senales promedio

Cada punto promedio debe mostrar:

- voltajes de red;
- corrientes balanceadas;
- moduladoras con `third_harmonic` por defecto o `minmax` para comparar la
  inyeccion de secuencia cero;
- voltaje fundamental aplicado por el convertidor;
- potencias \(p_s\), \(q_s\);
- variables FV/DC.

Nombres actuales:

- `operating_point_cap_5kvar.png`
- `operating_point_cap_2kvar.png`
- `operating_point_ind_2kvar.png`
- `operating_point_ind_5kvar.png`

## Figura LCL

Cuando el caso incluye LCL, se debe separar explicitamente:

- corriente de red \(i_g^{abc}\);
- corriente del convertidor \(i_r^{abc}\);
- tension PCC \(v_{pcc}^{abc}\);
- moduladoras con el modo de secuencia cero seleccionado y estado NPP;
- enlace DC y reactiva.

Nombres actuales:

- `lcl_switched_cap_5kvar.png`
- `lcl_switched_cap_2kvar.png`
- `lcl_switched_ind_2kvar.png`
- `lcl_switched_ind_5kvar.png`

## Convenciones fijas

- Caso nominal primero: corrientes balanceadas, red ideal balanceada.
- Portadora del inversor: \(72 f_n = 3.6\) kHz para \(f_n = 50\) Hz.
- El factor 72 se mantiene porque es par y multiplo de 3.
- La moduladora `abc` deja dos modos habilitados: `third_harmonic` y `minmax`.
- En modo `minmax`, \(m_0=(\max(m_r)+\min(m_r))/2\), como desplazamiento min--max de secuencia cero.
- Las figuras se toman al final de la simulacion para mostrar regimen.
- No se reemplaza una figura estandar por una figura nueva; las figuras nuevas
  se agregan como evidencia complementaria.
