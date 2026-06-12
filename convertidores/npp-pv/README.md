# Modulo NPP FV

Modulo base del repositorio LCDA Convertidores para un convertidor trifasico
NPP con panel fotovoltaico. El foco inicial de este paquete es el convertidor
normal: modelo promedio, modelo conmutado, panel FV, enlace DC partido y
senales de verificacion. El control normal con desacoplador se deja como modulo
acoplable; los filtros y casos de corrientes desbalanceadas se tratan como
extensiones sobre esta base. Los PLLs reutilizables viven fuera del convertidor,
en `../../modulos/pll`, y este paquete solo conserva pruebas de acoplamiento.

## Alcance

Este paquete busca dejar disponible un punto de partida reproducible para:

- estudiar el convertidor NPP FV en modelo promedio y conmutado;
- verificar que el conmutado reproduce pulsos de rama DC, potencia instantanea
  pulsante, voltajes del convertidor y variables FV;
- conectar un control normal con desacoplador sin tocar el benchmark base;
- extender luego el banco hacia MPC, supervisor `abc`, PLLs, filtros y
  desbalances;
- documentar el modelo de forma suficientemente clara para defenderlo y
  reutilizarlo en el laboratorio.

No se versionan campanas pesadas ni archivos `.mat` grandes. GitHub debe
contener codigo, documentacion, figuras finales seleccionadas y tablas livianas.
Los artefactos completos se respaldan fuera de Git y se registran en
`artifacts/MANIFEST.md`.

## Estructura

```text
docs/
  auditoria_objetivo_txt.md     Checklist de cierre contra el objetivo .txt.
  convertidor_npp_fv.tex        Documento tecnico del modelo base.
  convertidor_npp_fv_base.tex   Documento standalone para renderizar PDF.
  figuras_estandar.md           Contrato visual de figuras tipo benchmark.
  guia_uso_codigo.md            Guia corta para correr y defender el codigo.
  trazabilidad_modelo.md  Convenciones tecnicas del modelo NPP FV.
matlab/
  common/                       Wrappers NPP FV para fuente angular PLL/control.
  converter/                    Nucleo NPP FV promedio/conmutado.
  control/
    decoupler/                  Control normal MIMO con desacoplador estatico.
  filter/
    lcl/                        Filtro LCL nominal promedio/conmutado.
  extensions/
    dc_link_balance/            Extension E2: enlace DC partido y punto neutro.
    decoupler_integral/         Extension E7: desacoplador e integral diagonal.
    exact_linearization/        Extension E11: linealizacion exacta local.
    fcs_mpc/                    Extension E13: evaluador FCS-MPC de un paso.
    feasibility/                Extension E1: region factible del NPP FV.
    frequency_mimo/             Extension E6: AGR, valores singulares y lugar.
    gain_scheduling/            Extension E9: Kd programado en q_s y vdc.
    incremental_energy/         Extension E10: energia incremental local.
    lcl_decoupler/              LCL promedio con control normal desacoplado.
    linearization_stability/    Extension E5: polos y estabilidad local.
    modulation_strategy/        Extension E3: tercer armonico vs minmax.
    pll_catalog/                Validacion NPP FV del catalogo comun PLL.
    pll_srf/                    SRF-PLL nominal red/PCC.
    state_observer/             Extension E8: estados, integrador y observador.
    mpc/                        Extension futura: control predictivo anclable.
    pll_supervisor/             Contrato para PLLs futuros y supervisor abc.
  studies/
    unbalanced_currents/        Extension futura: caso de desbalance.
references/
  external/                     PDF externo opcional para respaldo tecnico.
results_selected/
  csv/                          Tablas livianas seleccionadas.
  figures/                      Figuras finales seleccionadas.
artifacts/
  MANIFEST.md                   Registro de archivos pesados externos.
```

## Ejecucion base

Desde MATLAB:

```matlab
cd('/ruta/al/repositorio/LCDA_Convertidores/convertidores/npp-pv/matlab/converter')
report = run_lcda_npp_pv_base_benchmark();
```

La corrida genera una carpeta local `outputs/base_converter_benchmark/` con:

- resumen de estacionariedad;
- figura de ultimos ciclos;
- detalle de pulsos DC;
- figura compacta FV--DC;
- voltajes AC del convertidor.

Para generar figuras de senales por punto de operacion:

```matlab
cd('/ruta/al/repositorio/LCDA_Convertidores/convertidores/npp-pv/matlab/converter')
plot_npp_pv_operating_points
```

Este script genera lecturas nominales para \(q_s=\pm 5\) kVAr y
\(q_s=\pm 2\) kVAr:
voltajes de red, corrientes balanceadas, moduladoras, voltaje fundamental
aplicado, potencias y valores estacionarios FV/DC.

## Extension E1: factibilidad

Para generar el mapa de region factible del convertidor promedio:

```matlab
cd('/ruta/al/repositorio/LCDA_Convertidores/convertidores/npp-pv/matlab/extensions/feasibility')
plot_npp_pv_feasibility_region
```

El script barre \(q_s\) y \(v_{dc}\), verifica dominio del panel FV, rango del
boost y limite de modulacion con tercer armonico. La figura seleccionada queda
en `results_selected/figures/feasibility_qs_vdc_map.png`.

## Extension E2: enlace DC partido

Para comparar el enlace DC partido primero en modelo promedio y luego en
modelo conmutado:

```matlab
cd('/ruta/al/repositorio/LCDA_Convertidores/convertidores/npp-pv/matlab/extensions/dc_link_balance')
analyze_npp_pv_dc_link_balance
```

La extension evalua \(q_s=5\) kVAr capacitivo e inductivo, muestra solo la
fase `a` por tratarse de un caso balanceado, y exporta banderas de
estacionariedad para \(v_{dc}\), \(i_s^a\) y \(\delta v_{dc}\). En el caso
conmutado actual el nucleo queda estacionario en \(v_{dc}\) y corriente de
fase, mientras que \(\delta v_{dc}\) evidencia una deriva lenta que se deja
como extension de balance activo del punto neutro.

## Extension E3: modulacion

Para comparar inyeccion de tercer armonico y min--max en promedio y conmutado:

```matlab
cd('/ruta/al/repositorio/LCDA_Convertidores/convertidores/npp-pv/matlab/extensions/modulation_strategy')
analyze_npp_pv_modulation_strategy
```

La extension evalua \(q_s=5\) kVAr capacitivo e inductivo. En estos puntos
balanceados, ambos modos alcanzan el mismo valor maximo de \(|m|\); el punto
capacitivo queda cerca del limite y el inductivo conserva margen amplio. El
conmutado confirma estacionariedad en \(v_{dc}\) y amplitud ciclo a ciclo de
la corriente de fase `a`.

## Extension E5: linealizacion y estabilidad local

Para calcular polos del modelo promedio y barridos parametricos:

```matlab
cd('/ruta/al/repositorio/LCDA_Convertidores/convertidores/npp-pv/matlab/extensions/linearization_stability')
analyze_npp_pv_linearization_stability
```

La extension evalua los puntos balanceados \(q_s=\pm 5\) kVAr y
\(q_s=\pm 2\) kVAr, y barre \(q_s\), \(v_{dc}\) y \(R_{dc}\). El objetivo es
confirmar estabilidad local del promedio antes de usar esa linealizacion para
AGR, valores singulares, lugar caracteristico y desacopladores.

## Extension E6: analisis MIMO en frecuencia

Para evaluar AGR dinamico, valores singulares, condicionamiento y lugar
caracteristico:

```matlab
cd('/ruta/al/repositorio/LCDA_Convertidores/convertidores/npp-pv/matlab/extensions/frequency_mimo')
analyze_npp_pv_mimo_frequency
```

La extension compara \(q_s=5\) kVAr capacitivo e inductivo. Se calcula
\(K_d=H(0)^{-1}\), por lo que el desacoplo es valido en continua, pero el
AGR vuelve a mostrar acoplamiento dinamico al subir frecuencia. Esa figura es
la base para decidir hasta donde sirve el desacoplador estatico de E7.

## Extension E7: desacoplador e integral diagonal

Para cerrar el desacoplador estatico con simulacion promedio:

```matlab
cd('/ruta/al/repositorio/LCDA_Convertidores/convertidores/npp-pv/matlab/extensions/decoupler_integral')
analyze_npp_pv_decoupler_integral
```

La extension calcula \(H_0\), \(K_d=H_0^{-1}\), \(k_{cr}\), polos del sistema
aumentado y simula el salto \(q_s=5\to2\) kVAr capacitivo. La comparacion con
y sin \(K_d\) se interpreta como modelo promedio sin saturacion: con \(K_d\)
la respuesta usa menos margen de modulacion y queda dentro del limite de tercer
armonico.

## LCL + control normal

Para probar el desacoplador sobre el modelo promedio con LCL:

```matlab
cd('/ruta/al/repositorio/LCDA_Convertidores/convertidores/npp-pv/matlab/extensions/lcl_decoupler')
analyze_npp_pv_lcl_decoupler
analyze_npp_pv_lcl_decoupler_switched
```

El modulo usa como salidas la corriente de red y la corriente FV
`[i_g^d, i_g^q, i_PV]`. Compara dos saltos nominales:
`5 -> 2 kVAr` capacitivo y `-5 -> -2 kVAr` inductivo. La evidencia
seleccionada queda en `results_selected/csv/lcl_decoupler_summary.csv` y
`results_selected/figures/lcl_decoupler_cap_ind_evidence.png`. La lectura
actual es conservadora: con \(K_d\) ambos casos quedan estacionarios y dentro
del limite de modulacion; sin \(K_d\) el caso capacitivo excede el margen.

La validacion conmutada cerrada compara el mismo lazo PWM con LCL usando
\(K_d\) y usando \(K_d=I\). Exporta
`results_selected/csv/lcl_decoupler_switched_summary.csv` y
`results_selected/figures/lcl_decoupler_switched_cap_ind.png`. Tambien exporta
el detalle tipo benchmark `results_selected/figures/lcl_decoupler_switched_task_detail.png`
para la ultima ventana en regimen. En la corrida nominal actual, ambos modos
pasan `stationary_core`; con \(K_d\) el seguimiento es mas suave, mientras que
sin \(K_d\) aparece mayor oscilacion transitoria y la norma de modulacion llega
practicamente al limite \(2/\sqrt{3}\).

## Extension E8: control de estados y observador

Para verificar controlabilidad, observabilidad y un control local con
observador:

```matlab
cd('/ruta/al/repositorio/LCDA_Convertidores/convertidores/npp-pv/matlab/extensions/state_observer')
analyze_npp_pv_state_observer
```

Esta extension usa el modelo lineal promedio alrededor de \(q_s=5\) kVAr y
aplica un salto pequeno \(5\to4.5\) kVAr. Es una prueba local: sirve como base
para observadores y realimentacion de estados, pero no reemplaza la validacion
promedio/conmutada del convertidor completo.

## Extension E9: ganancia programada

Para construir una tabla local de \(K_d(q_s,v_{dc})\):

```matlab
cd('/ruta/al/repositorio/LCDA_Convertidores/convertidores/npp-pv/matlab/extensions/gain_scheduling')
analyze_npp_pv_gain_scheduling
```

La extension barre una grilla nominal en \(q_s\) y \(v_{dc}\), calcula
\(H_0\), \(K_d=H_0^{-1}\), \(k_{cr}\) y verifica que \(3k_{cr}/4\) sea Hurwitz
en cada nodo factible. La tabla sirve como base de interpolacion de ganancias;
la garantia global o conmutada queda fuera de esta prueba local.

## Extension E10: energia incremental local

Para evaluar \(\dot V\) alrededor del equilibrio promedio nominal:

```matlab
cd('/ruta/al/repositorio/LCDA_Convertidores/convertidores/npp-pv/matlab/extensions/incremental_energy')
analyze_npp_pv_incremental_energy
```

La extension usa \(q_s=5\) kVAr capacitivo y \(v_{dc}=650\) V, con entrada
promedio fija en el equilibrio. Mapea \(\dot V\) en cortes locales y verifica
la monotonicidad del panel FV. Es evidencia local del modelo promedio, no una
prueba global ni una validacion del conmutado controlado.

## Extension E11: linealizacion exacta entrada--salida

Para probar la linealizacion exacta local del modelo promedio:

```matlab
cd('/ruta/al/repositorio/LCDA_Convertidores/convertidores/npp-pv/matlab/extensions/exact_linearization')
analyze_npp_pv_exact_linearization
```

La extension usa las salidas \(y=[i_s^d,i_s^q,i_{PV}]^T\), calcula
\(A_y(x)^{-1}\) y simula un salto pequeno \(q_s=5\to4.5\) kVAr capacitivo. El
criterio de modulacion se revisa con la norma compatible con inyeccion de
tercer armonico. Es una prueba local promedio; el conmutado y las saturaciones
quedan como gate posterior.

## SRF-PLL nominal

Para comparar medicion de tension de red, tension PCC, PCC con rizado y filtro
de medicion:

```matlab
cd('/ruta/al/repositorio/LCDA_Convertidores/convertidores/npp-pv/matlab/extensions/pll_srf')
analyze_npp_pv_srf_pll
```

La extension usa el punto LCL promedio \(q_s=5\) kVAr capacitivo. El caso es
balanceado y nominal: el PLL engancha sobre la senal medida, y el resumen deja
cuantificado el desfase del PCC, el efecto de rizado en \(v_q\), y la reduccion
obtenida al filtrar la medicion. En la corrida nominal, el caso `PCC con rizado`
tiene `tail_frequency_error_rms_hz = 0.36`, mientras que
`PCC rizado filtrado` baja a `0.049`. No incluye todavia desbalances, CIGRE ni
eventos.

## Interfaz PLL/control y catalogo comun

Antes de implementar nuevas familias de PLL, el repositorio deja fijado el
contrato comun de fase y frecuencia:

Para verificar solo el contrato:

```matlab
cd('/ruta/al/repositorio/LCDA_Convertidores/convertidores/npp-pv/matlab/extensions/pll_supervisor')
analyze_npp_pv_pll_interface
```

La implementacion reusable vive en `../../modulos/pll/matlab/angle_source/`.
Este convertidor deja wrappers de compatibilidad en `matlab/common/` y entrega
siempre:

- `theta_grid`, `omega_grid`: fase y frecuencia fisica de la red o escenario;
- `theta_ctrl`, `omega_ctrl`: fase y frecuencia que ve el control;
- `voltage_scale`: escala de tension para eventos futuros;
- `pll_meta`: identificador de la topologia externa.

El catalogo reusable de PLLs esta fuera de este convertidor:

```text
../../modulos/pll/matlab/catalog/
```

La validacion de ese catalogo contra el NPP FV se corre con:

```matlab
cd('/ruta/al/repositorio/LCDA_Convertidores/convertidores/npp-pv/matlab/extensions/pll_catalog')
analyze_npp_pv_pll_catalog_coupling
```

Por ahora el modulo comun deja dos bloques discretos tomados como familias del
banco de avances: `RPLL` y `DSOGI-FLL`, ambos con `Ts_pll = 20 us` por defecto.
Ambos exportan un `pll_out` con `t`, `theta_hat`, `omega_hat`, `fhat_hz`,
`Ts_pll` y `meta`, y luego se convierten a `angle_source`. Las metricas del CSV
usan la convencion `referencia - estimado`, dejando el signo declarado en
`error_sign`. En la
corrida nominal, `RPLL` queda con `theta_tail_rms_deg = 0.0018` y
`freq_tail_rms_hz = 0.11`, mientras que `DSOGI-FLL` queda con
`theta_tail_rms_deg = 0.268` y `freq_tail_rms_hz = 0.00070`. El control normal
debe usar `theta_ctrl` para transformaciones `abc/dq` y modulacion, y
`omega_ctrl` para los terminos de desacoplo cruzado. DDSRF/FLL, FFDSOGI,
DSOGI+RC y Perez-RWF quedan como siguientes familias posibles.

## Extension E13: evaluador FCS-MPC

Para enumerar candidatos del conmutado NPP FV en un paso de prediccion:

```matlab
cd('/ruta/al/repositorio/LCDA_Convertidores/convertidores/npp-pv/matlab/extensions/fcs_mpc')
analyze_npp_pv_fcs_mpc_candidates
```

La extension evalua los \(3^3\cdot2=54\) candidatos de estado NPP y boost
alrededor del punto nominal \(q_s=5\) kVAr. Exporta costos, restricciones,
seguimiento de corriente, punto neutro y esfuerzo de conmutacion. Es el bloque
base para MPC conmutado; no cierra todavia un lazo con horizonte ni reemplaza
el control normal.

## Estado de integracion

La matriz liviana `results_selected/csv/extension_validation_matrix.csv`
resume el estado de E1--E13. La lectura corta es:

- base NPP FV, LCL y figuras tipo benchmark: validadas para caso nominal balanceado;
- control promedio, desacoplador, observador y ganancia programada: validados
  localmente;
- SRF-PLL, interfaz PLL/control, dos PLLs acoplables y FCS-MPC: disponibles como
  gates nominales anclables;
- modelo unificado completo: pendiente de cierre con lazo cerrado, eventos,
  desbalances, CIGRE y validacion conmutada completa.

## Control normal con desacoplador

El modulo de control con desacoplador queda separado del nucleo:

```matlab
cd('/ruta/al/repositorio/LCDA_Convertidores/convertidores/npp-pv/matlab/control/decoupler')
run_npp_pv_decoupler_control
```

Este script trabaja con el modelo promedio en ejes `dq`, calcula un
desacoplador estatico y compara la respuesta con y sin desacoplo. Su rol en el
repositorio es entregar un control normal reutilizable antes de subir a MPC.

## Criterio de aceptacion

El convertidor base se considera util para extensiones si, en la ventana final
de simulacion, se observan:

- equilibrio promedio calculado antes del conmutado para la misma referencia;
- enlace DC acotado y sin deriva relevante;
- potencia FV y potencia procesada con textura pulsante compatible con PWM;
- corrientes de rama DC pulsantes;
- voltajes AC del convertidor consistentes con los estados de conmutacion;
- variables FV dentro de rango fisico.

El benchmark base seleccionado usa `q_s = 5 kVAr` capacitivo, no el caso de
maxima modulacion. La evidencia queda en
`results_selected/csv/base_converter_stationarity_summary.csv`, donde el caso
nominal debe marcar `stationary_core = true`. Para casos balanceados se acepta
mostrar solo fase `a` si el CSV confirma estacionariedad y el texto declara que
la simulacion es nominal.

Si este criterio falla, no se debe usar el modelo para concluir sobre control
con desacoplador, MPC, PLLs, filtros o corrientes desbalanceadas.

## Figuras recomendadas

Para una revision rapida en GitHub, usar este orden:

1. Modelo promedio y puntos de operacion.
2. Modelo conmutado en regimen.
3. Filtro LCL promedio/conmutado.
4. Control normal con desacoplador.

El contrato visual queda fijado en
[`docs/figuras_estandar.md`](docs/figuras_estandar.md). Las figuras nuevas de
otros puntos de operacion deben conservar esos paneles y nombres de senales.

### Modelo promedio

![Mapa de factibilidad E1](results_selected/figures/feasibility_qs_vdc_map.png)

![Enlace DC promedio E2](results_selected/figures/dc_link_average_cap_ind_one_phase.png)

![Modulacion promedio E3](results_selected/figures/modulation_average_cap_ind_modes.png)

![Linealizacion y estabilidad E5](results_selected/figures/linearization_stability_e5.png)

![Analisis MIMO en frecuencia E6](results_selected/figures/mimo_frequency_e6.png)

![Desacoplador integral E7](results_selected/figures/decoupler_integral_e7.png)

![Control de estados y observador E8](results_selected/figures/state_observer_e8.png)

![Ganancia programada E9](results_selected/figures/gain_scheduling_e9.png)

![Energia incremental E10](results_selected/figures/incremental_energy_e10.png)

![Linealizacion exacta E11](results_selected/figures/exact_linearization_e11.png)

![SRF PLL E12](results_selected/figures/srf_pll_e12.png)

![FCS MPC E13](results_selected/figures/fcs_mpc_e13.png)

![Punto nominal 5 kVAr capacitivo](results_selected/figures/operating_point_cap_5kvar.png)

![Punto nominal 2 kVAr capacitivo](results_selected/figures/operating_point_cap_2kvar.png)

![Punto nominal 2 kVAr inductivo](results_selected/figures/operating_point_ind_2kvar.png)

![Punto nominal 5 kVAr inductivo](results_selected/figures/operating_point_ind_5kvar.png)

Estas figuras muestran los puntos nominales del modelo promedio. Las
moduladoras usan por defecto `third_harmonic`. Tambien queda habilitado el modo
`minmax`, equivalente al desplazamiento min--max de secuencia cero. Se
comparan las senales de compensacion capacitiva e inductiva antes de pasar al
conmutado.

### Modelo conmutado

![Enlace DC conmutado E2](results_selected/figures/dc_link_switched_cap_ind_one_phase.png)

![Modulacion conmutada E3](results_selected/figures/modulation_switched_cap_ind_modes.png)

![Resumen nominal del convertidor NPP FV conmutado](results_selected/figures/base_compact_last20ms.png)

`base_compact_last20ms.png` es la figura principal del conmutado: en una sola
ventana muestra moduladoras, estados NPP, corrientes AC, corrientes de rama DC,
rama FV-boost y potencias instantaneas. Es la validacion visual para confirmar
que el caso nominal esta en regimen y que las senales pulsantes tienen sentido
fisico.

![Detalle tipo benchmark de rama DC y potencias](results_selected/figures/base_dc_pulse_detail_last20ms.png)

`base_dc_pulse_detail_last20ms.png` conserva la lectura tipo benchmark:
`i_{dcp}`, `i_{dcn}`, corriente de diodo, potencia activa pulsante y potencia
reactiva en el ultimo ciclo.

### Filtro LCL

![LCL promedio E4](results_selected/figures/lcl_average_cap_ind_one_phase.png)

![LCL conmutado E4](results_selected/figures/lcl_switched_cap_ind_one_phase.png)

![LCL promedio 5 kVAr capacitivo](results_selected/figures/lcl_operating_point_cap_5kvar.png)

![LCL conmutado 5 kVAr capacitivo](results_selected/figures/lcl_switched_cap_5kvar.png)

![Detalle tipo benchmark del LCL conmutado 5 kVAr capacitivo](results_selected/figures/lcl_switched_cap_5kvar_task_detail.png)

El modulo LCL separa corriente de red, corriente del convertidor, corriente del
capacitor y tension PCC. El conmutado usa la portadora sincronizada
`72 f_n = 3.6 kHz` del NPP base. Las figuras E4 son la vista estandar:
promedio y conmutado, puntos capacitivo e inductivo, y solo fase `a` para el
caso balanceado.

### Control normal

![Respuesta del control normal con desacoplador](results_selected/figures/decoupler_response_075_kcrit.png)

`decoupler_response_075_kcrit.png` es la figura principal del control normal:
muestra el cambio de referencia a 20 ms con \(k_c=3/4 k_{cr}\), incluyendo
moduladoras, salidas del integrador, corrientes controladas, enlace DC,
variables FV, potencia y reactiva.

## Uso LCDA

Este modulo queda como base del laboratorio para docencia, comparacion de
controladores y estudios de sincronizacion. Los trabajos particulares pueden
usar este paquete como banco funcional, manteniendo una base comun del LCDA para
modelos, figuras y resultados seleccionados.
