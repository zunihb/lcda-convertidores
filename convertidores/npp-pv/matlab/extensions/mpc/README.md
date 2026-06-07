# Extension MPC futura

Esta carpeta queda reservada para el control predictivo del convertidor NPP FV.
La extension debe partir desde el convertidor base normal validado y agregar la
ley de control sin modificar el benchmark de sanidad. El MPC no es el punto de
partida del repositorio: es un modulo anclable cuando el convertidor y el
control normal ya estan defendidos.

Contenido esperado:

- generacion de referencias;
- funcion de costo predictiva;
- seleccion de estados de conmutacion;
- comparacion promedio/conmutado;
- metricas de seguimiento, saturacion y enlace DC.
