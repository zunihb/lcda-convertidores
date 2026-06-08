# TODO indice definitivo Manual NPP FV - LCDA

Este archivo es el contrato de reordenamiento del manual. La regla editorial
principal es ordenar por planta, no por herramienta: primero se cierra el
convertidor NPP FV nominal sin LCL; despues se agrega el filtro LCL y se
repite solamente lo que cambia; al final quedan uso del codigo, validacion
global, extensiones y apendices.

## Estado global

- [x] Reordenar el `.tex` para seguir este indice.
- [x] Mantener toda la informacion tecnica existente, moviendola a su bloque
  correcto.
- [x] Separar capitulos mixtos actuales en secciones nominales y secciones LCL.
- [ ] Convertir conclusiones principales a parrafos, no tablas.
- [x] Verificar que no reaparezcan etiquetas visibles tipo `E11:`,
  `Extension E`, `compuerta`, `Mathcad` ni `tarea`.
- [x] Compilar PDF y revisar visualmente indice, figuras y captions.
- [x] Ejecutar `git diff --check`.
- [ ] Commit y push a `main`.

## Parte I. Fundamentos comunes

### 1. Proposito, alcance y forma de lectura

- [ ] Definir objetivo del manual.
- [ ] Declarar que la version trabaja con operacion nominal balanceada.
- [ ] Declarar que no se implementa MPC.
- [ ] Explicar que el manual se lee en dos bloques: nominal sin LCL y luego
  LCL.
- [ ] Reemplazar `compuerta` por `criterio de aceptacion`, `condicion de
  validez` o `dominio admisible`.
- [ ] Referenciar archivos principales del repositorio.
- Origen actual: capitulo 1 y partes del capitulo 8.
- Evidencia requerida: ninguna simulacion; revision editorial del PDF.

### 2. Topologia NPP FV y convenciones comunes

- [ ] Incluir circuito de referencia.
- [ ] Definir variables electricas y sentidos de corriente.
- [ ] Definir transformada `abc-dq0` invariante en potencia.
- [ ] Definir convencion visual de coseno y colores.
- [ ] Definir `p_s`, `q_s` y signo capacitivo/inductivo.
- [ ] Definir curva `v_PV(i_PV)`.
- [ ] Definir rama boost y enlace DC partido a nivel de convencion.
- [ ] Definir norma fisica de modulacion `||m||_fis`.
- [ ] Definir casos nominales `q_s = +/-5 kVAr`, `+/-2 kVAr` y recorrido
  `5 -> 2 -> 1 -> -1 -> -2 kVAr`.
- Origen actual: capitulos 2, 4, 9, 10 y 11.
- Evidencia requerida: figuras de topologia, curva FV y mapa factible.

## Parte II. Convertidor NPP FV nominal sin LCL

### 3. Modelo promedio del convertidor nominal sin LCL

- [ ] Definir `x_b=[i_s^d i_s^q v_dc i_PV]^T`.
- [ ] Definir `u_b=[m_r^d m_r^q m_b]^T`.
- [ ] Definir perturbaciones y convencion unica de `J`.
- [ ] Presentar ecuaciones promedio sin `i_r`, `i_g` ni `v_pcc`.
- [ ] Presentar ecuaciones de equilibrio.
- [ ] Validar puntos `q_s = +/-5 kVAr` y `+/-2 kVAr`.
- [ ] Cerrar con conclusion en parrafo: que valida el promedio, que no valida
  y que exige antes de pasar al conmutado.
- Origen actual: capitulo 3 y parte del capitulo 13.
- Evidencia requerida: `operating_points_summary.csv`,
  `operating_point_*kvar.png`.

### 4. Region de operacion y factibilidad del convertidor nominal

- [ ] Definir `Omega_op`.
- [ ] Explicar limite del panel FV.
- [ ] Separar rama de baja corriente y rama de alta corriente.
- [ ] Explicar limite de rama boost.
- [ ] Explicar limite de modulacion.
- [ ] Mostrar mapa de operacion en funcion de `p_s` y `q_s`.
- [ ] Justificar seleccion de la rama nominal del panel.
- [ ] Definir criterio de aceptacion de punto de operacion.
- Origen actual: capitulo 9.
- Evidencia requerida: `feasibility_qs_vdc_map.png`,
  `feasibility_region_summary.csv`.

### 5. Enlace DC partido y punto neutro en el convertidor nominal

- [ ] Definir `v_dc1`, `v_dc2`, `v_dc` y `delta v_dc`.
- [ ] Relacionar modelo promedio y modelo conmutado.
- [ ] Explicar corrientes hacia el enlace DC.
- [ ] Explicar balance energetico del enlace.
- [ ] Definir alcance de la regulacion del punto neutro.
- [ ] Cerrar con criterio de validez del enlace partido.
- Origen actual: capitulo 10.
- Evidencia requerida: `dc_link_average_cap_ind_one_phase.png`,
  `dc_link_switched_cap_ind_one_phase.png`.

### 6. Modelo conmutado NPP FV nominal

- [ ] Definir estados del modelo conmutado.
- [ ] Definir estados de conmutacion del inversor NPP.
- [ ] Definir portadoras positiva y negativa.
- [ ] Definir moduladoras en fase.
- [ ] Mantener inyeccion de tercer armonico habilitada.
- [ ] Mantener estrategia min-max habilitada.
- [ ] Definir PWM de rama boost.
- [ ] Confirmar `f_sw,r = 3.6 kHz` y `f_sw,b = 4.0 kHz`.
- [ ] Comparar promedio versus conmutado.
- [ ] Incluir figura benchmark nominal.
- [ ] Cerrar con conclusion en parrafo basada en la figura.
- Origen actual: capitulos 4 y 11.
- Evidencia requerida: `base_compact_last20ms.png`,
  `base_ac_converter_voltages_last20ms.png`,
  `base_dc_pulse_detail_last20ms.png`.

### 7. Linealizacion local y estabilidad del convertidor nominal

- [ ] Definir equilibrio usado para linealizar.
- [ ] Definir variaciones `Delta x`, `Delta u`, `Delta y`.
- [ ] Presentar matrices `A`, `B`, `C`, `D` nominales.
- [ ] Reportar polos del modelo linealizado.
- [ ] Aplicar criterio Hurwitz local.
- [ ] Incluir barridos parametricos nominales.
- [ ] Cerrar con alcance de estabilidad local.
- Origen actual: parte nominal del capitulo 13.
- Evidencia requerida: `linearization_stability_e5.png`,
  `linearization_*summary.csv`.

### 8. Analisis MIMO en frecuencia del convertidor nominal

- [ ] Seleccionar entradas y salidas nominales.
- [ ] Definir `H(s)` y `H_0`.
- [ ] Analizar interaccion entre canales.
- [ ] Reportar valores singulares y condicionamiento.
- [ ] Explicar lectura fisica del acoplamiento.
- [ ] Cerrar justificando el desacoplador estatico.
- Origen actual: parte nominal del capitulo 14.
- Evidencia requerida: `mimo_frequency_e6.png`,
  `mimo_frequency_summary.csv`.

### 9. Desacoplador estatico e integral diagonal del convertidor nominal

- [ ] Explicar rol del desacoplador estatico.
- [ ] Calcular `K_d = H_0^{-1}`.
- [ ] Presentar sistema desacoplado aproximado.
- [ ] Presentar integradores diagonales.
- [ ] Presentar sistema aumentado nominal.
- [ ] Reportar polos de lazo cerrado.
- [ ] Verificar saturacion de moduladoras y boost.
- [ ] Validar en promedio y conmutado.
- [ ] Cerrar con conclusion en parrafo, no tabla.
- Origen actual: capitulo 7 y parte nominal del capitulo 15.
- Evidencia requerida: `decoupler_integral_e7.png`,
  `decoupler_comparison_with_without.png`,
  `decoupler_integral_summary.csv`.

### 10. Control de estados y observador del convertidor nominal

- [ ] Presentar control de estados con integradores.
- [ ] Revisar controlabilidad nominal.
- [ ] Revisar observabilidad nominal.
- [ ] Presentar diseno del observador.
- [ ] Presentar control basado en observador solo si queda validado.
- [ ] Separar candidatos no cerrados de resultados certificados.
- [ ] Cerrar con conclusion en parrafo.
- Origen actual: parte nominal del capitulo 17 y secciones del capitulo 22.
- Evidencia requerida: `state_observer_e8.png`,
  `state_observer_summary.csv`.

### 11. Analisis no lineal del convertidor nominal

- [ ] Presentar modelo no lineal nominal.
- [ ] Presentar funcion candidata de Lyapunov.
- [ ] Presentar energia incremental nominal.
- [ ] Interpretar estabilidad local.
- [ ] Explicar limitaciones por saturacion y conmutacion.
- [ ] Relacionar con linealizacion local.
- [ ] Cerrar con conclusion en parrafo.
- Origen actual: parte nominal del capitulo 19.
- Evidencia requerida: `incremental_energy_e10.png`,
  `incremental_energy_summary.csv`.

### 12. Linealizacion exacta via realimentacion del convertidor nominal

- [ ] Separar linealizacion entrada-estado de entrada-salida.
- [ ] Presentar salidas candidatas nominales.
- [ ] Calcular grado relativo.
- [ ] Explicar dinamica interna.
- [ ] Presentar linealizacion entrada-salida aplicable.
- [ ] Verificar compatibilidad con limites fisicos.
- [ ] Listar candidatas aceptadas y descartadas.
- [ ] Cerrar con conclusion en parrafo.
- Origen actual: parte nominal del capitulo 20.
- Evidencia requerida: `exact_linearization_e11.png`,
  `exact_linearization_output_choices_e11.png`,
  `exact_state_base_simulation_e11.png`.

### 13. SRF-PLL nominal sin LCL

- [ ] Explicar rol del PLL nominal.
- [ ] Usar senal medida en red ideal/base.
- [ ] Presentar modelo SRF-PLL.
- [ ] Definir `delta = theta_s - hat(theta)`.
- [ ] Presentar marco sincronico estimado.
- [ ] Acoplar con el convertidor nominal.
- [ ] Validar nominalmente el PLL.
- [ ] Cerrar con conclusion: entrega sincronizacion nominal, no red debil.
- Origen actual: parte nominal del capitulo 21.
- Evidencia requerida: `srf_pll_e12.png`, `srf_pll_summary.csv`.

### 14. Cierre del convertidor nominal sin LCL

- [ ] Resumir modelo nominal.
- [ ] Resumir factibilidad.
- [ ] Resumir conmutacion.
- [ ] Resumir estabilidad local.
- [ ] Resumir MIMO y desacoplador.
- [ ] Resumir analisis no lineal.
- [ ] Resumir PLL nominal.
- [ ] Declarar que queda aprobado antes de agregar LCL.
- Origen actual: cierres dispersos de capitulos 3 a 21.
- Evidencia requerida: ninguna nueva; conclusion editorial.

## Parte III. Convertidor NPP FV con filtro LCL

### 15. Extension fisica con filtro LCL

- [ ] Explicar motivacion del LCL.
- [ ] Diferenciar convertidor nominal y convertidor con LCL.
- [ ] Definir `i_r`, `i_g` y `v_pcc`.
- [ ] Presentar modelo en `abc`.
- [ ] Presentar modelo en `dq`.
- [ ] Explicar relacion entre corriente del convertidor y corriente de red.
- Origen actual: capitulos 5 y 12.
- Evidencia requerida: figuras de separacion `i_r/i_g/v_pcc`.

### 16. Modelo promedio y equilibrio con LCL

- [ ] Definir estados, entradas y perturbaciones LCL.
- [ ] Presentar ecuaciones promedio en `dq`.
- [ ] Presentar equilibrio con LCL.
- [ ] Comparar `i_r` versus `i_g`.
- [ ] Definir potencias medidas en red.
- [ ] Comparar con equilibrio nominal sin LCL.
- [ ] Cerrar con conclusion en parrafo.
- Origen actual: capitulo 12 y parte LCL del capitulo 13.
- Evidencia requerida: `lcl_operating_point_*kvar.png`,
  `lcl_average_cap_ind_one_phase.png`.

### 17. Region de operacion con LCL y salidas alternativas

- [ ] Heredar dominio fisico nominal.
- [ ] Agregar restricciones por resonancia LCL.
- [ ] Explicar salida `y_1=[i_r^d i_r^q i_PV]^T`.
- [ ] Explicar salida `y_2=[i_g^d i_g^q i_PV]^T`.
- [ ] Definir criterio para elegir salida regulada.
- [ ] Cerrar explicando por que controlar `i_r` no equivale a controlar `i_g`.
- Origen actual: capitulo 12 y parte LCL del capitulo 20.
- Evidencia requerida: salidas alternativas y resumen de validacion LCL.

### 18. Modelo conmutado NPP FV con LCL

- [ ] Definir estados conmutados LCL.
- [ ] Reutilizar PWM definido en el capitulo 6.
- [ ] Explicar corrientes de enlace DC con LCL.
- [ ] Mostrar `i_r`, `i_g` y `v_pcc` en conmutado.
- [ ] Comparar promedio-conmutado LCL.
- [ ] Incluir figura benchmark LCL.
- [ ] Cerrar con conclusion en parrafo.
- Origen actual: capitulo 12 y validaciones LCL del capitulo 7.
- Evidencia requerida: `lcl_switched_*kvar.png`,
  `lcl_switched_cap_ind_one_phase.png`.

### 19. Linealizacion local y estabilidad con LCL

- [ ] Definir equilibrio LCL para linealizar.
- [ ] Presentar `A_LCL`, `B_LCL`, `C_LCL`, `D_LCL`.
- [ ] Reportar polos electricos del LCL.
- [ ] Analizar resonancia y amortiguamiento.
- [ ] Presentar sistema aumentado con integradores.
- [ ] Aplicar criterio Hurwitz local con LCL.
- [ ] Cerrar con conclusion en parrafo.
- Origen actual: parte LCL del capitulo 13.
- Evidencia requerida: linealizacion LCL y sistema aumentado.

### 20. Analisis MIMO en frecuencia con LCL

- [ ] Definir matriz de transferencia LCL.
- [ ] Comparar MIMO usando `i_r`.
- [ ] Comparar MIMO usando `i_g`.
- [ ] Reportar valores singulares y resonancia.
- [ ] Reportar condicionamiento cerca de la frecuencia resonante.
- [ ] Cerrar con implicancias para desacoplador LCL.
- Origen actual: parte LCL del capitulo 14.
- Evidencia requerida: MIMO LCL o figura nueva si el actual no separa salidas.

### 21. Desacoplador estatico e integral diagonal con LCL

- [ ] Definir `H_{0,LCL}`.
- [ ] Calcular `K_{d,LCL}`.
- [ ] Comparar desacoplador usando `i_r`.
- [ ] Comparar desacoplador usando `i_g`.
- [ ] Presentar integradores y sistema aumentado LCL.
- [ ] Validar promedio LCL.
- [ ] Validar conmutado LCL.
- [ ] Verificar que no excite el LCL.
- [ ] Cerrar con conclusion en parrafo.
- Origen actual: secciones LCL del capitulo 7 y capitulo 15.
- Evidencia requerida: `lcl_decoupler_cap_ind_evidence.png`,
  `lcl_decoupler_switched_cap_ind.png`.

### 22. Control de estados y observador con LCL

- [ ] Presentar control de estados con integradores sobre LCL.
- [ ] Revisar controlabilidad LCL.
- [ ] Definir mediciones disponibles.
- [ ] Revisar observabilidad LCL.
- [ ] Presentar observador integrado.
- [ ] Presentar control basado en observador solo con su nivel de certificacion.
- [ ] Validar con `i_r`, `i_g` y `v_pcc`.
- [ ] Cerrar con conclusion en parrafo.
- Origen actual: parte LCL del capitulo 17 y secciones del capitulo 22.
- Evidencia requerida: `state_observer_lcl_e8.png`,
  `unified_lcl_observer_*.png`.

### 23. Analisis no lineal con LCL

- [ ] Presentar modelo no lineal LCL.
- [ ] Presentar energia almacenada en `L_f`, `C_f`, `L_g` y enlace DC.
- [ ] Presentar energia incremental LCL.
- [ ] Presentar Lyapunov local con LCL.
- [ ] Explicar limitaciones por resonancia y saturacion.
- [ ] Comparar con caso nominal.
- [ ] Cerrar con conclusion en parrafo.
- Origen actual: parte LCL del capitulo 19 y seccion de Lyapunov LCL del
  capitulo 22.
- Evidencia requerida: `incremental_energy_e10.png` o figura LCL especifica.

### 24. Linealizacion exacta via realimentacion con LCL

- [ ] Presentar planteamiento entrada-estado con LCL.
- [ ] Presentar salidas candidatas usando `i_r`.
- [ ] Presentar salidas candidatas usando `i_g`.
- [ ] Calcular grado relativo.
- [ ] Explicar dinamica interna.
- [ ] Presentar entrada-salida con LCL.
- [ ] Verificar saturacion y dominio fisico.
- [ ] Cerrar con conclusion: herramienta promedio, no cierre conmutado
  automatico.
- Origen actual: parte LCL del capitulo 20.
- Evidencia requerida: `exact_lcl_switched_validation_e11.png`,
  `exact_state_lcl_constructive_e11.png`.

### 25. SRF-PLL en PCC con LCL

- [ ] Explicar diferencia entre PLL nominal y PLL en PCC.
- [ ] Definir medicion de `v_pcc`.
- [ ] Definir opcion `v_pcc` filtrada.
- [ ] Presentar modelo SRF-PLL acoplado al LCL.
- [ ] Definir error angular y marco estimado.
- [ ] Comparar red ideal versus PCC.
- [ ] Validar nominalmente el PLL con LCL.
- [ ] Cerrar con conclusion en parrafo.
- Origen actual: parte LCL del capitulo 21.
- Evidencia requerida: `lcl_pll_coupling_summary.csv`,
  `pll_catalog_coupling_summary.csv`.

### 26. Diseno integrado de controladores con LCL

- [ ] Definir matriz nominal de puntos de diseno.
- [ ] Presentar modelo electrico integrado.
- [ ] Presentar equilibrio y linealizacion integrada.
- [ ] Presentar desacoplador estatico integrado.
- [ ] Presentar control de estados con integradores.
- [ ] Presentar observador integrado.
- [ ] Presentar control basado en observador.
- [ ] Presentar cascada DC y referencia de corriente.
- [ ] Presentar control del boost e `i_PV`.
- [ ] Incluir bateria de simulaciones.
- [ ] Definir criterios de aprobacion LCL.
- [ ] Cerrar con conclusion en parrafo.
- Origen actual: capitulo 22.
- Evidencia requerida: figuras `unified_lcl_*.png` y CSV asociados.

### 27. Cierre del convertidor con LCL

- [ ] Resumir modelo LCL.
- [ ] Resumir factibilidad.
- [ ] Resumir conmutacion.
- [ ] Resumir MIMO y desacoplador.
- [ ] Resumir observador.
- [ ] Resumir analisis no lineal.
- [ ] Resumir PLL en PCC.
- [ ] Comparar nominal versus LCL.
- Origen actual: cierres dispersos de capitulos LCL.
- Evidencia requerida: ninguna nueva; conclusion editorial.

## Parte IV. Implementacion, validacion global y extensiones

### 28. Uso del codigo

- [ ] Mover uso del codigo al final.
- [ ] Describir estructura del repositorio.
- [ ] Separar scripts nominales, LCL, control, observadores y PLL.
- [ ] Listar figuras que se deben conservar.
- [ ] Explicar como regenerar resultados.
- Origen actual: capitulo 6 y apendices.
- Evidencia requerida: comandos verificados.

### 29. Validacion global del manual

- [ ] Definir criterios de aceptacion del convertidor nominal.
- [ ] Definir criterios de aceptacion del convertidor con LCL.
- [ ] Definir criterios de aceptacion del PLL.
- [ ] Definir criterios de aceptacion del control con observador.
- [ ] Incluir checklist final promedio.
- [ ] Incluir checklist final conmutado.
- [ ] Ubicar recorrido multipunto como validacion global o evidencia final de
  rutas, no como interrupcion temprana.
- Origen actual: capitulo 8 y seccion de recorrido comun.
- Evidencia requerida: `operating_profiles_comparison.png`,
  `operating_profile_base_exact_io.png`,
  `operating_profile_base_decoupler.png`,
  `operating_profile_lcl_decoupler.png`,
  `operating_profiles_summary.csv`.

### 30. Trabajo futuro

- [ ] Mover discretizacion completa si no queda cerrada como resultado.
- [ ] Mover retardo digital si no queda completamente validado.
- [ ] Mover saturacion dura avanzada.
- [ ] Mover redes no ideales.
- [ ] Mover casos desbalanceados.
- [ ] Mover red CIGRE.
- [ ] Mover supervisores y proteccion.
- Origen actual: capitulo 16, capitulo 23 y notas futuras.
- Evidencia requerida: ninguna nueva.

## Apendices

### A. Resumen de parametros

- [ ] Consolidar parametros AC.
- [ ] Consolidar parametros DC.
- [ ] Consolidar parametros FV.
- [ ] Consolidar parametros LCL.
- [ ] Consolidar parametros de control.
- [ ] Consolidar parametros PLL.

### B. Derivaciones matematicas auxiliares

- [ ] Transformada invariante en potencia.
- [ ] Potencias en `dq`.
- [ ] Norma fisica de modulacion.
- [ ] Derivacion del modelo promedio nominal.
- [ ] Derivacion del modelo LCL.

### C. Scripts MATLAB

- [ ] Convertidor nominal promedio.
- [ ] Convertidor nominal conmutado.
- [ ] Region de operacion.
- [ ] Linealizacion y polos.
- [ ] MIMO.
- [ ] Desacoplador.
- [ ] Observador.
- [ ] LCL.
- [ ] PLL.

### D. Figuras estandar

- [ ] Figuras del modelo promedio.
- [ ] Figuras del modelo conmutado.
- [ ] Figuras MIMO.
- [ ] Figuras de control.
- [ ] Figuras PLL.
- [ ] Figuras finales para memoria.

## Orden de ejecucion recomendado

1. [ ] Crear copia de trabajo del `.tex` antes de mover capitulos.
2. [x] Reordenar solo titulos y bloques grandes, sin editar matematicas.
3. [x] Compilar y revisar que no se rompan referencias.
4. [x] Migrar contenido nominal a capitulos 3--14.
5. [x] Compilar y revisar indice.
6. [x] Migrar contenido LCL a capitulos 15--27.
7. [x] Compilar y revisar indice.
8. [x] Mover codigo, validacion global, futuro y apendices.
9. [ ] Agregar conclusiones en parrafo al final de cada capitulo tecnico.
10. [ ] Revisar figuras/captions contra CSV reales.
11. [ ] Ejecutar simulaciones faltantes solo cuando el capitulo que las usa ya
    este ubicado.
12. [ ] Compilar PDF final, revisar visualmente y hacer commit.
