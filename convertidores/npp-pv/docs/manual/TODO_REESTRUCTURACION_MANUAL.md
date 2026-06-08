# TODO reestructuracion Manual NPP FV - LCDA

Este checklist es el contrato de trabajo para la siguiente pasada grande del
manual. Cada punto debe quedar implementado, verificado en el PDF y, cuando
corresponda, respaldado por una simulacion o una figura regenerada.

Nota de coordinacion: el reordenamiento definitivo por indice y por planta
queda detallado en `TODO_INDICE_DEFINITIVO_MANUAL.md`. Este archivo conserva
los pendientes tecnicos finos; el nuevo TODO define el orden de migracion
capitulo por capitulo.

## 1. Arquitectura editorial

- [x] Reordenar el manual para que se lea por rutas de planta:
  - [x] Ruta 1: NPP FV sin LCL.
  - [x] Ruta 2: NPP FV con LCL.
  - [x] Ruta 3: SRF-PLL acoplado a cada ruta.
- [ ] Evitar que el indice mezcle modelo base, LCL, MIMO, desacoplador,
  Lyapunov, observador y PLL como capitulos independientes sin hilo comun.
- [ ] Dejar el convertidor puro completamente cerrado antes de introducir LCL.
- [ ] Despues de agregar LCL, repetir solo lo que cambia: estados, salidas,
  senales medidas, resonancia, desacoplador, observador, PLL y validacion.
- [ ] Mover el uso del codigo, scripts largos, rutas futuras y recorridos
  extensos a apendices o secciones finales de verificacion.

## 2. Limpieza de lenguaje y estilo

- [x] Eliminar las etiquetas visibles tipo `E1`, `E2`, `E11` de titulos,
  captions y texto narrativo del PDF.
- [x] Reemplazar `Extension E...` en figuras por titulos fisicos:
  `NPP FV sin LCL`, `NPP FV con LCL`, `SRF-PLL`, `Desacoplador`, etc.
- [x] Reemplazar la palabra `compuerta` por:
  `criterio de aceptacion`, `condicion de validez`, `validacion` o
  `dominio admisible`.
- [x] Reducir secciones repetidas llamadas `Cierre operativo`; dejar cierres
  grandes como parrafos de conclusion al final de cada bloque.
- [ ] Convertir conclusiones que hoy estan en tablas a parrafos tecnicos.
- [ ] Corregir tildes y notacion textual: trifasico, estatico, dinamica,
  operacion, tension, parametros, sincrono.
- [x] Evitar referencias internas a `Mathcad`, `tarea` o lenguaje de trabajo
  informal en el cuerpo final del manual.
- [ ] Mantener el estilo visual actual de ecuaciones: matrices en negrita,
  variables coloreadas y texto tecnico sobrio.

## 3. Capitulo inicial comun

- [ ] Acortar `Proposito y alcance`.
- [ ] Declarar que el manual trabaja en operacion nominal balanceada.
- [ ] Declarar que no se implementa MPC en esta version.
- [ ] Declarar una sola vez el dominio admisible:
  - [ ] `0 < i_PV < I_PV,max`.
  - [ ] `0 <= m_b <= 1`.
  - [ ] `||m||_fis <= 2/sqrt(3)`.
  - [ ] estacionariedad de las senales electricas relevantes.
- [ ] Incluir el protocolo de lectura:
  promedio -> conmutado -> linealizacion -> control -> discretizacion ->
  PLL -> red no ideal futura.

## 4. Topologia, convenciones y normalizacion

- [ ] Dejar una sola vez el circuito NPP FV, variables electricas y signos.
- [ ] Dejar una sola vez la transformacion invariante en potencia.
- [ ] Dejar una sola vez la definicion de potencia activa y reactiva.
- [ ] Dejar una sola vez la convencion capacitivo/inductivo.
- [ ] Dejar una sola vez la curva del panel FV y la rama boost.
- [ ] Normalizar en todo el manual con
  `||m||_fis = sqrt(2/3) ||m_r^{dq}||`.
- [ ] En secuencia cero, usar `M_fis/6` para tercer armonico.
- [ ] Verificar que la moduladora aplicada cumpla `|m^{abc}|_inf <= 1`.
- [ ] Aclarar que una curva `sin secuencia cero` puede exceder 1 solo si se
  muestra como referencia pre-inyeccion, no como comando fisico aplicado.

## 5. Ruta sin LCL - modelo promedio

- [ ] Ubicar aqui el estado base
  `x_b=[i_s^d i_s^q v_dc i_PV]^T`.
- [ ] Ubicar aqui la entrada base
  `u_b=[m_r^d m_r^q m_b]^T`.
- [ ] Revisar signos del modelo dq con una unica convencion de `J`.
- [ ] Mantener los puntos `q_s = +/-5 kVAr` y `+/-2 kVAr`.
- [ ] Agregar o actualizar puntos intermedios de validacion:
  `5`, `2`, `1`, `-1`, `-2 kVAr`.
- [ ] Revisar si conviene incluir un punto cercano a saturacion para mostrar
  limite, sin usarlo como benchmark nominal.
- [ ] Agregar conclusion en parrafo: que valida el promedio, que no valida y
  que exige antes de pasar al conmutado.

## 6. Ruta sin LCL - conmutado y figura estandar

- [x] Revisar que las figuras nominales correspondan realmente a `q_s=5 kVAr`,
  tercer armonico, `f_sw,r=3.6 kHz` y `f_sw,b=4.0 kHz`.
- [ ] Si una figura viene de maxima modulacion u otro caso, regenerarla o
  corregir el caption.
- [x] Crear una figura estandar para ultimo ciclo estacionario con:
  - [x] moduladoras.
  - [x] estados NPP.
  - [x] fase A de tension y corriente en la misma grafica, con escala doble o
    corriente escalada si ayuda a leer el desfase.
  - [x] corrientes AC, inicialmente tres fases para mostrar balance.
  - [x] corrientes DC pulsantes del inversor.
  - [x] rama FV-boost.
  - [x] potencia activa instantanea.
  - [x] potencia reactiva instantanea.
  - [x] potencia del panel.
- [ ] Para capitulos posteriores, usar version compacta de una fase cuando el
  balance ya este establecido.
- [ ] Agregar conclusion en parrafo basada en la figura.

## 7. Ruta sin LCL - PWM, secuencia cero y espectros

- [ ] Mantener habilitadas las dos estrategias:
  tercer armonico y min-max.
- [ ] Respetar colores de `m_x`, `s_rp`, `s_rn`, `s_x` y `v_dc` en ecuaciones.
- [ ] Regenerar espectros armonicos normalizados para casos capacitivo e
  inductivo.
- [ ] En espectros, mostrar eje armonico desde `10^0 = 1` en adelante.
- [ ] Mantener escala logaritmica y normalizacion porcentual.
- [ ] Incluir espectro de:
  - [ ] corriente AC fase A.
  - [ ] corriente DC positiva pulsante.
  - [ ] corriente de diodo de rama boost.
- [ ] Agregar conclusion en parrafo: que aporta tercer armonico, que aporta
  min-max, y que no debe concluirse aun sobre red no ideal.

## 8. Ruta sin LCL - linealizacion, MIMO y estabilidad local

- [ ] Unificar linealizacion paramatrica, polos y MIMO en el bloque sin LCL.
- [ ] Revisar que el nucleo usado sea el estado base reducido.
- [ ] Mantener MIMO como justificacion del desacoplador estatico de baja
  frecuencia.
- [ ] No vender `K_d=H(0)^{-1}` como desacoplador dinamico universal.
- [ ] Agregar conclusion en parrafo sobre frecuencia, condicionamiento y
  limites de lectura.

## 9. Ruta sin LCL - control, observador y Lyapunov

- [ ] Mantener desacoplador estatico, integrador diagonal y aumentado.
- [ ] Mantener chequeo de polos y Lyapunov local.
- [ ] Mantener observador base si la medicion disponible lo justifica.
- [ ] Separar control de estados, observador y observador+control como
  candidatos si no tienen simulacion cerrada conmutada final.
- [ ] Verificar saturacion de modulacion y boost en simulaciones.
- [ ] Agregar conclusiones en parrafos para cada figura relevante.

## 10. Ruta sin LCL - SRF-PLL nominal

- [x] Ubicar aqui solo PLL sobre red ideal/base.
- [x] Mantener error como `referencia - estimado`.
- [x] Mantener `T_s,PLL = 20 us` para PLL discreto cuando aplique.
- [x] No declarar desempeno ante desbalance, CIGRE, armonicos o eventos.
- [x] Agregar conclusion en parrafo: que entrega el PLL y que no valida.

## 11. Ruta con LCL - modelo y signos

- [ ] Introducir LCL como segundo paso natural, no como nuevo manual desde cero.
- [ ] Definir estados `i_r`, `v_pcc`, `i_g`, `v_dc`, `i_PV`.
- [x] Corregir y unificar signos dq con la misma convencion `J` del modelo base.
- [ ] Verificar que la ecuacion DC use corriente del lado convertidor `i_r`,
  no corriente de red `i_g`.
- [x] Separar claramente corriente del convertidor, corriente de red y tension
  PCC.
- [ ] Agregar conclusion en parrafo sobre que habilita el LCL.

## 12. Ruta con LCL - promedio, conmutado y figura estandar

- [ ] Validar LCL promedio en `+/-5 kVAr` y `+/-2 kVAr`.
- [x] Validar LCL conmutado en los mismos puntos.
- [ ] Agregar recorrido multipunto `5 -> 2 -> 1 -> -1 -> -2 kVAr` con tramos
  de asentamiento, escalon y rampa.
- [x] Crear figura estandar LCL con:
  - [x] fase A de tension PCC y corriente de red en la misma grafica.
  - [x] `i_r^a`, `i_g^a` y `v_pcc^a`.
  - [x] moduladoras.
  - [x] estados NPP.
  - [x] `v_dc`.
  - [x] potencia activa, reactiva y potencia del panel.
- [ ] Agregar conclusion en parrafo para promedio, conmutado y recorrido.

## 13. Ruta con LCL - salidas, resonancia, MIMO y desacoplador

- [ ] Comparar salidas `y_1=[i_r^d i_r^q i_PV]^T` y
  `y_2=[i_g^d i_g^q i_PV]^T`.
- [ ] Explicar que controlar `i_r` no es equivalente a controlar `i_g`.
- [ ] Documentar resonancia LCL y sensibilidad del desacoplador.
- [ ] Mantener desacoplador LCL promedio.
- [ ] Mantener desacoplador LCL conmutado capacitivo e inductivo.
- [ ] Verificar que el desacoplador conmutado no excite el LCL.
- [ ] Agregar conclusion en parrafo con lectura de figuras.

## 14. Ruta con LCL - observador, control, discretizacion y Lyapunov

- [ ] Mantener sistema aumentado de 11 estados para LCL cuando corresponda.
- [ ] Separar observador nominal, barrido de gamma, observador+control y LQR
  como piezas con distinto nivel de certificacion.
- [ ] Ejecutar o verificar barrido de discretizacion `T_s = 20, 50, 100, 200 us`.
- [ ] Incluir retardo computacional si el controlador se presenta como digital.
- [ ] Mantener Lyapunov incremental LCL como diagnostico local, no certificado
  global.
- [ ] Agregar conclusion en parrafo: que queda cerrado y que queda candidato.

## 15. Ruta con LCL - SRF-PLL en PCC

- [x] Separar este capitulo del PLL base.
- [x] Comparar medicion en red ideal, PCC directo y PCC filtrado si hay datos.
- [x] Reportar error de fase y frecuencia con convencion referencia-estimado.
- [x] Explicar sensibilidad del PLL al rizado de PCC.
- [x] No incluir desbalance, CIGRE ni red no ideal como resultados cerrados.
- [x] Agregar conclusion en parrafo.

## 16. Simulaciones nuevas o por verificar

- [x] Re-ejecutar benchmark base conmutado nominal.
- [ ] Re-ejecutar figura de tensiones AC aplicadas por el convertidor.
- [ ] Re-ejecutar PWM y espectros armonicos.
- [x] Re-ejecutar LCL conmutado `+/-5` y `+/-2 kVAr`.
- [ ] Re-ejecutar recorrido operativo `5 -> 2 -> 1 -> -1 -> -2 kVAr`.
- [ ] Re-ejecutar o verificar desacoplador base y LCL.
- [ ] Re-ejecutar o verificar dinamico, LQR, observador, cascada DC,
  gain scheduling y discretizacion si se mantienen como resultados.
- [ ] Guardar cada resultado en `results_selected/figures` y resumen liviano en
  `results_selected/csv`.

## 17. Verificacion final

- [x] Compilar con `latexmk`.
- [ ] Revisar visualmente PDF final.
- [x] Revisar que no queden `E11:`, `Extension E`, `compuerta`, `Mathcad` ni
  `tarea` en texto final visible.
- [ ] Revisar que no queden conclusiones principales en tablas.
- [ ] Revisar que captions coincidan con simulaciones reales.
- [x] Ejecutar `git diff --check`.
- [ ] Hacer commit por bloque logico.
- [ ] Push a `main`.
