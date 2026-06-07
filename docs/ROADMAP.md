# Roadmap

## Version 0.1

- Publicar el modulo `convertidores/npp-pv`.
- Mantener solo resultados seleccionados y livianos.
- Dejar documentado el modelo conmutado, estados, panel FV y enlace DC partido.

## Version 0.2

- Incorporar el modulo de control normal con desacoplador.
- Documentar el contrato minimo entre convertidor base y modulos de control.

## Version 0.3

- Separar funciones internas del benchmark en archivos reutilizables.
- Agregar pruebas automaticas de sanidad numerica.
- Agregar script de reproduccion rapida sin generar `.mat` grande.

## Version 0.4

- Incorporar extension MPC sobre el convertidor base validado.
- Incorporar extension PLL/supervisor `abc`.
- Agregar filtros LCL/LSL como alternativa para separar senales de convertidor
  y red.
- Agregar estudios aplicados, partiendo por caso nominal y luego desbalances.

## Politica de artefactos

Los archivos pesados se mantienen fuera del repositorio. Cada campana que se
quiera conservar debe quedar registrada con fecha, ruta externa y checksum.
