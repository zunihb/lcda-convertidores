# Extension MPC futura

Esta carpeta queda reservada para el control predictivo del convertidor NPP FV.
La extension debe partir desde el convertidor base normal validado y agregar la
ley de control sin modificar el benchmark de sanidad. El MPC no es el punto de
partida del repositorio: es un modulo anclable cuando el convertidor y el
control normal ya estan defendidos.

Contenido disponible:

- `../fcs_mpc/analyze_npp_pv_fcs_mpc_candidates.m`: evaluador FCS-MPC de un
  paso para enumerar estados NPP+boost, costos, restricciones y ranking de
  candidatos en el punto nominal.

Contenido esperado para cerrar el lazo completo:

- generacion de referencias;
- horizonte predictivo y funcion de costo extendida;
- seleccion secuencial de estados de conmutacion;
- comparacion promedio/conmutado;
- metricas de seguimiento, saturacion y enlace DC.
