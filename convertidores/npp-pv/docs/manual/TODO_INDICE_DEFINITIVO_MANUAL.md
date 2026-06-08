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
- [x] Convertir conclusiones principales a parrafos, no tablas.
- [x] Verificar que no reaparezcan etiquetas visibles tipo `E11:`,
  `Extension E`, `compuerta`, `Mathcad` ni `tarea`.
- [x] Compilar PDF y revisar visualmente indice, figuras y captions.
- [x] Ejecutar `git diff --check`.
- [x] Commit y push a `main`.

## Parte I. Fundamentos comunes

### 1. Proposito, alcance y forma de lectura

- [x] Definir objetivo del manual.
- [x] Declarar que la version trabaja con operacion nominal balanceada.
- [x] Declarar que no se implementa MPC.
- [x] Explicar que el manual se lee en dos bloques: nominal sin LCL y luego
  LCL.
- [x] Reemplazar `compuerta` por `criterio de aceptacion`, `condicion de
  validez` o `dominio admisible`.
- [x] Referenciar archivos principales del repositorio.
- Origen actual: capitulo 1 y partes del capitulo 8.
- Evidencia requerida: ninguna simulacion; revision editorial del PDF.

### 2. Topologia NPP FV y convenciones comunes

- [x] Incluir circuito de referencia.
- [x] Definir variables electricas y sentidos de corriente.
- [x] Definir transformada `abc-dq0` invariante en potencia.
- [x] Definir convencion visual de coseno y colores.
- [x] Definir `p_s`, `q_s` y signo capacitivo/inductivo.
- [x] Definir curva `v_PV(i_PV)`.
- [x] Definir rama boost y enlace DC partido a nivel de convencion.
- [x] Definir norma fisica de modulacion `||m||_fis`.
- [x] Definir casos nominales `q_s = +/-5 kVAr`, `+/-2 kVAr` y recorrido
  `5 -> 2 -> 1 -> -1 -> -2 kVAr`.
- Origen actual: capitulos 2, 4, 9, 10 y 11.
- Evidencia requerida: figuras de topologia, curva FV y mapa factible.

## Parte II. Convertidor NPP FV nominal sin LCL

### 3. Modelo promedio del convertidor nominal sin LCL

- [x] Definir `x_b=[i_s^d i_s^q v_dc i_PV]^T`.
- [x] Definir `u_b=[m_r^d m_r^q m_b]^T`.
- [x] Definir perturbaciones y convencion unica de `J`.
- [x] Presentar ecuaciones promedio sin `i_r`, `i_g` ni `v_pcc`.
- [x] Presentar ecuaciones de equilibrio.
- [x] Validar puntos `q_s = +/-5 kVAr` y `+/-2 kVAr`.
- [x] Cerrar con conclusion en parrafo: que valida el promedio, que no valida
  y que exige antes de pasar al conmutado.
- Origen actual: capitulo 3 y parte del capitulo 13.
- Evidencia requerida: `operating_points_summary.csv`,
  `operating_point_*kvar.png`.

### 4. Region de operacion y factibilidad del convertidor nominal

- [x] Definir `Omega_op`.
- [x] Explicar limite del panel FV.
- [x] Separar rama de baja corriente y rama de alta corriente.
- [x] Explicar limite de rama boost.
- [x] Explicar limite de modulacion.
- [x] Mostrar mapa de operacion en funcion de `p_s` y `q_s`.
- [x] Justificar seleccion de la rama nominal del panel.
- [x] Definir criterio de aceptacion de punto de operacion.
- Origen actual: capitulo 9.
- Evidencia requerida: `feasibility_qs_vdc_map.png`,
  `feasibility_region_summary.csv`.

### 5. Enlace DC partido y punto neutro en el convertidor nominal

- [x] Definir `v_dc1`, `v_dc2`, `v_dc` y `delta v_dc`.
- [x] Relacionar modelo promedio y modelo conmutado.
- [x] Explicar corrientes hacia el enlace DC.
- [x] Explicar balance energetico del enlace.
- [x] Definir alcance de la regulacion del punto neutro.
- [x] Cerrar con criterio de validez del enlace partido.
- Origen actual: capitulo 10.
- Evidencia requerida: `dc_link_average_cap_ind_one_phase.png`,
  `dc_link_switched_cap_ind_one_phase.png`.

### 6. Modelo conmutado NPP FV nominal

- [x] Definir estados del modelo conmutado.
- [x] Definir estados de conmutacion del inversor NPP.
- [x] Definir portadoras positiva y negativa.
- [x] Definir moduladoras en fase.
- [x] Mantener inyeccion de tercer armonico habilitada.
- [x] Mantener estrategia min-max habilitada.
- [x] Definir PWM de rama boost.
- [x] Confirmar `f_sw,r = 3.6 kHz` y `f_sw,b = 4.0 kHz`.
- [x] Comparar promedio versus conmutado.
- [x] Incluir figura benchmark nominal.
- [x] Cerrar con conclusion en parrafo basada en la figura.
- Origen actual: capitulos 4 y 11.
- Evidencia requerida: `base_compact_last20ms.png`,
  `base_ac_converter_voltages_last20ms.png`,
  `base_dc_pulse_detail_last20ms.png`.

### 7. Linealizacion local y estabilidad del convertidor nominal

- [x] Definir equilibrio usado para linealizar.
- [x] Definir variaciones `Delta x`, `Delta u`, `Delta y`.
- [x] Presentar matrices `A`, `B`, `C`, `D` nominales.
- [x] Reportar polos del modelo linealizado.
- [x] Aplicar criterio Hurwitz local.
- [x] Incluir barridos parametricos nominales.
- [x] Cerrar con alcance de estabilidad local.
- Origen actual: parte nominal del capitulo 13.
- Evidencia requerida: `linearization_stability_e5.png`,
  `linearization_*summary.csv`.

### 8. Analisis MIMO en frecuencia del convertidor nominal

- [x] Seleccionar entradas y salidas nominales.
- [x] Definir `H(s)` y `H_0`.
- [x] Analizar interaccion entre canales.
- [x] Reportar valores singulares y condicionamiento.
- [x] Explicar lectura fisica del acoplamiento.
- [x] Cerrar justificando el desacoplador estatico.
- Origen actual: parte nominal del capitulo 14.
- Evidencia requerida: `mimo_frequency_e6.png`,
  `mimo_frequency_summary.csv`.

### 9. Desacoplador estatico e integral diagonal del convertidor nominal

- [x] Explicar rol del desacoplador estatico.
- [x] Calcular `K_d = H_0^{-1}`.
- [x] Presentar sistema desacoplado aproximado.
- [x] Presentar integradores diagonales.
- [x] Presentar sistema aumentado nominal.
- [x] Reportar polos de lazo cerrado.
- [x] Verificar saturacion de moduladoras y boost.
- [x] Validar en promedio y conmutado.
- [x] Cerrar con conclusion en parrafo, no tabla.
- Origen actual: capitulo 7 y parte nominal del capitulo 15.
- Evidencia requerida: `decoupler_integral_e7.png`,
  `decoupler_comparison_with_without.png`,
  `decoupler_integral_summary.csv`.

### 10. Control de estados y observador del convertidor nominal

- [x] Presentar control de estados con integradores.
- [x] Revisar controlabilidad nominal.
- [x] Revisar observabilidad nominal.
- [x] Presentar diseno del observador.
- [x] Presentar control basado en observador solo si queda validado.
- [x] Separar candidatos no cerrados de resultados certificados.
- [x] Cerrar con conclusion en parrafo.
- Origen actual: parte nominal del capitulo 17 y secciones del capitulo 22.
- Evidencia requerida: `state_observer_e8.png`,
  `state_observer_summary.csv`.

### 11. Analisis no lineal del convertidor nominal

- [x] Presentar modelo no lineal nominal.
- [x] Presentar funcion candidata de Lyapunov.
- [x] Presentar energia incremental nominal.
- [x] Interpretar estabilidad local.
- [x] Explicar limitaciones por saturacion y conmutacion.
- [x] Relacionar con linealizacion local.
- [x] Cerrar con conclusion en parrafo.
- Origen actual: parte nominal del capitulo 19.
- Evidencia requerida: `incremental_energy_e10.png`,
  `incremental_energy_summary.csv`.

### 12. Linealizacion exacta via realimentacion del convertidor nominal

- [x] Separar linealizacion entrada-estado de entrada-salida.
- [x] Presentar salidas candidatas nominales.
- [x] Calcular grado relativo.
- [x] Explicar dinamica interna.
- [x] Presentar linealizacion entrada-salida aplicable.
- [x] Verificar compatibilidad con limites fisicos.
- [x] Listar candidatas aceptadas y descartadas.
- [x] Cerrar con conclusion en parrafo.
- Origen actual: parte nominal del capitulo 20.
- Evidencia requerida: `exact_linearization_e11.png`,
  `exact_linearization_output_choices_e11.png`,
  `exact_state_base_simulation_e11.png`.

### 13. SRF-PLL nominal sin LCL

- [x] Explicar rol del PLL nominal.
- [x] Usar senal medida en red ideal/base.
- [x] Presentar modelo SRF-PLL.
- [x] Definir `delta = theta_s - hat(theta)`.
- [x] Presentar marco sincronico estimado.
- [x] Acoplar con el convertidor nominal.
- [x] Validar nominalmente el PLL.
- [x] Cerrar con conclusion: entrega sincronizacion nominal, no red debil.
- Origen actual: parte nominal del capitulo 21.
- Evidencia requerida: `srf_pll_e12.png`, `srf_pll_summary.csv`.

### 14. Cierre del convertidor nominal sin LCL

- [x] Resumir modelo nominal.
- [x] Resumir factibilidad.
- [x] Resumir conmutacion.
- [x] Resumir estabilidad local.
- [x] Resumir MIMO y desacoplador.
- [x] Resumir analisis no lineal.
- [x] Resumir PLL nominal.
- [x] Declarar que queda aprobado antes de agregar LCL.
- Origen actual: cierres dispersos de capitulos 3 a 21.
- Evidencia requerida: ninguna nueva; conclusion editorial.

## Parte III. Convertidor NPP FV con filtro LCL

### 15. Extension fisica con filtro LCL

- [x] Explicar motivacion del LCL.
- [x] Diferenciar convertidor nominal y convertidor con LCL.
- [x] Definir `i_r`, `i_g` y `v_pcc`.
- [x] Presentar modelo en `abc`.
- [x] Presentar modelo en `dq`.
- [x] Explicar relacion entre corriente del convertidor y corriente de red.
- Origen actual: capitulos 5 y 12.
- Evidencia requerida: figuras de separacion `i_r/i_g/v_pcc`.

### 16. Modelo promedio y equilibrio con LCL

- [x] Definir estados, entradas y perturbaciones LCL.
- [x] Presentar ecuaciones promedio en `dq`.
- [x] Presentar equilibrio con LCL.
- [x] Comparar `i_r` versus `i_g`.
- [x] Definir potencias medidas en red.
- [x] Comparar con equilibrio nominal sin LCL.
- [x] Cerrar con conclusion en parrafo.
- Origen actual: capitulo 12 y parte LCL del capitulo 13.
- Evidencia requerida: `lcl_operating_point_*kvar.png`,
  `lcl_average_cap_ind_one_phase.png`.

### 17. Region de operacion con LCL y salidas alternativas

- [x] Heredar dominio fisico nominal.
- [x] Agregar restricciones por resonancia LCL.
- [x] Explicar salida `y_1=[i_r^d i_r^q i_PV]^T`.
- [x] Explicar salida `y_2=[i_g^d i_g^q i_PV]^T`.
- [x] Definir criterio para elegir salida regulada.
- [x] Cerrar explicando por que controlar `i_r` no equivale a controlar `i_g`.
- Origen actual: capitulo 12 y parte LCL del capitulo 20.
- Evidencia requerida: salidas alternativas y resumen de validacion LCL.

### 18. Modelo conmutado NPP FV con LCL

- [x] Definir estados conmutados LCL.
- [x] Reutilizar PWM definido en el capitulo 6.
- [x] Explicar corrientes de enlace DC con LCL.
- [x] Mostrar `i_r`, `i_g` y `v_pcc` en conmutado.
- [x] Comparar promedio-conmutado LCL.
- [x] Incluir figura benchmark LCL.
- [x] Cerrar con conclusion en parrafo.
- Origen actual: capitulo 12 y validaciones LCL del capitulo 7.
- Evidencia requerida: `lcl_switched_*kvar.png`,
  `lcl_switched_cap_ind_one_phase.png`.

### 19. Linealizacion local y estabilidad con LCL

- [x] Definir equilibrio LCL para linealizar.
- [x] Presentar `A_LCL`, `B_LCL`, `C_LCL`, `D_LCL`.
- [x] Reportar polos electricos del LCL.
- [x] Analizar resonancia y amortiguamiento.
- [x] Presentar sistema aumentado con integradores.
- [x] Aplicar criterio Hurwitz local con LCL.
- [x] Cerrar con conclusion en parrafo.
- Origen actual: parte LCL del capitulo 13.
- Evidencia requerida: linealizacion LCL y sistema aumentado.

### 20. Analisis MIMO en frecuencia con LCL

- [x] Definir matriz de transferencia LCL.
- [x] Comparar MIMO usando `i_r`.
- [x] Comparar MIMO usando `i_g`.
- [x] Reportar valores singulares y resonancia.
- [x] Reportar condicionamiento cerca de la frecuencia resonante.
- [x] Cerrar con implicancias para desacoplador LCL.
- Origen actual: parte LCL del capitulo 14.
- Evidencia requerida: MIMO LCL o figura nueva si el actual no separa salidas.

### 21. Desacoplador estatico e integral diagonal con LCL

- [x] Definir `H_{0,LCL}`.
- [x] Calcular `K_{d,LCL}`.
- [x] Comparar desacoplador usando `i_r`.
- [x] Comparar desacoplador usando `i_g`.
- [x] Presentar integradores y sistema aumentado LCL.
- [x] Validar promedio LCL.
- [x] Validar conmutado LCL.
- [x] Verificar que no excite el LCL.
- [x] Cerrar con conclusion en parrafo.
- Origen actual: secciones LCL del capitulo 7 y capitulo 15.
- Evidencia requerida: `lcl_decoupler_cap_ind_evidence.png`,
  `lcl_decoupler_switched_cap_ind.png`.

### 22. Control de estados y observador con LCL

- [x] Presentar control de estados con integradores sobre LCL.
- [x] Revisar controlabilidad LCL.
- [x] Definir mediciones disponibles.
- [x] Revisar observabilidad LCL.
- [x] Presentar observador integrado.
- [x] Presentar control basado en observador solo con su nivel de certificacion.
- [x] Validar con `i_r`, `i_g` y `v_pcc`.
- [x] Cerrar con conclusion en parrafo.
- Origen actual: parte LCL del capitulo 17 y secciones del capitulo 22.
- Evidencia requerida: `state_observer_lcl_e8.png`,
  `unified_lcl_observer_*.png`.

### 23. Analisis no lineal con LCL

- [x] Presentar modelo no lineal LCL.
- [x] Presentar energia almacenada en `L_f`, `C_f`, `L_g` y enlace DC.
- [x] Presentar energia incremental LCL.
- [x] Presentar Lyapunov local con LCL.
- [x] Explicar limitaciones por resonancia y saturacion.
- [x] Comparar con caso nominal.
- [x] Cerrar con conclusion en parrafo.
- Origen actual: parte LCL del capitulo 19 y seccion de Lyapunov LCL del
  capitulo 22.
- Evidencia requerida: `incremental_energy_e10.png` o figura LCL especifica.

### 24. Linealizacion exacta via realimentacion con LCL

- [x] Presentar planteamiento entrada-estado con LCL.
- [x] Presentar salidas candidatas usando `i_r`.
- [x] Presentar salidas candidatas usando `i_g`.
- [x] Calcular grado relativo.
- [x] Explicar dinamica interna.
- [x] Presentar entrada-salida con LCL.
- [x] Verificar saturacion y dominio fisico.
- [x] Cerrar con conclusion: herramienta promedio, no cierre conmutado
  automatico.
- Origen actual: parte LCL del capitulo 20.
- Evidencia requerida: `exact_lcl_switched_validation_e11.png`,
  `exact_state_lcl_constructive_e11.png`.

### 25. SRF-PLL en PCC con LCL

- [x] Explicar diferencia entre PLL nominal y PLL en PCC.
- [x] Definir medicion de `v_pcc`.
- [x] Definir opcion `v_pcc` filtrada.
- [x] Presentar modelo SRF-PLL acoplado al LCL.
- [x] Definir error angular y marco estimado.
- [x] Comparar red ideal versus PCC.
- [x] Validar nominalmente el PLL con LCL.
- [x] Cerrar con conclusion en parrafo.
- Origen actual: parte LCL del capitulo 21.
- Evidencia requerida: `lcl_pll_coupling_summary.csv`,
  `pll_catalog_coupling_summary.csv`.

### 26. Diseno integrado de controladores con LCL

- [x] Definir matriz nominal de puntos de diseno.
- [x] Presentar modelo electrico integrado.
- [x] Presentar equilibrio y linealizacion integrada.
- [x] Presentar desacoplador estatico integrado.
- [x] Presentar control de estados con integradores.
- [x] Presentar observador integrado.
- [x] Presentar control basado en observador.
- [x] Presentar cascada DC y referencia de corriente.
- [x] Presentar control del boost e `i_PV`.
- [x] Incluir bateria de simulaciones.
- [x] Definir criterios de aprobacion LCL.
- [x] Cerrar con conclusion en parrafo.
- Origen actual: capitulo 22.
- Evidencia requerida: figuras `unified_lcl_*.png` y CSV asociados.

### 27. Cierre del convertidor con LCL

- [x] Resumir modelo LCL.
- [x] Resumir factibilidad.
- [x] Resumir conmutacion.
- [x] Resumir MIMO y desacoplador.
- [x] Resumir observador.
- [x] Resumir analisis no lineal.
- [x] Resumir PLL en PCC.
- [x] Comparar nominal versus LCL.
- Origen actual: cierres dispersos de capitulos LCL.
- Evidencia requerida: ninguna nueva; conclusion editorial.

## Parte IV. Implementacion, validacion global y extensiones

### 28. Uso del codigo

- [x] Mover uso del codigo al final.
- [x] Describir estructura del repositorio.
- [x] Separar scripts nominales, LCL, control, observadores y PLL.
- [x] Listar figuras que se deben conservar.
- [x] Explicar como regenerar resultados.
- Origen actual: capitulo 6 y apendices.
- Evidencia requerida: comandos verificados.

### 29. Validacion global del manual

- [x] Definir criterios de aceptacion del convertidor nominal.
- [x] Definir criterios de aceptacion del convertidor con LCL.
- [x] Definir criterios de aceptacion del PLL.
- [x] Definir criterios de aceptacion del control con observador.
- [x] Incluir checklist final promedio.
- [x] Incluir checklist final conmutado.
- [x] Ubicar recorrido multipunto como validacion global o evidencia final de
  rutas, no como interrupcion temprana.
- Origen actual: capitulo 8 y seccion de recorrido comun.
- Evidencia requerida: `operating_profiles_comparison.png`,
  `operating_profile_base_exact_io.png`,
  `operating_profile_base_decoupler.png`,
  `operating_profile_lcl_decoupler.png`,
  `operating_profiles_summary.csv`.

### 30. Trabajo futuro

- [x] Mover discretizacion completa si no queda cerrada como resultado.
- [x] Mover retardo digital si no queda completamente validado.
- [x] Mover saturacion dura avanzada.
- [x] Mover redes no ideales.
- [x] Mover casos desbalanceados.
- [x] Mover red CIGRE.
- [x] Mover supervisores y proteccion.
- Origen actual: capitulo 16, capitulo 23 y notas futuras.
- Evidencia requerida: ninguna nueva.

## Apendices

### A. Resumen de parametros

- [x] Consolidar parametros AC.
- [x] Consolidar parametros DC.
- [x] Consolidar parametros FV.
- [x] Consolidar parametros LCL.
- [x] Consolidar parametros de control.
- [x] Consolidar parametros PLL.

### B. Derivaciones matematicas auxiliares

- [x] Transformada invariante en potencia.
- [x] Potencias en `dq`.
- [x] Norma fisica de modulacion.
- [x] Derivacion del modelo promedio nominal.
- [x] Derivacion del modelo LCL.

### C. Scripts MATLAB

- [x] Convertidor nominal promedio.
- [x] Convertidor nominal conmutado.
- [x] Region de operacion.
- [x] Linealizacion y polos.
- [x] MIMO.
- [x] Desacoplador.
- [x] Observador.
- [x] LCL.
- [x] PLL.

### D. Figuras estandar

- [x] Figuras del modelo promedio.
- [x] Figuras del modelo conmutado.
- [x] Figuras MIMO.
- [x] Figuras de control.
- [x] Figuras PLL.
- [x] Figuras finales para memoria.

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

## Verificacion de cierre

- [x] El indice real del `.tex` queda ordenado por planta: fundamentos, nominal sin LCL, LCL, uso del codigo, validacion global, trabajo futuro y apendices A--D.
- [x] El bloque PWM/portadoras/secuencia cero queda dentro del modelo conmutado nominal.
- [x] La ganancia programada queda dentro del desacoplador nominal y no como capitulo independiente.
- [x] El marco continuo--digital y las notas de implementacion quedan en apendices/futuro, no como capitulos principales.
- [x] El capitulo SRF--PLL nominal queda restringido a tension de red/base; las mediciones PCC quedan en el bloque con LCL.
