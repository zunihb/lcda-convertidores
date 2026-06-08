# Resultados seleccionados

Esta carpeta guarda solo evidencia liviana para inspeccion rapida en GitHub.
No reemplaza las campanas completas ni los archivos `.mat`.

## Contenido actual

- Figura principal del convertidor base:
  `figures/base_compact_last20ms.png`.
- Figura principal del control normal con desacoplador:
  `figures/decoupler_response_075_kcrit.png`.
- `csv/base_converter_stationarity_summary.csv`: resumen numerico de la ventana
  final del benchmark base en `q_s = 5 kVAr` capacitivo, con error de
  reactiva, deriva ciclo a ciclo y banderas `stationary_*`.
- `csv/operating_points_summary.csv`: resumen numerico de los puntos nominales
  capacitivos e inductivos.
- `csv/lcl_operating_points_summary.csv`: resumen del LCL promedio.
- `csv/lcl_switched_summary.csv`: resumen del LCL conmutado con compuertas de
  estacionariedad en \(v_{dc}\), \(i_g^a\) e \(i_r^a\).
- `csv/feasibility_region_summary.csv`: resumen del barrido E1 de factibilidad.
- `csv/feasibility_nominal_points.csv`: verificación E1 de los puntos nominales.
- `csv/dc_link_average_summary.csv`: resumen E2 del enlace DC partido en
  modelo promedio.
- `csv/dc_link_switched_summary.csv`: resumen E2 del enlace DC partido en
  modelo conmutado y compuertas de estacionariedad.
- `csv/modulation_average_summary.csv`: resumen E3 de margen de modulación
  para tercer armónico y min--max.
- `csv/modulation_switched_summary.csv`: resumen E3 conmutado y compuertas de
  estacionariedad por estrategia de secuencia cero.
- `csv/linearization_nominal_summary.csv`: polos dominantes, abscisa espectral
  y compuerta Hurwitz de E5 para los puntos nominales.
- `csv/linearization_qs_scan.csv`: barrido E5 de estabilidad local en
  \(q_s\).
- `csv/linearization_vdc_scan.csv`: barrido E5 de estabilidad local ante
  variación de \(v_{dc}\).
- `csv/linearization_rdc_scan.csv`: barrido E5 de estabilidad local ante
  variación de \(R_{dc}\).
- `csv/mimo_frequency_summary.csv`: resumen E6 de AGR fuera de diagonal,
  condicionamiento y efecto de \(K_d=H(0)^{-1}\).
- `csv/decoupler_integral_summary.csv`: resumen E7 de \(H_0\), \(K_d\),
  \(k_{cr}\), Lyapunov y errores del salto \(5\to2\) kVAr.
- `csv/lcl_decoupler_summary.csv`: resumen del control normal con
  desacoplador sobre el modelo promedio LCL en saltos capacitivos e
  inductivos.
- `csv/lcl_decoupler_switched_summary.csv`: resumen de la validación conmutada
  cerrada con LCL, comparando \(K_d\) contra \(K_d=I\), margen de modulación,
  \(v_{dc}\), punto neutro y compuertas `stationary_*`.
- `csv/state_observer_summary.csv`: resumen E8 de controlabilidad,
  observabilidad, polos de estado+integrador y observador.
- `csv/gain_scheduling_summary.csv`: resumen E9 de nodos factibles,
  condición de \(H_0\), \(k_{cr}\), compuerta local y búsqueda LMI de una
  matriz de Lyapunov común.
- `csv/gain_scheduling_grid.csv`: grilla E9 para \(K_d(q_s,v_{dc})\) y métricas
  por nodo.
- `csv/incremental_energy_summary.csv`: resumen E10 de \(\dot V\),
  monotonicidad FV y nube local alrededor del equilibrio.
- `csv/exact_linearization_summary.csv`: resumen E11 de seguimiento
  entrada--salida, condición de \(A_y\), \(v_{dc}\) interno y margen de
  modulación.
- `csv/srf_pll_summary.csv`: resumen E12 de SRF-PLL nominal midiendo red, PCC
  promedio, PCC con rizado y medición filtrada.
- `csv/pll_interface_contract.csv`: contrato liviano entre PLL y control; valida
  que `oracle` y una traza externa `pll_out` entregan fase/frecuencia acoplables.
- `csv/pll_catalog_coupling_summary.csv`: acople nominal de `RPLL` y
  `DSOGI-FLL` discretos, con `Ts_pll = 20 us`, al contrato comun `pll_out`.
- `csv/lcl_pll_coupling_summary.csv`: compuerta nominal LCL con control
  cerrado usando `angle_source`; `oracle` y `RPLL` pasan como fuentes de control
  listas, mientras `DSOGI-FLL` queda acoplable pero no aprobado como baseline
  cerrado en esta corrida.
- `csv/fcs_mpc_summary.csv`: artefacto E13 guardado del evaluador FCS-MPC de un
  paso; queda fuera del cierre actual.
- `csv/fcs_mpc_candidates.csv`: tabla E13 con los 54 candidatos NPP+boost,
  costos, restricciones y predicciones; no usar de momento como conclusión del
  manual.
- `csv/extension_validation_matrix.csv`: matriz liviana de evidencia por
  extensión, con artefacto seleccionado y compuerta pendiente.
- `figures/feasibility_qs_vdc_map.png`: mapa E1 de factibilidad en \(q_s\) y
  \(v_{dc}\).
- `figures/dc_link_average_cap_ind_one_phase.png`: E2 promedio para puntos
  capacitivo e inductivo, mostrando solo fase `a`.
- `figures/dc_link_switched_cap_ind_one_phase.png`: E2 conmutado en ventana
  final para puntos capacitivo e inductivo.
- `figures/modulation_average_cap_ind_modes.png`: E3 promedio, tercer armónico
  vs min--max para puntos capacitivo e inductivo.
- `figures/modulation_switched_cap_ind_modes.png`: E3 conmutado en ventana
  final para los mismos puntos y modos.
- `figures/linearization_stability_e5.png`: E5, polos nominales y barridos de
  abscisa espectral en \(q_s\), \(v_{dc}\) y \(R_{dc}\).
- `figures/mimo_frequency_e6.png`: E6, AGR dinámico, valores singulares,
  condicionamiento y lugar característico para puntos capacitivo e inductivo.
- `figures/decoupler_integral_e7.png`: E7, margen de estabilidad del
  integrador, polos aumentados y comparación promedio con/sin \(K_d\).
- `figures/lcl_decoupler_cap_ind_evidence.png`: LCL promedio con control
  normal desacoplado para puntos capacitivos e inductivos.
- `figures/lcl_decoupler_switched_cap_ind.png`: LCL conmutado cerrado con y sin
  desacoplador para saltos capacitivos e inductivos.
- `figures/lcl_decoupler_switched_task_detail.png`: detalle tipo benchmark del LCL
  conmutado cerrado con \(K_d\), usando la última ventana en régimen.
- `figures/state_observer_e8.png`: E8, control de estados local con integrador,
  convergencia del observador y uso de modulación.
- `figures/gain_scheduling_e9.png`: E9, mapa de \(K_d\), \(k_{cr}\), condición
  de \(H_0\) y nodos aceptados.
- `figures/incremental_energy_e10.png`: E10, cortes locales de \(\dot V\),
  monotonicidad del panel FV y nube de perturbaciones.
- `figures/exact_linearization_e11.png`: E11, respuesta local con
  linealización exacta entrada--salida del modelo promedio.
- `figures/srf_pll_e12.png`: E12, enganche de SRF-PLL balanceado, sensibilidad
  a medición PCC con rizado y reducción con filtro de medición.
- `figures/fcs_mpc_e13.png`: E13, ranking de candidatos FCS-MPC de un paso;
  artefacto futuro fuera de esta entrega.
- `figures/operating_point_cap_5kvar.png`: punto promedio capacitivo 5 kVAr.
- `figures/operating_point_cap_2kvar.png`: punto promedio capacitivo 2 kVAr.
- `figures/operating_point_ind_2kvar.png`: punto promedio inductivo 2 kVAr.
- `figures/operating_point_ind_5kvar.png`: punto promedio inductivo 5 kVAr.
- `figures/lcl_operating_point_cap_5kvar.png`: LCL promedio capacitivo 5 kVAr.
- `figures/lcl_average_cap_ind_one_phase.png`: E4 LCL promedio para puntos
  capacitivo e inductivo, mostrando solo fase `a`.
- `figures/lcl_switched_cap_ind_one_phase.png`: E4 LCL conmutado para puntos
  capacitivo e inductivo, mostrando solo fase `a`.
- `figures/lcl_operating_point_cap_2kvar.png`: LCL promedio capacitivo 2 kVAr.
- `figures/lcl_operating_point_ind_2kvar.png`: LCL promedio inductivo 2 kVAr.
- `figures/lcl_operating_point_ind_5kvar.png`: LCL promedio inductivo 5 kVAr.
- `figures/lcl_switched_cap_5kvar.png`: LCL conmutado capacitivo 5 kVAr.
- `figures/lcl_switched_cap_2kvar.png`: LCL conmutado capacitivo 2 kVAr.
- `figures/lcl_switched_ind_2kvar.png`: LCL conmutado inductivo 2 kVAr.
- `figures/lcl_switched_ind_5kvar.png`: LCL conmutado inductivo 5 kVAr.
- `figures/lcl_switched_cap_5kvar_task_detail.png`: detalle tipo benchmark LCL
  capacitivo 5 kVAr.
- `figures/lcl_switched_cap_2kvar_task_detail.png`: detalle tipo benchmark LCL
  capacitivo 2 kVAr.
- `figures/lcl_switched_ind_2kvar_task_detail.png`: detalle tipo benchmark LCL
  inductivo 2 kVAr.
- `figures/lcl_switched_ind_5kvar_task_detail.png`: detalle tipo benchmark LCL
  inductivo 5 kVAr.
- `figures/base_dc_pulse_detail_last20ms.png`: detalle de pulsos DC.
- `figures/base_compact_last20ms.png`: lectura compacta FV--DC.
- `figures/base_ac_converter_voltages_last20ms.png`: voltajes AC del
  convertidor.
- `figures/decoupler_kcrit_poles.png`: barrido de `k_c` y polos para estimar
  `k_cr`.
- `figures/decoupler_response_075_kcrit.png`: respuesta con desacoplador y
  `k_c = 3/4 k_cr`.
- `figures/decoupler_response_100_kcrit.png`: respuesta con desacoplador en el
  borde critico.
- `figures/decoupler_comparison_with_without.png`: comparacion con y sin
  desacoplador.

Las figuras completas y datos crudos deben registrarse en
`artifacts/MANIFEST.md` cuando se congelen como artefactos externos.
