# Auditoria del objetivo del .txt

Este documento cruza el objetivo de continuidad del manual con el estado actual
del paquete `convertidores/npp-pv`. La regla de lectura es conservadora: una
extension queda como evidencia disponible solo si tiene al menos script, CSV
seleccionado y figura seleccionada, o si se declara explicitamente como
arquitectura pendiente.

## Compuerta base

La base del repositorio es el convertidor NPP FV nominal. No es MPC y no es un
caso desbalanceado. La compuerta tecnica queda:

1. Calcular el punto de operacion del modelo promedio.
2. Simular despues el modelo conmutado con la misma referencia.
3. Usar figuras solo de la ventana final en regimen.
4. Mantener inyeccion de tercer armonico habilitada por defecto.
5. Usar `q_s = 5 kVAr` como caso principal, no el maximo de modulacion.
6. Para casos balanceados, aceptar una fase si el CSV confirma estacionariedad.

Evidencia actual:

- Script: `chapters/ch03_modelo_promedio_nominal/matlab/run_lcda_npp_pv_base_benchmark.m`.
- CSV: `chapters/ch03_modelo_promedio_nominal/csv/base_converter_stationarity_summary.csv`.
- Figuras:
  - `chapters/ch03_modelo_promedio_nominal/figures/base_dc_pulse_detail_last20ms.png`.
  - `chapters/ch03_modelo_promedio_nominal/figures/base_ac_converter_voltages_last20ms.png`.
  - `chapters/ch03_modelo_promedio_nominal/figures/base_compact_last20ms.png`.
- Resultado auditado: `q_s = 5000 VAR`, `|q_s| medio = 5134.64 VAR`,
  error relativo `2.69 %` y `stationary_core = 1`.

## Trazabilidad por extension

En la tabla, los nombres de scripts se refieren a los archivos dentro de
`chapters/chXX_*/matlab/`, los CSV a `chapters/chXX_*/csv/` y las figuras a
`chapters/chXX_*/figures/`, salvo cuando se indica una ruta completa.

| Bloque | Requisito del objetivo | Evidencia actual | Estado |
| --- | --- | --- | --- |
| Base | Modelo promedio antes del conmutado, caso nominal balanceado. | `plot_npp_pv_operating_points.m`, `run_lcda_npp_pv_base_benchmark.m`, `operating_points_summary.csv`, `base_converter_stationarity_summary.csv`. | Cubierto como compuerta base. |
| LCL | Separar corriente de red, corriente del convertidor y tension PCC. | `run_npp_pv_lcl_operating_points.m`, `run_npp_pv_lcl_switched_benchmark.m`, `lcl_switched_summary.csv`, `lcl_switched_cap_ind_one_phase.png`. | Cubierto para caso nominal capacitivo/inductivo. |
| Desacoplador | Incluir control normal con desacoplador, separado del conmutado base. | `run_npp_pv_decoupler_control.m`, `decoupler_integral_summary.csv`, `decoupler_integral_e7.png`. | Cubierto como modulo promedio local. |
| LCL + control | Probar el control normal sobre salidas de red del LCL. | `analyze_npp_pv_lcl_decoupler.m`, `analyze_npp_pv_lcl_decoupler_switched.m`, `lcl_decoupler_summary.csv`, `lcl_decoupler_switched_summary.csv`, `lcl_decoupler_switched_cap_ind.png`, `lcl_decoupler_switched_task_detail.png`. | Cubierto en promedio y conmutado cerrado nominal, comparando \(K_d\) y \(K_d=I\), con detalle tipo benchmark; faltan casos no ideales. |
| E1 | Region de operacion, factibilidad y puntos de equilibrio. | `plot_npp_pv_feasibility_region.m`, `feasibility_region_summary.csv`, `feasibility_qs_vdc_map.png`. | Cubierto en promedio. |
| E2 | Enlace DC partido y punto neutro. | `analyze_npp_pv_dc_link_balance.m`, `dc_link_switched_summary.csv`, `dc_link_switched_cap_ind_one_phase.png`. | Cubierto para nominal balanceado; queda balance activo. |
| E3 | Tercer armonico y min-max como opciones habilitadas. | `analyze_npp_pv_modulation_strategy.m`, `modulation_switched_summary.csv`, `modulation_switched_cap_ind_modes.png`. | Cubierto en promedio y conmutado. |
| E4 | LCL en dq y salidas alternativas `i_r`, `i_g`, `v_pcc`. | `analyze_npp_pv_*` LCL en manual, `lcl_switched_summary.csv`, `lcl_average_cap_ind_one_phase.png`. | Cubierto para una fase balanceada. |
| E5 | Linealizacion, polos y estabilidad local. | `analyze_npp_pv_linearization_stability.m`, `linearization_nominal_summary.csv`, `linearization_stability_e5.png`. | Cubierto localmente. |
| E6 | Analisis MIMO: AGR, valores singulares y lugar caracteristico. | `analyze_npp_pv_mimo_frequency.m`, `mimo_frequency_summary.csv`, `mimo_frequency_e6.png`. | Cubierto. |
| E7 | Desacoplador estatico e integral diagonal. | `analyze_npp_pv_decoupler_integral.m`, `decoupler_integral_summary.csv`, `decoupler_integral_e7.png`. | Cubierto sin saturacion. |
| E8 | Control de estados y observador. | `analyze_npp_pv_state_observer.m`, `state_observer_summary.csv`, `state_observer_e8.png`. | Cubierto localmente. |
| E9 | Ganancia programada sobre region de operacion. | `analyze_npp_pv_gain_scheduling.m`, `gain_scheduling_grid.csv`, `gain_scheduling_summary.csv`, `gain_scheduling_e9.png`. | Cubierto como grilla local; se agrego busqueda LMI de Lyapunov comun y no se encontro certificado para los 1349 nodos aceptados. |
| E10 | Energia incremental y Lyapunov no lineal. | `analyze_npp_pv_incremental_energy.m`, `incremental_energy_summary.csv`, `incremental_energy_e10.png`. | Cubierto como prueba local; no global. |
| E11 | Linealizacion exacta entrada-salida. | `analyze_npp_pv_exact_linearization.m`, `exact_linearization_summary.csv`, `exact_linearization_e11.png`. | Cubierto localmente; falta conmutado/saturacion. |
| E12 | PLL nominal con marco sincronico estimado. | `analyze_npp_pv_srf_pll.m`, `srf_pll_summary.csv`, `srf_pll_e12.png`. | Cubierto como gate nominal con medicion red/PCC, rizado y filtro; faltan eventos/CIGRE. |
| E12-IF | Preparar acople comun de PLL/control. | `modulos/pll/matlab/angle_source/lcda_make_angle_source.m`, wrappers NPP en `common/matlab/`, `analyze_npp_pv_pll_interface.m`, `pll_interface_contract.csv`, `lcl_pll_coupling_summary.csv`. | Cubierto como contrato de acople y compuerta cerrada nominal: `oracle` y `RPLL` pasan con `control_angle_ready=1`; `DSOGI-FLL` queda acoplable, pero no como baseline cerrado. |
| E12-PLLCAT | Dejar otros PLLs en GitHub y acoplables al convertidor. | `modulos/pll/matlab/catalog/lcda_pll_rpll_discrete.m`, `modulos/pll/matlab/catalog/lcda_pll_dsogi_fll_discrete.m`, `analyze_npp_pv_pll_catalog_coupling.m`, `pll_catalog_coupling_summary.csv`. | Cerrado para esta entrega con `RPLL` y `DSOGI-FLL` discretos a `Ts_pll=20 us`; el catalogo reusable queda fuera de `convertidores/`; DDSRF, FFDSOGI, DSOGI+RC y Perez-RWF quedan inventariados para etapa posterior. |
| E13 | MPC del conmutado como extension futura anclable. | `analyze_npp_pv_fcs_mpc_candidates.m`, `fcs_mpc_summary.csv`, `fcs_mpc_candidates.csv`, `fcs_mpc_e13.png`. | Fuera del cierre actual. Se conserva como artefacto, pero no se trabajara de momento. |
| Final | Modelo unificado NPP FV + LCL + PLL + observador + control. | Manual, capitulo "Modelo unificado e integracion por capas"; `extension_validation_matrix.csv`. | Definido como arquitectura centrada en control normal y PLL; no incluye cierre predictivo. |

## Criterios que no se deben relajar

- No usar figuras de maxima modulacion como benchmark base.
- No mezclar desbalances, CIGRE o eventos antes de aprobar la compuerta nominal.
- No presentar el desacoplador estatico como estabilidad global.
- No presentar E13 como MPC cerrado; por ahora es un evaluador de candidatos.
- No concluir sobre PLLs con senales no estacionarias o con puntos de operacion
  distintos entre promedio y conmutado.
- No presentar el contrato `pll_out` como prueba de desempeno robusto; solo es el
  puerto comun. Los PLLs del catalogo son bloques acoplables iniciales.

## Siguiente paso recomendado

Con esta entrega el siguiente avance natural ya no es el predictivo: es subir el
acople LCL + control normal + PLL desde el caso nominal hacia casos no ideales:

1. Mantener `theta_ctrl` para Park/modulacion y `omega_ctrl` para desacoplo
   cruzado del control.
2. Mantener `stationary_core = 1`, margen de modulacion y deriva pequena de
   `v_dc1-v_dc2`.
3. Probar eventos no nominales o redes CIGRE.
4. Mantener DDSRF, FFDSOGI, DSOGI+RC y Perez-RWF como nuevos miembros del
   catalogo, no como requisito de cierre de esta tanda.
